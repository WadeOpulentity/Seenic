import SwiftUI

struct AboutView: View {
    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Branding
            VStack(spacing: 12) {
                Text("Seenic")
                    .font(SeenicFont.display(48, weight: .light))
                    .italic()
                    .foregroundStyle(SeenicColor.text)

                Text("Embrace Reality")
                    .font(SeenicFont.display(18, weight: .light))
                    .italic()
                    .foregroundStyle(SeenicColor.textMuted)
            }

            Text("Version 1.0.0")
                .font(SeenicFont.body(14))
                .foregroundStyle(SeenicColor.textMuted)

            Spacer()

            // Links
            VStack(spacing: 16) {
                linkRow("Privacy Policy", url: "https://seenicapp.com/privacy")
                linkRow("Terms of Service", url: "https://seenicapp.com/terms")
                linkRow("Contact Us", url: "mailto:seenicbusiness@gmail.com")
            }
            .padding(.horizontal, 32)

            Text("2026 Seenic. All rights reserved.")
                .font(SeenicFont.body(12))
                .foregroundStyle(SeenicColor.textMuted.opacity(0.6))
                .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity)
        .background(SeenicColor.bg)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func linkRow(_ title: String, url: String) -> some View {
        Button {
            if let destination = URL(string: url) {
                UIApplication.shared.open(destination)
            }
        } label: {
            HStack {
                Text(title)
                    .font(SeenicFont.body(16))
                    .foregroundStyle(SeenicColor.textSoft)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(SeenicColor.textMuted)
            }
            .padding(.vertical, 4)
        }
    }
}
