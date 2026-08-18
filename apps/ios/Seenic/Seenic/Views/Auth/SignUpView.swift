import SwiftUI
import AuthenticationServices

struct SignUpView: View {
    let onSignUp: (String, String, String) async -> Void
    var onAppleSignIn: ((ASAuthorizationAppleIDCredential) async -> Void)? = nil
    var onSwitchToSignIn: (() -> Void)? = nil

    @State private var displayName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var appear = false
    @State private var validationError: String?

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

                        Text("Create your account")
                            .font(SeenicFont.display(16, weight: .light))
                            .italic()
                            .foregroundStyle(SeenicColor.textMuted)
                    }
                    .padding(.bottom, 48)

                    // Fields
                    VStack(spacing: 14) {
                        authField("Display Name", text: $displayName, contentType: .name)
                        authField("Email", text: $email, contentType: .emailAddress, autocapitalize: false)
                        authSecureField("Password", text: $password)
                        authSecureField("Confirm Password", text: $confirmPassword)

                        if let validationError {
                            Text(validationError)
                                .font(SeenicFont.body(13))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 32)

                    // Sign Up button
                    SeenicButton(title: "Create Account") {
                        guard validate() else { return }
                        await onSignUp(
                            displayName.trimmingCharacters(in: .whitespaces),
                            email.trimmingCharacters(in: .whitespaces),
                            password
                        )
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 20)

                    // Legal agreement (required for UGC apps)
                    (
                        Text("By creating an account you agree to our ")
                        + Text("[Terms of Service](https://seenicapp.com/terms)").underline()
                        + Text(" and ")
                        + Text("[Privacy Policy](https://seenicapp.com/privacy)").underline()
                        + Text(".")
                    )
                    .font(SeenicFont.body(12))
                    .tint(SeenicColor.golden)
                    .foregroundStyle(SeenicColor.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.top, 12)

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
                    SignInWithAppleButton(.signUp) { request in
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
                        onSwitchToSignIn?()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Already have an account?")
                                .foregroundStyle(SeenicColor.textMuted)
                            Text("Sign in")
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
    }

    private func validate() -> Bool {
        validationError = nil
        let trimmedName = displayName.trimmingCharacters(in: .whitespaces)
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)

        if trimmedName.isEmpty {
            validationError = "Please enter your name"
            return false
        }
        if trimmedEmail.isEmpty || !trimmedEmail.contains("@") {
            validationError = "Please enter a valid email address"
            return false
        }
        if password.count < 6 {
            validationError = "Password must be at least 6 characters"
            return false
        }
        if password != confirmPassword {
            validationError = "Passwords don't match"
            return false
        }
        return true
    }

    private func authField(_ placeholder: String, text: Binding<String>, contentType: UITextContentType, autocapitalize: Bool = true) -> some View {
        TextField(placeholder, text: text)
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
            .textContentType(contentType)
            .textInputAutocapitalization(autocapitalize ? .words : .never)
    }

    private func authSecureField(_ placeholder: String, text: Binding<String>) -> some View {
        SecureField(placeholder, text: text)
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
    }
}
