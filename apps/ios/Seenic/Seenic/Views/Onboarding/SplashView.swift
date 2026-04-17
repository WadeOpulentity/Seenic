import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    @State private var showTitle = false
    @State private var showTagline = false

    var body: some View {
        ZStack {
            Color(hex: "1c2b3a")
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text("Seenic")
                    .font(.system(size: 64, weight: .light, design: .serif))
                    .italic()
                    .foregroundStyle(.white)
                    .opacity(showTitle ? 1 : 0)
                    .scaleEffect(showTitle ? 1 : 0.9)

                Text("Embrace Reality")
                    .font(.system(size: 18, weight: .light, design: .serif))
                    .italic()
                    .foregroundStyle(.white.opacity(0.5))
                    .opacity(showTagline ? 1 : 0)
                    .offset(y: showTagline ? 0 : 8)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeOut(duration: 1.0).delay(0.3)) {
                showTitle = true
            }
            withAnimation(.easeOut(duration: 0.7).delay(0.9)) {
                showTagline = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                onFinish()
            }
        }
    }
}
