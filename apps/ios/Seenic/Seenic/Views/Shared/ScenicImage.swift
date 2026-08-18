import NukeUI
import Nuke
import SwiftUI

// Shared image view for posts. Wraps Nuke's LazyImage so we get disk + memory
// caching for free. Two variants:
//   .thumb — for grid cells / small tiles. Tries "<name>_thumb.jpg" first and
//            falls back to the original URL if the thumb doesn't exist (posts
//            uploaded before client-side thumbnailing shipped, or bucket
//            variations). Downsampled to ~800px at decode.
//   .full  — for full-screen cards. Shows the (usually cached) thumb
//            underneath while the original loads, so swiping never flashes
//            a blank placeholder.
enum ScenicImageVariant { case thumb, full }

struct ScenicImage: View {
    let url: URL?
    let variant: ScenicImageVariant
    var contentMode: ContentMode = .fill

    // Set when the _thumb request fails — retry with the original URL.
    @State private var thumbFailed = false

    var body: some View {
        switch variant {
        case .thumb:
            thumbBody
        case .full:
            fullBody
        }
    }

    // MARK: Thumb

    private var thumbBody: some View {
        LazyImage(url: thumbFailed ? url : (thumbURL ?? url)) { state in
            ZStack {
                ImagePlaceholder()
                if let image = state.image {
                    image.resizable().aspectRatio(contentMode: contentMode)
                } else if state.error != nil, !thumbFailed, thumbURL != nil {
                    Color.clear.onAppear { thumbFailed = true }
                }
            }
            .animation(.easeOut(duration: 0.2), value: state.image != nil)
        }
        .processors([ImageProcessors.Resize(size: CGSize(width: 800, height: 800),
                                            contentMode: .aspectFill)])
        .priority(.normal)
    }

    // MARK: Full (thumb underlay → crisp original fades in on top)

    private var fullBody: some View {
        ZStack {
            // Underlay: the small variant, almost always already in cache from
            // the grid/feed that led here. Renders instantly.
            ScenicImage(url: url, variant: .thumb, contentMode: contentMode)

            LazyImage(url: url) { state in
                ZStack {
                    if let image = state.image {
                        image.resizable().aspectRatio(contentMode: contentMode)
                    }
                }
                .animation(.easeOut(duration: 0.25), value: state.image != nil)
            }
            .priority(.high)
        }
    }

    private var thumbURL: URL? {
        guard let url else { return nil }
        let s = url.absoluteString
        guard let dot = s.lastIndex(of: ".") else { return nil }
        return URL(string: "\(s[..<dot])_thumb\(s[dot...])")
    }
}

// MARK: - Placeholder

/// Neutral loading surface that reads correctly on both the light and dark
/// screens (the old `mist` placeholder flashed white on dark backgrounds).
struct ImagePlaceholder: View {
    var body: some View {
        Rectangle()
            .fill(SeenicColor.textMuted.opacity(0.16))
            .shimmer()
    }
}

// MARK: - Prefetching

/// Warms Nuke's cache for upcoming posts (both thumb and full variants) so
/// scrolling/swiping hits cache instead of the network.
enum ScenicImagePrefetcher {
    private static let prefetcher = ImagePrefetcher()

    static func prefetch(_ posts: [Post]) {
        var urls: [URL] = []
        for post in posts {
            urls.append(post.imageURL)
            let s = post.imageURL.absoluteString
            if let dot = s.lastIndex(of: "."),
               let thumb = URL(string: "\(s[..<dot])_thumb\(s[dot...])") {
                urls.append(thumb)
            }
        }
        prefetcher.startPrefetching(with: urls)
    }
}
