import SwiftUI

/// 以工作区名称首字符生成稳定的蓝色身份头像，并附带网络状态点。
struct WorkspaceAvatarView: View {
    let name: String
    var size: CGFloat = 24

    private var initial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.first.map { String($0).uppercased() } ?? "?"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.18, green: 0.64, blue: 1), Color(red: 0, green: 0.42, blue: 0.95)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay {
                    Text(initial)
                        .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                }

            Circle()
                .fill(Color(nsColor: .systemGray))
                .frame(width: size * 0.28, height: size * 0.28)
                .overlay {
                    Circle().stroke(.white, lineWidth: 1.5)
                }
                .offset(x: 1, y: 1)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
