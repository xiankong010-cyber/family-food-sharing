import Foundation
import CloudKit

// MARK: - 食物数据模型（CloudKit 兼容）
struct FoodItem: Identifiable, Equatable {
    let id: String           // CKRecord.recordID.recordName
    var name: String
    var quantity: Int
    var updatedAt: Date

    // 默认初始化
    init(id: String = UUID().uuidString,
         name: String,
         quantity: Int = 1,
         updatedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.updatedAt = updatedAt
    }

    // 从 CKRecord 转换
    init?(record: CKRecord) {
        guard let name = record["name"] as? String,
              let quantity = record["quantity"] as? Int else {
            return nil
        }
        self.id = record.recordID.recordName
        self.name = name
        self.quantity = quantity
        self.updatedAt = record["updatedAt"] as? Date ?? record.modificationDate ?? Date()
    }

    // 转换为 CKRecord
    func toRecord() -> CKRecord {
        let recordID: CKRecord.ID
        if id.isEmpty || id == "new" {
            recordID = CKRecord.ID(recordName: UUID().uuidString)
        } else {
            recordID = CKRecord.ID(recordName: id)
        }

        let record = CKRecord(recordType: "FoodItem", recordID: recordID)
        record["name"] = name as NSString
        record["quantity"] = quantity as NSNumber
        record["updatedAt"] = Date() as NSDate
        return record
    }

    // 食物图标匹配
    var icon: String {
        let map: [String: String] = [
            "牛奶": "🥛", "奶": "🥛",
            "鸡蛋": "🥚", "蛋": "🥚",
            "面包": "🍞", "吐司": "🍞",
            "苹果": "🍎",
            "大米": "🍚", "米": "🍚",
            "鸡肉": "🍗", "鸡": "🍗",
            "青菜": "🥬", "菜": "🥬", "蔬菜": "🥬",
            "牛肉": "🥩", "猪肉": "🥩", "肉": "🥩",
            "鱼": "🐟", "虾": "🦐",
            "水": "💧", "饮料": "🧃", "可乐": "🥤",
            "面": "🍜", "面条": "🍜",
            "水果": "🍇", "香蕉": "🍌", "橙子": "🍊",
        ]
        let n = name.lowercased()
        for (key, emoji) in map {
            if n.contains(key) { return emoji }
        }
        return "📦"
    }
}
