import SwiftUI
import AuthenticationServices

struct SignInView: View {
    let onSignIn: (String, String) async -> Void
    var onAppleSignIn: ((ASAuthorizationAppleIDCredential) async -> Void)? = nil
    var onSwitchToSignUp: (() -> Void)? = nil

    @State private var email = ""
    @State private var password = ""
    @State private var appear = false
    @State private var validationError: String?
    @State private var showResetSheet = false
    @State private var resetEmail = ""
    @State private var resetSent = false
    @Environment(\.services) private var services

    var body: some View {
        ZStack {
            SeenicColor.bg
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    Spacer().frame(height: 100)

                    // Logo
                    VStack(spacing: 8) {
                        Text("Seenic")
                            .font(SeenicFont.display(52, weight: .light))
                            .italic()
                            .foregroundStyle(SeenicColor.text)

                        Text("Embrace Reality")
                            .font(SeenicFont.display(16, weight: .light))
                            .italic()
                            .foregroundStyle(SeenicColor.textMuted)
                    }
                    .padding(.bottom, 48)

                    // Fields
                    VStack(spacing: 14) {
                        TextField("Email", text: $email)
                            .textFieldStyle(.plain)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 16)
                            .foregroundStyle(SeenicColor.text)
                            .background(
                                RoundedRectangle(cornerRadius: SeenicRadius.md)
                                    .fill(.white.opacity(0.7))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                                            .stroke(SeenicColor.mist, lineWidth: 1)
                                    )
                            )
                            .textContentType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)

                        SecureField("Password", text: $password)
                            .textFieldStyle(.plain)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 16)
                            .foregroundStyle(SeenicColor.text)
                            .background(
                                RoundedRectangle(cornerRadius: SeenicRadius.md)
                                    .fill(.white.opacity(0.7))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                                            .stroke(SeenicColor.mist, lineWidth: 1)
                                    )
                            )
                            .textContentType(.password)

                        if let validationError {
                            Text(validationError)
                                .font(SeenicFont.body(13))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Button {
                            resetEmail = email
                            resetSent = false
                            showResetSheet = true
                        } label: {
                            Text("Forgot password?")
                                .font(SeenicFont.body(13, weight: .medium))
                                .foregroundStyle(SeenicColor.golden)
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .padding(.horizontal, 32)

                    // Sign In button
                    SeenicButton(title: "Sign In") {
                        guard validate() else { return }
                        await onSignIn(email.trimmingCharacters(in: .whitespaces), password)
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 20)

                    // Divider
                    HStack {
                        Rectangle()
                            .fill(SeenicColor.mist)
                            .frame(height: 1)
                        Text("or")
                            .font(SeenicFont.body(14))
                            .foregroundStyle(SeenicColor.textMuted)
                            .padding(.horizontal, 16)
                        Rectangle()
                            .fill(SeenicColor.mist)
                            .frame(height: 1)
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 24)

                    // Continue with Apple
                    SignInWithAppleButton(.signIn) { request in
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        switch result {
                        case .success(let auth):
                            if let credential = auth.credential as? ASAuthorizationAppleIDCredential {
                                Task {
                                    await onAppleSignIn?(credential)
                                }
                            }
                        case .failure:
                            break
                        }
                    }
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: 50)
                    .cornerRadius(SeenicRadius.md)
                    .padding(.horizontal, 32)

                    Spacer().frame(height: 60)

                    // Bottom text
                    Button {
                        onSwitchToSignUp?()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Don't have an account?")
                                .foregroundStyle(SeenicColor.textMuted)
                            Text("Sign up")
                                .fontWeight(.semibold)
                                .foregroundStyle(SeenicColor.golden)
                        }
                        .font(SeenicFont.body(14))
                    }
                    .padding(.bottom, 32)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .opacity(appear ? 1 : 0)
            .offset(y: appear ? 0 : 20)
        }
        .preferredColorScheme(.light)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                appear = true
            }
        }
        .alert(resetSent ? "Email Sent" : "Reset Password", isPresented: $showResetSheet) {
            if resetSent {
                Button("OK", role: .cancel) {}
            } else {
                TextField("Email", text: $resetEmail)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                Button("Send Reset Link") {
                    let target = resetEmail.trimmingCharacters(in: .whitespaces)
                    guard target.contains("@") else { return }
                    Task {
                        try? await services.auth.resetPassword(email: target)
                        resetSent = true
                        showResetSheet = true
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        } message: {
            Text(resetSent
                 ? "If an account exists for that email, a password reset link is on its way."
                 : "Enter the email for your account and we'll send a reset link.")
        }
    }

    private func validate() -> Bool {
        validationError = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)
        if trimmedEmail.isEmpty || !trimmedEmail.contains("@") {
            validationError = "Please enter a valid email address"
            return false
        }
        if password.count < 6 {
            validationError = "Password must be at least 6 characters"
            return false
        }
        return true
    }
}
