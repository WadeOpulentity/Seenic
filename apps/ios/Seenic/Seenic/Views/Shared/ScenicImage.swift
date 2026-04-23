import NukeUI
import Nuke
import SwiftUI

// Shared image view for posts. Wraps Nuke's LazyImage so we get disk + memory
// caching for free. Two variants:
//   .thumb — for grid cells. Requests "<id>_thumb.jpg" (uploaded by the bot
//            publisher) and downsamples to ~800px on disk-decode.
//   .full  — for the full-screen feed card. Requests the original URL at high
//            priority and skips downsampling.
enum ScenicImageVariant { case thumb, full }

struct ScenicImage: View {
    let url: URL?
    let variant: ScenicImageVariant
    var contentMode: ContentMode = .fill

    var body: some View {
        LazyImage(url: resolvedURL) { state in
            if let image = state.image {
                image.resizable().aspectRatio(contentMode: contentMode)
            } else {
                SeenicColor.mist
            }
        }
        .processors(processors)
        .priority(variant == .thumb ? .normal : .high)
    }

    private var resolvedURL: URL? {
        guard variant == .thumb, let url else { return url }
        // Insert "_thumb" before the file extension. Bot publisher uploads
        // bot/<id>.jpg + bot/<id>_thumb.jpg. For non-bot URLs without a
        // matching thumb in storage, Nuke falls back to a 404 → placeholder
        // remains. Real-user uploads should also get this treatment server-side
        // when added.
        let s = url.absoluteString
        guard let dot = s.lastIndex(of: ".") else { return url }
        let path = s[..<dot]
        let ext = s[dot...]
        return URL(string: "\(path)_thumb\(ext)")
    }

    private var processors: [any ImageProcessing] {
        switch variant {
        case .thumb:
            // Resize at decode time so the in-memory bitmap is small even if
            // an oversized fallback image (e.g. the original) loads.
            return [ImageProcessors.Resize(size: CGSize(width: 800, height: 800),
                                           contentMode: .aspectFill)]
        case .full:
            return []
        }
    }
}
