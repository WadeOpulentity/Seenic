import SwiftUI
import PhotosUI
import MapKit
import CoreLocation

@Observable
final class CreatePostState {
    // Step tracking
    var currentStep: CreateStep = .photo

    // Photo
    var selectedImage: UIImage? = nil
    var photoPickerItem: PhotosPickerItem? = nil

    // Details
    var title: String = ""
    var description: String = ""

    // Location (auto-filled from GPS, user can change)
    var locationName: String = ""
    var latitude: Double = 0
    var longitude: Double = 0
    var hasAutoFilledLocation: Bool = false

    // Category
    var categoryLabel: String? = nil
    var categoryIcon: String? = nil

    // State
    var isSubmitting: Bool = false
    var error: String? = nil

    enum CreateStep: Int, CaseIterable {
        case photo = 0
        case details = 1
        case location = 2
        case category = 3
        case preview = 4
    }

    var canAdvance: Bool {
        switch currentStep {
        case .photo: return selectedImage != nil
        case .details: return !title.trimmingCharacters(in: .whitespaces).isEmpty
        case .location: return !locationName.trimmingCharacters(in: .whitespaces).isEmpty
        case .category: return true
        case .preview: return true
        }
    }

    func advance() {
        guard let nextStep = CreateStep(rawValue: currentStep.rawValue + 1) else { return }
        currentStep = nextStep
    }

    func goBack() {
        guard let prevStep = CreateStep(rawValue: currentStep.rawValue - 1) else { return }
        currentStep = prevStep
    }

    func reset() {
        currentStep = .photo
        selectedImage = nil
        photoPickerItem = nil
        title = ""
        description = ""
        locationName = ""
        latitude = 0
        longitude = 0
        hasAutoFilledLocation = false
        categoryLabel = nil
        categoryIcon = nil
        isSubmitting = false
        error = nil
    }

    /// Auto-fill location from the device's current GPS
    func autoFillLocation(from locationManager: LocationManager) {
        guard !hasAutoFilledLocation, let loc = locationManager.lastLocation else { return }
        hasAutoFilledLocation = true
        latitude = loc.coordinate.latitude
        longitude = loc.coordinate.longitude

        CLGeocoder().reverseGeocodeLocation(loc) { [weak self] placemarks, _ in
            guard let self else { return }
            if let placemark = placemarks?.first {
                let parts = [placemark.locality, placemark.administrativeArea].compactMap { $0 }
                if !parts.isEmpty {
                    self.locationName = parts.joined(separator: ", ")
                }
            }
        }
    }

    func submit(postService: PostServiceProtocol) async throws -> Post {
        guard let image = selectedImage,
              let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw ServiceError.unknown
        }

        isSubmitting = true
        error = nil

        do {
            let post = try await postService.createPost(
                title: title.trimmingCharacters(in: .whitespaces),
                description: description.trimmingCharacters(in: .whitespaces),
                locationName: locationName.trimmingCharacters(in: .whitespaces),
                latitude: latitude,
                longitude: longitude,
                categoryLabel: categoryLabel,
                categoryIcon: categoryIcon,
                imageData: imageData
            )
            isSubmitting = false
            return post
        } catch {
            self.error = error.localizedDescription
            isSubmitting = false
            throw error
        }
    }
}
