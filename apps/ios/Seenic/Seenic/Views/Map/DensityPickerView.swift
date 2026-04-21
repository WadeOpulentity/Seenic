import SwiftUI

// Full picker shown inside a sheet.
struct DensityPickerView: View {
    @Binding var selection: DensityTier
    let totalMiles: Double
    let onChange: (DensityTier) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(DensityTier.allCases) { tier in
                tierButton(tier)
            }
        }
    }

    private func tierButton(_ tier: DensityTier) -> some View {
        let selected = tier == selection
        let gapMiles = Int(totalMiles * tier.gapFraction)
        return Button {
            selection = tier
            onChange(tier)
            HapticEngine.selection()
        } label: {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: tier.icon)
                        .font(.system(size: 12, weight: .semibold))
                    Text(tier.label)
                        .font(SeenicFont.body(13, weight: .semibold))
                }
                Text("~\(tier.targetStops) stops · \(gapMiles)mi apart")
                    .font(SeenicFont.body(10))
                    .opacity(0.7)
            }
            .foregroundStyle(selected ? SeenicColor.dark : .white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selected ? AnyShapeStyle(SeenicColor.goldenGradient) : AnyShapeStyle(.white.opacity(0.08)))
            )
        }
    }
}

// Compact pill for inline display — taps open the full picker in a sheet.
struct DensityPill: View {
    let tier: DensityTier
    let totalMiles: Double
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                Image(systemName: tier.icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(tier.label)
                    .font(SeenicFont.body(12, weight: .semibold))
                Text("· ~\(Int(totalMiles * tier.gapFraction))mi apart")
                    .font(SeenicFont.body(11))
                    .foregroundStyle(.white.opacity(0.55))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(.white.opacity(0.08)))
        }
    }
}
