import SwiftUI

enum SeenicButtonStyle {
    case primary
    case secondary
    case text
}

struct SeenicButton: View {
    let title: String
    var style: SeenicButtonStyle = .primary
    var fullWidth: Bool = true
    private let asyncAction: (() async -> Void)?
    private let syncAction: (() -> Void)?

    init(title: String, style: SeenicButtonStyle = .primary, fullWidth: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.style = style
        self.fullWidth = fullWidth
        self.syncAction = action
        self.asyncAction = nil
    }

    init(title: String, style: SeenicButtonStyle = .primary, fullWidth: Bool = true, action: @escaping () async -> Void) {
        self.title = title
        self.style = style
        self.fullWidth = fullWidth
        self.asyncAction = action
        self.syncAction = nil
    }

    var body: some View {
        Button {
            if let syncAction {
                syncAction()
            } else if let asyncAction {
                Task { await asyncAction() }
            }
        } label: {
            Text(title)
                .font(SeenicFont.body(17, weight: .semibold))
                .foregroundStyle(foregroundColor)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .padding(.vertical, 16)
                .padding(.horizontal, fullWidth ? 0 : 24)
                .background(background)
        }
    }

    @ViewBuilder
    private var background: some View {
        switch style {
        case .primary:
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .fill(SeenicColor.goldenGradient)
        case .secondary:
            RoundedRectangle(cornerRadius: SeenicRadius.md)
                .stroke(SeenicColor.text, lineWidth: 1.5)
        case .text:
            Color.clear
        }
    }

    private var foregroundColor: Color {
        switch style {
        case .primary: return .white
        case .secondary: return SeenicColor.text
        case .text: return SeenicColor.golden
        }
    }
}
