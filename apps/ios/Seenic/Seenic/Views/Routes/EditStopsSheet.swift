import SwiftUI

/// Reorder or remove the stops of a saved route. Saving replaces the stop
/// list server-side (visited state resets for changed routes by design —
/// positions are rewritten).
struct EditStopsSheet: View {
    let bundle: RouteWithStops
    let onSave: ([String]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var posts: [Post] = []

    var body: some View {
        NavigationStack {
            Group {
                if posts.isEmpty {
                    EmptyStateView(
                        icon: "mappin.slash",
                        title: "No stops left",
                        subtitle: "Save to remove all stops, or cancel to keep the route as it was."
                    )
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(posts) { post in
                            HStack(spacing: 12) {
                                AsyncImage(url: post.imageURL) { phase in
                                    switch phase {
                                    case .success(let img): img.resizable().aspectRatio(contentMode: .fill)
                                    default: SeenicColor.mist
                                    }
                                }
                                .frame(width: 40, height: 40)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(post.title)
                                        .font(SeenicFont.body(14, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text(post.location)
                                        .font(SeenicFont.body(11))
                                        .foregroundStyle(.white.opacity(0.5))
                                        .lineLimit(1)
                                }
                            }
                            .listRowBackground(Color.white.opacity(0.05))
                        }
                        .onMove { from, to in
                            posts.move(fromOffsets: from, toOffset: to)
                        }
                        .onDelete { offsets in
                            posts.remove(atOffsets: offsets)
                        }
                    }
                    .listStyle(.plain)
                    .environment(\.editMode, .constant(.active))
                    .scrollContentBackground(.hidden)
                }
            }
            .background(SeenicColor.dark)
            .navigationTitle("Edit Stops")
            .navigationBarTitleDisplayMode(.inline)
            .preferredColorScheme(.dark)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.white.opacity(0.6))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        onSave(posts.map(\.id))
                        dismiss()
                    }
                    .font(SeenicFont.body(16, weight: .semibold))
                    .foregroundStyle(SeenicColor.golden)
                }
            }
        }
        .onAppear {
            posts = bundle.orderedPosts
        }
    }
}
