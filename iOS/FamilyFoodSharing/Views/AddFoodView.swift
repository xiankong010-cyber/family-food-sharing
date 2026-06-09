import SwiftUI

// MARK: - 添加食物页面
struct AddFoodView: View {
    @ObservedObject var viewModel: FoodListViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var foodName = ""
    @State private var quantity = 1
    @FocusState private var isNameFocused: Bool

    // 快捷食物列表
    private let quickFoods = [
        ("🥛", "牛奶"), ("🥚", "鸡蛋"), ("🍞", "面包"),
        ("🍎", "苹果"), ("🍚", "大米"), ("🍗", "鸡肉"),
        ("🥬", "青菜"), ("🥩", "牛肉"), ("🐟", "鱼"),
        ("🍜", "面条"), ("🧃", "饮料"), ("🍌", "香蕉"),
        ("🥔", "土豆"), ("🧀", "奶酪"), ("🍪", "饼干"),
    ]

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // 输入区域
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        TextField("输入食物名称...", text: $foodName)
                            .font(.title3)
                            .textFieldStyle(.roundedBorder)
                            .focused($isNameFocused)
                            .submitLabel(.done)
                            .onSubmit { addFood() }

                        Stepper("数量: \(quantity)", value: $quantity, in: 1...999)
                            .labelsHidden()
                    }

                    HStack {
                        Text("数量：")
                            .foregroundColor(.secondary)
                        Picker("数量", selection: $quantity) {
                            ForEach(1...20, id: \.self) { i in
                                Text("\(i)").tag(i)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    Button(action: addFood) {
                        Label("添加到清单", systemImage: "plus.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(foodName.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.gray.opacity(0.3)
                                : Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(foodName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding()
                .background(Color(.systemGroupedBackground))
                .cornerRadius(14)
                .padding(.horizontal)

                // 快捷添加
                VStack(alignment: .leading, spacing: 10) {
                    Text("快捷添加")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(quickFoods, id: \.1) { (emoji, name) in
                            Button(action: {
                                foodName = name
                                quantity = 1
                                addFood()
                            }) {
                                VStack(spacing: 4) {
                                    Text(emoji)
                                        .font(.system(size: 28))
                                    Text(name)
                                        .font(.caption2)
                                        .foregroundColor(.primary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color(.systemBackground))
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer()
            }
            .navigationTitle("添加食物")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear {
                isNameFocused = true
            }
        }
    }

    private func addFood() {
        let name = foodName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }

        Task {
            await viewModel.addFood(name: name, quantity: quantity)
            dismiss()
        }
    }
}

// MARK: - 预览
struct AddFoodView_Previews: PreviewProvider {
    static var previews: some View {
        AddFoodView(viewModel: FoodListViewModel())
    }
}
