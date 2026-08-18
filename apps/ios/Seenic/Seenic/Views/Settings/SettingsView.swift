import SwiftUI

struct SettingsView: View {
    @Environment(\.appState) private var appState
    @Environment(\.services) private var services
    @State private var showDeleteConfirm = false
    @State private var isDeleting = false
    @State private var deleteError: String?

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
                        systemSettingsRow(icon: "bell", title: "Notifications")
                        Divider().overlay(.white.opacity(0.08))
                        systemSettingsRow(icon: "location", title: "Location Services")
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

                // Privacy & Safety
                VStack(alignment: .leading, spacing: 12) {
                    Text("PRIVACY & SAFETY")
                        .font(SeenicFont.body(11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.35))
                        .tracking(1.5)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        NavigationLink {
                            BlockedUsersView()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "hand.raised")
                                    .font(.system(size: 16))
                                    .foregroundStyle(SeenicColor.golden)
                                    .frame(width: 24)
                                Text("Blocked Users")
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
                            if isDeleting {
                                ProgressView()
                                    .tint(.red)
                            } else {
                                Text("Delete Account")
                                    .font(SeenicFont.body(16, weight: .medium))
                                    .foregroundStyle(.red.opacity(0.6))
                            }
                            Spacer()
                        }
                        .padding(.vertical, 16)
                    }
                    .disabled(isDeleting)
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
            Button("Delete", role: .destructive) {
                Task { await deleteAccount() }
            }
        } message: {
            Text("This will permanently delete your account and all your data. This cannot be undone.")
        }
        .alert("Couldn't Delete Account", isPresented: .init(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } }
        )) {
            Button("OK", role: .cancel) { deleteError = nil }
        } message: {
            Text(deleteError ?? "")
        }
    }

    private func deleteAccount() async {
        isDeleting = true
        do {
            try await services.moderation.deleteAccount()
            appState.signOut()
        } catch {
            deleteError = "Something went wrong deleting your account. Please try again or contact support."
        }
        isDeleting = false
    }

    private func systemSettingsRow(icon: String, title: String) -> some View {
        Button {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(SeenicColor.golden)
                    .frame(width: 24)
                Text(title)
                    .font(SeenicFont.body(16))
                    .foregroundStyle(.white)
                Spacer()
                Text("System Settings")
                    .font(SeenicFont.body(13))
                    .foregroundStyle(.white.opacity(0.35))
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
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
