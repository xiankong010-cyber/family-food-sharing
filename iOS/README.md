# 🍎 家庭食物清单 - iOS 版本

基于 SwiftUI + CloudKit 的原生 iOS 应用，通过 iCloud 实现同一 Apple ID 下多设备实时同步。

## 功能特性

- ✅ 同一 Apple ID 下 iPhone / iPad / Mac 实时同步
- ✅ 添加、编辑、删除食物项目
- ✅ 增减食物数量（+/- 按钮）
- ✅ 快捷添加常用食物
- ✅ iCloud 私有数据库自动同步
- ✅ 深色模式支持
- ✅ 下拉刷新
- ✅ 离线可用（联网后自动合并）

## 环境要求

- Xcode 15.0+
- iOS 17.0+
- Apple Developer 账号（免费账号即可）
- iCloud 已登录（设置 → Apple ID → iCloud）

## 配置步骤

### 1. 创建 Xcode 项目

1. 打开 Xcode，选择 `File → New → Project`
2. 选择 `iOS → App`
3. 填写信息：
   - Product Name: `FamilyFoodSharing`
   - Interface: `SwiftUI`
   - Language: `Swift`
   - 勾选 `Use Core Data`（可选）
4. 保存到本目录

### 2. 添加 CloudKit 能力

1. 在 Xcode 中点击项目 → `Signing & Capabilities`
2. 点击 `+ Capability`，添加 **iCloud**
3. 勾选 **CloudKit**
4. 确保勾选了 **Use default container**

### 3. 将源文件添加到项目

将以下文件拖入 Xcode 项目：

```
Models/FoodItem.swift
ViewModels/FoodListViewModel.swift
Views/ContentView.swift
Views/FoodRowView.swift
Views/AddFoodView.swift
FamilyFoodSharingApp.swift
```

替换 Xcode 自动生成的 `ContentView.swift` 和 `App.swift`。

### 4. 配置 Info.plist

在 `Info.plist` 中添加 CloudKit 权限描述：

```xml
<key>NSUbiquitousContainerName</key>
<string>FamilyFoodSharing</string>
```

### 5. 运行

1. 选择目标设备（真机或模拟器）
2. 确保设备已登录 iCloud（设置 → Apple ID）
3. 按 `Cmd + R` 运行

## 多设备同步

所有使用**同一 Apple ID** 登录的设备会自动通过 iCloud 同步食物清单：

- iPhone：出门购物时随时查看
- iPad：放在厨房，全家人共用
- Mac：在家办公时也能管理清单

**注意**：首次同步可能需要几秒到几十秒。如需立即同步，下拉列表即可手动刷新。

## 数据安全

- 数据存储在每个用户的 **iCloud 私有数据库** 中
- 只有您的 Apple ID 可以访问
- 数据经过 Apple 端到端加密
- 不会与第三方共享

## 常见问题

**Q: 为什么数据没有同步？**
A: 请确保：
1. 设备已登录同一 Apple ID
2. iCloud Drive 已开启（设置 → Apple ID → iCloud → iCloud Drive）
3. 网络连接正常
4. 尝试下拉刷新

**Q: 需要付费开发者账号吗？**
A: 不需要。免费 Apple ID 即可使用 CloudKit（有一定配额限制，日常使用绰绰有余）。

**Q: 可以跨家庭成员（不同 Apple ID）共享吗？**
A: 当前版本仅支持同一 Apple ID 的设备间同步。如需跨 Apple ID 共享，请使用 Web 版本（`server.js`）。
