import SwiftUI

// MARK: - 主界面
struct ContentView: View {
    @StateObject private var viewModel = FoodListViewModel()
    @State private var newFoodName = ""
    @State private var newFoodQuantity = 1
    @State private var showAddSheet = false
    @State private var editingItem: FoodItem?
    @State private var showEditAlert = false
    @State private var editName = ""
    @State private var showClearConfirmation = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // 统计栏
                statsBar

                // 食物列表
                if viewModel.isLoading {
                    Spacer()
                    ProgressView("加载中...")
                        .progressViewStyle(CircularProgressViewStyle())
                    Spacer()
                } else if viewModel.foodItems.isEmpty {
                    emptyView
                } else {
                    foodList
                }
            }
            .navigationTitle("🍎 家庭食物清单")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        // 同步状态
                        if viewModel.isSyncing {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "icloud.fill")
                                .foregroundColor(.green)
                                .font(.caption)
                        }

                        // 添加按钮
                        Button(action: { showAddSheet = true }) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .foregroundColor(.green)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddFoodView(viewModel: viewModel)
            }
            .alert("清空清单", isPresented: $showClearConfirmation) {
                Button("取消", role: .cancel) { }
                Button("确认清空", role: .destructive) {
                    Task { await viewModel.clearAll() }
                }
            } message: {
                Text("确定要清空全部 \(viewModel.totalItems) 种食物吗？")
            }
            .alert("修改名称", isPresented: $showEditAlert) {
                TextField("食物名称", text: $editName)
                Button("取消", role: .cancel) { }
                Button("确认") {
                    if let item = editingItem {
                        Task { await viewModel.editName(itemId: item.id, newName: editName) }
                    }
                }
            } message: {
                Text("修改「\(editingItem?.name ?? "")」的名称")
            }
            .overlay(
                // 错误提示
                Group {
                    if let error = viewModel.errorMessage {
                        VStack {
                            Text(error)
                                .font(.caption)
                                .padding(10)
                                .background(.ultraThinMaterial)
                                .cornerRadius(10)
                                .onAppear {
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                                        viewModel.errorMessage = nil
                                    }
                                }
                            Spacer()
                        }
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .animation(.easeInOut, value: viewModel.errorMessage != nil)
                    }
                }
            )
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - 统计栏
    private var statsBar: some View {
        HStack {
            Label("\(viewModel.totalItems) 种", systemImage: "list.bullet")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Spacer()

            Label("共 \(viewModel.totalQuantity) 件", systemImage: "cart.fill")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Spacer()

            if !viewModel.foodItems.isEmpty {
                Button(action: { showClearConfirmation = true }) {
                    Label("清空", systemImage: "trash")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - 空状态
    private var emptyView: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("🛒")
                .font(.system(size: 64))
            Text("食物清单是空的")
                .font(.title2)
                .fontWeight(.medium)
            Text("点击右上角 + 添加需要购买的食物")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Button(action: { showAddSheet = true }) {
                Label("添加食物", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            Spacer()
        }
    }

    // MARK: - 食物列表
    private var foodList: some View {
        List {
            ForEach(viewModel.foodItems) { item in
                FoodRowView(
                    item: item,
                    onIncrease: {
                        Task { await viewModel.increaseQuantity(itemId: item.id) }
                    },
                    onDecrease: {
                        Task { await viewModel.decreaseQuantity(itemId: item.id) }
                    },
                    onEditName: {
                        editingItem = item
                        editName = item.name
                        showEditAlert = true
                    }
                )
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        Task { await viewModel.deleteFood(itemId: item.id) }
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable {
            await viewModel.loadFoodItems()
        }
    }
}

// MARK: - 预览
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
