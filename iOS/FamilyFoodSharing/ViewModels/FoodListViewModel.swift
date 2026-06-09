import Foundation
import CloudKit
import SwiftUI
import Combine

// MARK: - 食物清单 ViewModel（通过 iCloud 实时同步）
@MainActor
class FoodListViewModel: ObservableObject {
    @Published var foodItems: [FoodItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isSyncing = false

    // 统计数据
    var totalItems: Int { foodItems.count }
    var totalQuantity: Int { foodItems.reduce(0) { $0 + $1.quantity } }

    private let database: CKDatabase
    private var subscriptions: [CKSubscription] = []
    private var cancellables = Set<AnyCancellable>()

    init() {
        // 使用用户的私有 iCloud 数据库（同一 Apple ID 的所有设备共享）
        self.database = CKContainer.default().privateCloudDatabase
        setupSubscriptions()
        Task {
            await loadFoodItems()
        }
    }

    // MARK: - 加载数据
    func loadFoodItems() async {
        isLoading = true
        errorMessage = nil

        let query = CKQuery(recordType: "FoodItem", predicate: NSPredicate(value: true))
        query.sortDescriptors = [NSSortDescriptor(key: "updatedAt", ascending: false)]

        do {
            let (results, _) = try await database.records(matching: query, resultsLimit: 200)
            var items: [FoodItem] = []

            for (_, result) in results {
                switch result {
                case .success(let record):
                    if let item = FoodItem(record: record) {
                        items.append(item)
                    }
                case .failure(let error):
                    print("读取记录失败: \(error.localizedDescription)")
                }
            }

            self.foodItems = items
        } catch {
            handleError(error, context: "加载食物清单")
        }

        isLoading = false
    }

    // MARK: - 添加食物
    func addFood(name: String, quantity: Int = 1) async {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespaces)

        // 检查是否已存在同名食物
        if let existing = foodItems.first(where: { $0.name == trimmedName }) {
            await updateQuantity(itemId: existing.id, newQuantity: existing.quantity + quantity)
            return
        }

        isSyncing = true
        let newItem = FoodItem(name: trimmedName, quantity: quantity)
        let record = newItem.toRecord()

        do {
            let savedRecord = try await database.save(record)
            if let item = FoodItem(record: savedRecord) {
                foodItems.insert(item, at: 0)
            }
        } catch {
            handleError(error, context: "添加食物")
        }
        isSyncing = false
    }

    // MARK: - 更新数量
    func updateQuantity(itemId: String, newQuantity: Int) async {
        guard newQuantity > 0 else {
            await deleteFood(itemId: itemId)
            return
        }

        isSyncing = true
        let recordID = CKRecord.ID(recordName: itemId)

        do {
            let record = try await database.record(for: recordID)
            record["quantity"] = newQuantity as NSNumber
            record["updatedAt"] = Date() as NSDate

            let savedRecord = try await database.save(record)
            if let updatedItem = FoodItem(record: savedRecord),
               let index = foodItems.firstIndex(where: { $0.id == itemId }) {
                foodItems[index] = updatedItem
            }
        } catch {
            handleError(error, context: "更新数量")
        }
        isSyncing = false
    }

    // MARK: - 增减数量（快捷操作）
    func increaseQuantity(itemId: String) async {
        guard let item = foodItems.first(where: { $0.id == itemId }) else { return }
        await updateQuantity(itemId: itemId, newQuantity: item.quantity + 1)
    }

    func decreaseQuantity(itemId: String) async {
        guard let item = foodItems.first(where: { $0.id == itemId }) else { return }
        await updateQuantity(itemId: itemId, newQuantity: item.quantity - 1)
    }

    // MARK: - 编辑名称
    func editName(itemId: String, newName: String) async {
        guard !newName.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        isSyncing = true
        let recordID = CKRecord.ID(recordName: itemId)

        do {
            let record = try await database.record(for: recordID)
            record["name"] = newName.trimmingCharacters(in: .whitespaces) as NSString
            record["updatedAt"] = Date() as NSDate

            let savedRecord = try await database.save(record)
            if let updatedItem = FoodItem(record: savedRecord),
               let index = foodItems.firstIndex(where: { $0.id == itemId }) {
                foodItems[index] = updatedItem
            }
        } catch {
            handleError(error, context: "编辑名称")
        }
        isSyncing = false
    }

    // MARK: - 删除食物
    func deleteFood(itemId: String) async {
        isSyncing = true
        let recordID = CKRecord.ID(recordName: itemId)

        do {
            try await database.deleteRecord(withID: recordID)
            foodItems.removeAll { $0.id == itemId }
        } catch {
            handleError(error, context: "删除食物")
        }
        isSyncing = false
    }

    // MARK: - 清空清单
    func clearAll() async {
        isSyncing = true

        for item in foodItems {
            let recordID = CKRecord.ID(recordName: item.id)
            do {
                try await database.deleteRecord(withID: recordID)
            } catch {
                print("删除失败: \(error.localizedDescription)")
            }
        }

        foodItems.removeAll()
        isSyncing = false
    }

    // MARK: - 实时同步（CloudKit 订阅）
    private func setupSubscriptions() {
        Task {
            await createSubscription()
            await handleSubscriptionNotifications()
        }
    }

    private func createSubscription() async {
        // 检查是否已有订阅
        let subscriptionID = "food-list-changes"

        do {
            // 尝试获取现有订阅
            let _ = try await database.fetchAllSubscriptions()
            // 如果已存在则跳过创建
            // （简化处理：直接尝试创建，重复则忽略）
        } catch {
            // 忽略错误，继续创建
        }

        // 创建推送订阅
        let subscription = CKQuerySubscription(
            recordType: "FoodItem",
            predicate: NSPredicate(value: true),
            subscriptionID: subscriptionID,
            options: [.firesOnRecordCreation, .firesOnRecordUpdate, .firesOnRecordDeletion]
        )

        // 静默推送通知（无需用户授权）
        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.shouldSendContentAvailable = true
        subscription.notificationInfo = notificationInfo

        do {
            let _ = try await database.save(subscription)
            print("✅ CloudKit 实时同步订阅已激活")
        } catch {
            print("⚠️ 创建订阅失败（可能已存在）: \(error.localizedDescription)")
        }
    }

    private func handleSubscriptionNotifications() async {
        // 监听 CKDatabase 的更改通知（iOS 15+）
        NotificationCenter.default.publisher(for: .CKAccountChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.loadFoodItems()
                }
            }
            .store(in: &cancellables)

        // 定期拉取更新（作为推送通知的补充）
        // 当应用从后台返回前台时自动刷新
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.loadFoodItems()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - 错误处理
    private func handleError(_ error: Error, context: String) {
        let ckError = error as? CKError
        switch ckError?.code {
        case .networkUnavailable, .networkFailure:
            errorMessage = "🌐 网络不可用，请检查网络连接"
        case .notAuthenticated:
            errorMessage = "🔐 请登录 iCloud 账号（设置 → 登录 Apple ID）"
        case .quotaExceeded:
            errorMessage = "📦 iCloud 存储空间不足"
        default:
            errorMessage = "❌ \(context)失败: \(error.localizedDescription)"
        }
        print("❌ [\(context)] \(error.localizedDescription)")
    }
}
