import SwiftUI

struct ChallengeBannerView: View {
    let challenge: Challenge
    var onTap: (() -> Void)? = nil

    var body: some View {
        Button {
            onTap?()
        } label: {
            HStack(spacing: 14) {
                // Icon
                ZStack {
                    Circle()
                        .fill(SeenicColor.golden.opacity(0.2))
                        .frame(width: 44, height: 44)
                    Image(systemName: challenge.icon ?? "flag.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(SeenicColor.golden)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("TODAY'S CHALLENGE")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.5)
                            .foregroundStyle(SeenicColor.golden)
                    }

                    Text(challenge.name)
                        .font(SeenicFont.body(16, weight: .semibold))
                        .foregroundStyle(.white)

                    if let desc = challenge.description {
                        Text(desc)
                            .font(SeenicFont.body(12))
                            .foregroundStyle(.white.opacity(0.45))
                            .lineLimit(1)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: SeenicRadius.md)
                    .fill(.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .stroke(SeenicColor.golden.opacity(0.3), lineWidth: 1)
                    )
            )
        }
    }
}
