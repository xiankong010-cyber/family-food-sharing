# 🍎 家庭食物清单共享工具

一个支持多设备实时同步的家庭食物清单管理工具。家庭成员购买食物后可实时修改数量，所有设备即时同步。

---

## 📋 功能

| 功能 | Web 版本 | iOS 版本 |
|------|---------|----------|
| 添加食物（名称 + 数量） | ✅ | ✅ |
| 实时增减数量 | ✅ | ✅ |
| 编辑食物名称 | ✅ | ✅ |
| 删除食物 | ✅ | ✅ |
| 清空清单 | ✅ | ✅ |
| 快捷添加常用食物 | ✅ | ✅ |
| 多人实时同步 | ✅ WebSocket | ✅ iCloud |
| 同一 Apple ID 同步 | ✅ 局域网 | ✅ 原生 |
| 深色模式 | ✅ | ✅ |
| 移动端适配 | ✅ | ✅ |
| 离线可用 | ❌ | ✅ |
| 数据持久化 | ✅ JSON | ✅ CloudKit |

---

## 🚀 快速开始

### Web 版本（推荐，立即可用）

```bash
# 1. 安装依赖
npm install

# 2. 启动服务器
npm start
```

服务器启动后：
- **本机访问**：http://localhost:3000
- **其他设备访问**：使用终端显示的局域网 IP 地址
- 所有设备访问同一地址即可实时共享

### iOS 版本

参见 [iOS/README.md](iOS/README.md)

---

## 📁 项目结构

```
cc/
├── server.js              # WebSocket 服务器（Express + Socket.IO）
├── package.json           # Node.js 依赖
├── food-data.json         # 持久化数据文件（自动生成）
├── public/                # Web 前端
│   ├── index.html         # 主页面
│   ├── style.css          # 样式
│   └── app.js             # 前端逻辑（Socket.IO 客户端）
└── iOS/                   # iOS SwiftUI 版本
    └── FamilyFoodSharing/
        ├── FamilyFoodSharingApp.swift
        ├── Models/
        │   └── FoodItem.swift
        ├── ViewModels/
        │   └── FoodListViewModel.swift
        └── Views/
            ├── ContentView.swift
            ├── FoodRowView.swift
            └── AddFoodView.swift
```

---

## 💡 使用场景

1. **去超市前**：全家一起添加需要买的食物
2. **购物中**：买到了什么就点 + 号标记完成
3. **家人实时看到**：爸爸在超市买牛奶，妈妈的手机上立即显示数量变化
4. **厨房查看**：iPad 放在厨房，随时查看还剩什么需要买

---

## 🔧 技术栈

| 层级 | Web 版本 | iOS 版本 |
|------|---------|----------|
| 前端 | Vanilla JS + HTML5 + CSS3 | SwiftUI |
| 实时同步 | Socket.IO WebSocket | CloudKit CKQuerySubscription |
| 后端 | Node.js + Express | iCloud Private Database |
| 数据存储 | JSON 文件 | CloudKit CKRecord |
| 部署 | 局域网 / VPS | App Store / TestFlight |
