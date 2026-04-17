import SwiftUI
import PhotosUI

struct CreatePostView: View {
    var onPostCreated: (() -> Void)? = nil

    @State private var state = CreatePostState()
    @State private var showCamera = false
    @State private var showSourcePicker = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.services) private var services
    @Environment(\.locationManager) private var locationManager

    var body: some View {
        NavigationStack {
            ZStack {
                SeenicColor.dark
                    .ignoresSafeArea()

                Group {
                    switch state.currentStep {
                    case .photo:
                        photoStep
                    case .details:
                        detailsStep
                    case .location:
                        locationStep
                    case .category:
                        categoryStep
                    case .preview:
                        previewStep
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))

                if state.isSubmitting {
                    Color.black.opacity(0.5)
                        .ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(SeenicColor.golden)
                            .scaleEffect(1.5)
                        Text("Posting your scenic...")
                            .font(SeenicFont.body(15))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
            }
            .animation(.easeInOut(duration: 0.3), value: state.currentStep)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if state.currentStep == .photo {
                            dismiss()
                        } else {
                            state.goBack()
                        }
                    } label: {
                        if state.currentStep == .photo {
                            Image(systemName: "xmark")
                                .foregroundStyle(.white)
                        } else {
                            Image(systemName: "chevron.left")
                                .foregroundStyle(.white)
                        }
                    }
                }

                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        ForEach(0..<5) { i in
                            Capsule()
                                .fill(i <= state.currentStep.rawValue ? SeenicColor.golden : .white.opacity(0.15))
                                .frame(width: i == state.currentStep.rawValue ? 20 : 8, height: 4)
                        }
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .alert("Error", isPresented: .init(
            get: { state.error != nil },
            set: { if !$0 { state.error = nil } }
        )) {
            Button("OK") { state.error = nil }
        } message: {
            Text(state.error ?? "")
        }
        .onAppear {
            // Auto-fill location from GPS on open
            state.autoFillLocation(from: locationManager)
        }
    }

    // MARK: - Step 1: Photo

    private var photoStep: some View {
        VStack(spacing: 24) {
            Spacer()

            if let image = state.selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 280, height: 380)
                    .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.lg))
                    .photoCardShadow()
            } else {
                RoundedRectangle(cornerRadius: SeenicRadius.lg)
                    .fill(.white.opacity(0.05))
                    .frame(width: 280, height: 380)
                    .overlay(
                        VStack(spacing: 12) {
                            Image(systemName: "camera.viewfinder")
                                .font(.system(size: 40, weight: .thin))
                                .foregroundStyle(SeenicColor.golden)
                            Text("Capture your view")
                                .font(SeenicFont.body(16, weight: .medium))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: SeenicRadius.lg)
                            .stroke(.white.opacity(0.08), lineWidth: 1)
                    )
            }

            // Two options: Take Photo or Pick from Library
            HStack(spacing: 16) {
                Button {
                    showCamera = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 16))
                        Text("Take Photo")
                            .font(SeenicFont.body(14, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        Capsule().fill(SeenicColor.golden.opacity(0.3))
                            .overlay(Capsule().stroke(SeenicColor.golden.opacity(0.5), lineWidth: 1))
                    )
                }

                PhotosPicker(selection: $state.photoPickerItem, matching: .images) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 16))
                        Text("Library")
                            .font(SeenicFont.body(14, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        Capsule().fill(.white.opacity(0.08))
                            .overlay(Capsule().stroke(.white.opacity(0.15), lineWidth: 1))
                    )
                }
            }
            .onChange(of: state.photoPickerItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        state.selectedImage = uiImage
                    }
                }
            }

            Spacer()

            nextButton
        }
        .padding(.horizontal, 28)
        .fullScreenCover(isPresented: $showCamera) {
            CameraView { image in
                state.selectedImage = image
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Step 2: Details

    private var detailsStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Spacer().frame(height: 20)

                Text("Tell us about this view")
                    .font(SeenicFont.display(28, weight: .medium))
                    .italic()
                    .foregroundStyle(.white)

                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Title")
                            .font(SeenicFont.body(13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                        TextField("Hidden Falls Trail", text: $state.title)
                            .textFieldStyle(.plain)
                            .font(SeenicFont.body(16))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: SeenicRadius.md)
                                    .fill(.white.opacity(0.06))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                                            .stroke(.white.opacity(0.1), lineWidth: 1)
                                    )
                            )
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description")
                            .font(SeenicFont.body(13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                        TextEditor(text: $state.description)
                            .font(SeenicFont.body(16))
                            .foregroundStyle(.white)
                            .frame(height: 120)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: SeenicRadius.md)
                                    .fill(.white.opacity(0.06))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                                            .stroke(.white.opacity(0.1), lineWidth: 1)
                                    )
                            )
                            .scrollContentBackground(.hidden)
                    }
                }

                Spacer()

                nextButton
            }
            .padding(.horizontal, 28)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - Step 3: Location

    private var locationStep: some View {
        LocationPickerView(
            locationName: $state.locationName,
            latitude: $state.latitude,
            longitude: $state.longitude,
            onContinue: { state.advance() }
        )
    }

    // MARK: - Step 4: Category

    private var categoryStep: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 20)

                Text("What kind of view is this?")
                    .font(SeenicFont.display(28, weight: .medium))
                    .italic()
                    .foregroundStyle(.white)

                Text("Optional — helps others find this scenic")
                    .font(SeenicFont.body(14))
                    .foregroundStyle(.white.opacity(0.4))

                let columns = [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                ]

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(InterestOption.all) { option in
                        let isSelected = state.categoryLabel == option.label
                        Button {
                            if isSelected {
                                state.categoryLabel = nil
                                state.categoryIcon = nil
                            } else {
                                state.categoryLabel = option.label
                                state.categoryIcon = option.icon
                            }
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: option.icon)
                                    .font(.system(size: 22, weight: .medium))
                                Text(option.label)
                                    .font(SeenicFont.body(12, weight: .medium))
                            }
                            .foregroundStyle(isSelected ? .white : .white.opacity(0.5))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(isSelected ? SeenicColor.golden.opacity(0.25) : .white.opacity(0.05))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(isSelected ? SeenicColor.golden : .white.opacity(0.08), lineWidth: 1)
                                    )
                            )
                        }
                    }
                }
                .padding(.horizontal, 28)

                Spacer()

                nextButton
                    .padding(.horizontal, 28)
            }
        }
    }

    // MARK: - Step 5: Preview

    private var previewStep: some View {
        VStack(spacing: 20) {
            Spacer().frame(height: 20)

            Text("Looking good")
                .font(SeenicFont.display(28, weight: .medium))
                .italic()
                .foregroundStyle(.white)

            if let image = state.selectedImage {
                ZStack(alignment: .bottomLeading) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 300, height: 400)

                    LinearGradient(
                        colors: [.clear, .black.opacity(0.7)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                    .frame(width: 300, height: 400)

                    VStack(alignment: .leading, spacing: 4) {
                        if let label = state.categoryLabel {
                            Text(label.uppercased())
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.5)
                                .foregroundStyle(.white.opacity(0.55))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(.white.opacity(0.12)))
                        }

                        Text(state.title)
                            .font(SeenicFont.display(22, weight: .bold))
                            .italic()
                            .foregroundStyle(.white)

                        HStack(spacing: 5) {
                            Image(systemName: "mappin")
                                .font(.system(size: 10))
                            Text(state.locationName)
                                .font(SeenicFont.body(13, weight: .medium))
                        }
                        .foregroundStyle(.white.opacity(0.6))
                    }
                    .padding(16)
                }
                .frame(width: 300, height: 400)
                .clipShape(RoundedRectangle(cornerRadius: SeenicRadius.lg))
                .photoCardShadow()
            }

            Spacer()

            Button {
                Task {
                    do {
                        _ = try await state.submit(postService: services.posts)
                        onPostCreated?()
                        dismiss()
                    } catch {}
                }
            } label: {
                Text("Post Scenic")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(SeenicColor.goldenGradient)
                    )
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Shared

    private var nextButton: some View {
        Button {
            state.advance()
        } label: {
            Text("Continue")
                .font(SeenicFont.body(17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                        .fill(state.canAdvance
                              ? SeenicColor.goldenGradient
                              : LinearGradient(colors: [.white.opacity(0.1), .white.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
                )
        }
        .disabled(!state.canAdvance)
        .padding(.bottom, 40)
    }
}

// MARK: - Camera View (UIImagePickerController wrapper)

struct CameraView: UIViewControllerRepresentable {
    var onImageCaptured: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onImageCaptured: onImageCaptured)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onImageCaptured: (UIImage) -> Void

        init(onImageCaptured: @escaping (UIImage) -> Void) {
            self.onImageCaptured = onImageCaptured
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                onImageCaptured(image)
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
