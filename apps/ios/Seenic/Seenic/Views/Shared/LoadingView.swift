import SwiftUI

struct LoadingView: View {
    var message: String? = nil

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(SeenicColor.golden)
                .scaleEffect(1.2)
            if let message {
                Text(message)
                    .font(SeenicFont.body(14))
                    .foregroundStyle(SeenicColor.textMuted)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
