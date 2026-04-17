import SwiftUI
import AuthenticationServices

struct AuthContainerView: View {
    let onAuth: () -> Void

    @State private var showSignUp = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @Environment(\.services) private var services
    @Environment(\.appState) private var appState

    var body: some View {
        ZStack {
            if showSignUp {
                SignUpView(
                    onSignUp: { displayName, email, password in
                        await handleSignUp(displayName: displayName, email: email, password: password)
                    },
                    onAppleSignIn: { credential in
                        await handleAppleSignIn(credential: credential)
                    },
                    onSwitchToSignIn: { showSignUp = false }
                )
                .transition(.opacity)
            } else {
                SignInView(
                    onSignIn: { email, password in
                        await handleSignIn(email: email, password: password)
                    },
                    onAppleSignIn: { credential in
                        await handleAppleSignIn(credential: credential)
                    },
                    onSwitchToSignUp: { showSignUp = true }
                )
                .transition(.opacity)
            }

            if isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView()
                    .tint(SeenicColor.golden)
                    .scaleEffect(1.5)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showSignUp)
        .alert("Sign In Error", isPresented: .init(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func handleSignIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let user = try await services.auth.signIn(email: email, password: password)
            appState.handleAuthSuccess(user)
            onAuth()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func handleSignUp(displayName: String, email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let user = try await services.auth.signUp(email: email, password: password, displayName: displayName)
            appState.handleAuthSuccess(user)
            onAuth()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func handleAppleSignIn(credential: ASAuthorizationAppleIDCredential) async {
        isLoading = true
        errorMessage = nil
        do {
            let user = try await services.auth.signInWithApple(credential: credential)
            appState.handleAuthSuccess(user)
            onAuth()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
