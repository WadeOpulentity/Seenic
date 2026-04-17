import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(SeenicColor.textMuted.opacity(0.5))
            Text(title)
                .font(SeenicFont.display(22, weight: .medium))
                .italic()
                .foregroundStyle(SeenicColor.textMuted)
            Text(subtitle)
                .font(SeenicFont.body(14))
                .foregroundStyle(SeenicColor.textMuted.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding(SeenicSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
