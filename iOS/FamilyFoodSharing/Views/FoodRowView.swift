import SwiftUI

// MARK: - 单个食物行视图
struct FoodRowView: View {
    let item: FoodItem
    var onIncrease: () -> Void
    var onDecrease: () -> Void
    var onEditName: () -> Void

    @State private var isPressed = false

    var body: some View {
        HStack(spacing: 12) {
            // 食物图标
            Text(item.icon)
                .font(.system(size: 32))

            // 食物信息
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                    .onTapGesture(count: 2) {
                        onEditName()
                    }

                Text("更新于 \(item.updatedAt.formatted(.relative(presentation: .named)))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // 数量控制
            HStack(spacing: 8) {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onDecrease()
                }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)

                Text("\(item.quantity)")
                    .font(.title3)
                    .fontWeight(.bold)
                    .frame(minWidth: 30)
                    .multilineTextAlignment(.center)
                    .contentTransition(.numericText())

                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onIncrease()
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.green)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
        .scaleEffect(isPressed ? 0.97 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: isPressed)
    }
}

// MARK: - 预览
struct FoodRowView_Previews: PreviewProvider {
    static var previews: some View {
        List {
            FoodRowView(
                item: FoodItem(name: "牛奶", quantity: 3),
                onIncrease: {},
                onDecrease: {},
                onEditName: {}
            )
            FoodRowView(
                item: FoodItem(name: "鸡蛋", quantity: 12),
                onIncrease: {},
                onDecrease: {},
                onEditName: {}
            )
        }
        .listStyle(.insetGrouped)
    }
}
