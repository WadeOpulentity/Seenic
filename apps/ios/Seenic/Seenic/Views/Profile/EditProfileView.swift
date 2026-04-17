import SwiftUI
import PhotosUI

struct EditProfileView: View {
    var onSaved: (() async -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appState) private var appState
    @Environment(\.services) private var services

    @State private var displayName = ""
    @State private var username = ""
    @State private var bio = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var avatarImage: UIImage?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Avatar
                    VStack(spacing: 8) {
                        if let avatarImage {
                            Image(uiImage: avatarImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())
                        } else {
                            AvatarView(
                                imageURL: appState.currentUser?.avatarURL,
                                fallbackInitial: displayName,
                                size: 80
                            )
                        }

                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Text("Change photo")
                                .font(SeenicFont.body(14, weight: .medium))
                                .foregroundStyle(SeenicColor.golden)
                        }
                        .onChange(of: selectedPhoto) { _, newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self),
                                   let image = UIImage(data: data) {
                                    avatarImage = image
                                }
                            }
                        }
                    }
                    .padding(.top, 24)

                    // Fields
                    VStack(spacing: 16) {
                        editField("Display Name", text: $displayName)
                        editField("Username", text: $username)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Bio")
                                .font(SeenicFont.body(13, weight: .medium))
                                .foregroundStyle(SeenicColor.textMuted)

                            TextEditor(text: $bio)
                                .font(SeenicFont.body(16))
                                .foregroundStyle(SeenicColor.text)
                                .frame(height: 80)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                                        .fill(.white.opacity(0.7))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                                .stroke(SeenicColor.mist, lineWidth: 1)
                                        )
                                )
                                .scrollContentBackground(.hidden)
                        }
                    }
                    .padding(.horizontal, 24)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(SeenicColor.bg)
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(SeenicColor.textMuted)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        saveProfile()
                    }
                    .font(SeenicFont.body(16, weight: .semibold))
                    .foregroundStyle(SeenicColor.golden)
                    .disabled(isSaving)
                }
            }
            .onAppear {
                if let user = appState.currentUser {
                    displayName = user.displayName
                    username = user.username
                    bio = user.bio ?? ""
                }
            }
        }
    }

    private func saveProfile() {
        isSaving = true
        Task {
            var updates = ProfileUpdate()
            updates.displayName = displayName.trimmingCharacters(in: .whitespaces)
            updates.username = username.trimmingCharacters(in: .whitespaces)
            updates.bio = bio.trimmingCharacters(in: .whitespaces)

            // Upload avatar if changed
            if let avatarImage,
               let imageData = avatarImage.jpegData(compressionQuality: 0.8),
               let userId = appState.currentUser?.id {
                let path = "\(userId)/avatar.jpg"
                if let url = try? await services.images.uploadImage(imageData, bucket: "avatars", path: path) {
                    updates.avatarUrl = url.absoluteString
                }
            }

            if let updatedUser = try? await services.users.updateProfile(updates) {
                appState.currentUser = updatedUser
            }

            isSaving = false
            await onSaved?()
            dismiss()
        }
    }

    private func editField(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(SeenicFont.body(13, weight: .medium))
                .foregroundStyle(SeenicColor.textMuted)

            TextField(label, text: text)
                .font(SeenicFont.body(16))
                .foregroundStyle(SeenicColor.text)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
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
}
