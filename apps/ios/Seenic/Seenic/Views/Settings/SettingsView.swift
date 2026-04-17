import SwiftUI

struct SettingsView: View {
    @Environment(\.appState) private var appState
    @Environment(\.services) private var services
    @State private var notificationsEnabled = true
    @State private var locationEnabled = true
    @State private var showDeleteConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Account
                VStack(alignment: .leading, spacing: 12) {
                    Text("ACCOUNT")
                        .font(SeenicFont.body(11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.35))
                        .tracking(1.5)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        settingsRow(icon: "envelope", title: "Email", detail: appState.currentUser?.email ?? "—")
                        Divider().overlay(.white.opacity(0.08))
                        settingsRow(icon: "person", title: "Username", detail: "@\(appState.currentUser?.username ?? "—")")
                    }
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(.white.opacity(0.05))
                            .overlay(
                                RoundedRectangle(cornerRadius: SeenicRadius.md)
                                    .stroke(.white.opacity(0.08), lineWidth: 1)
                            )
                    )
                }

                // Preferences
                VStack(alignment: .leading, spacing: 12) {
                    Text("PREFERENCES")
                        .font(SeenicFont.body(11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.35))
                        .tracking(1.5)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        Toggle(isOn: $notificationsEnabled) {
                            HStack(spacing: 12) {
                                Image(systemName: "bell")
                                    .font(.system(size: 16))
                                    .foregroundStyle(SeenicColor.golden)
                                    .frame(width: 24)
                                Text("Notifications")
                                    .font(SeenicFont.body(16))
                                    .foregroundStyle(.white)
                            }
                        }
                        .tint(SeenicColor.golden)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)

                        Divider().overlay(.white.opacity(0.08))

                        Toggle(isOn: $locationEnabled) {
                            HStack(spacing: 12) {
                                Image(systemName: "location")
                                    .font(.system(size: 16))
                                    .foregroundStyle(SeenicColor.golden)
                                    .frame(width: 24)
                                Text("Location Services")
                                    .font(SeenicFont.body(16))
                                    .foregroundStyle(.white)
                            }
                        }
                        .tint(SeenicColor.golden)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(.white.opacity(0.05))
                            .overlay(
                                RoundedRectangle(cornerRadius: SeenicRadius.md)
                                    .stroke(.white.opacity(0.08), lineWidth: 1)
                            )
                    )
                }

                // About
                VStack(spacing: 0) {
                    NavigationLink {
                        AboutView()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 16))
                                .foregroundStyle(SeenicColor.golden)
                                .frame(width: 24)
                            Text("About Seenic")
                                .font(SeenicFont.body(16))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.3))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .fill(.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .stroke(.white.opacity(0.08), lineWidth: 1)
                        )
                )

                Spacer().frame(height: 12)

                // Sign Out + Delete
                VStack(spacing: 0) {
                    Button {
                        Task {
                            try? await services.auth.signOut()
                            appState.signOut()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                                .font(SeenicFont.body(16, weight: .medium))
                                .foregroundStyle(.red)
                            Spacer()
                        }
                        .padding(.vertical, 16)
                    }

                    Divider().overlay(.white.opacity(0.08))

                    Button {
                        showDeleteConfirm = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Delete Account")
                                .font(SeenicFont.body(16, weight: .medium))
                                .foregroundStyle(.red.opacity(0.6))
                            Spacer()
                        }
                        .padding(.vertical, 16)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .fill(.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .stroke(.white.opacity(0.08), lineWidth: 1)
                        )
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .background(SeenicColor.dark)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .preferredColorScheme(.dark)
        .alert("Delete Account", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {}
        } message: {
            Text("This will permanently delete your account and all your data. This cannot be undone.")
        }
    }

    private func settingsRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(SeenicColor.golden)
                .frame(width: 24)
            Text(title)
                .font(SeenicFont.body(16))
                .foregroundStyle(.white)
            Spacer()
            Text(detail)
                .font(SeenicFont.body(14))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}
