import SwiftUI
import CloudKit

// MARK: - 应用入口
@main
struct FamilyFoodSharingApp: App {
    @StateObject private var viewModel = FoodListViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                    // 应用从后台返回时自动同步最新数据
                    Task { @MainActor in
                        await viewModel.loadFoodItems()
                    }
                }
        }
    }
}
