import SwiftUI
import Supabase

struct OnboardingContainerView: View {
    let onComplete: () -> Void

    @State private var currentPage = 0
    @State private var selectedInterests: Set<String> = []
    @State private var isSaving = false
    @Environment(\.locationManager) private var locationManager
    @Environment(\.appState) private var appState

    private let totalPages = 4

    var body: some View {
        ZStack {
            // Background
            SeenicColor.dark
                .ignoresSafeArea()

            // Current page
            Group {
                switch currentPage {
                case 0:
                    welcomePage
                case 1:
                    interestsPage
                case 2:
                    locationPage
                case 3:
                    notificationsPage
                default:
                    EmptyView()
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))

            // Bottom controls
            VStack {
                Spacer()

                // Page dots
                HStack(spacing: 8) {
                    ForEach(0..<totalPages, id: \.self) { i in
                        Capsule()
                            .fill(i == currentPage ? SeenicColor.golden : .white.opacity(0.15))
                            .frame(width: i == currentPage ? 24 : 8, height: 4)
                    }
                }
                .padding(.bottom, 50)
            }

            if isSaving {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                ProgressView()
                    .tint(SeenicColor.golden)
                    .scaleEffect(1.5)
            }
        }
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.35), value: currentPage)
    }

    // MARK: - Page 1: Welcome

    private var welcomePage: some View {
        VStack(spacing: 0) {
            Spacer()

            // Squiggle icon (from logo)
            WaveShape()
                .stroke(.white.opacity(0.15), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 80, height: 30)
                .padding(.bottom, 32)

            Text("Welcome to Seenic")
                .font(SeenicFont.display(34, weight: .light))
                .italic()
                .foregroundStyle(.white)
                .padding(.bottom, 12)

            Text("Discover real places shared by real people.\nYour travel log for the views worth remembering.")
                .font(SeenicFont.body(16))
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .padding(.horizontal, 40)

            Spacer()

            Button { advance() } label: {
                Text("Get Started")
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
            .padding(.bottom, 80)
        }
    }

    // MARK: - Page 2: Interests

    private var interestsPage: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 80)

            Text("What draws you outside?")
                .font(SeenicFont.display(28, weight: .medium))
                .italic()
                .foregroundStyle(.white)
                .padding(.bottom, 8)

            Text("Pick at least 3 so we can personalize your feed.")
                .font(SeenicFont.body(15))
                .foregroundStyle(.white.opacity(0.45))
                .padding(.bottom, 32)

            // Interest grid
            let columns = [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
            ]

            ScrollView {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(InterestOption.all) { interest in
                        let selected = selectedInterests.contains(interest.id)
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                if selected {
                                    selectedInterests.remove(interest.id)
                                } else {
                                    selectedInterests.insert(interest.id)
                                }
                            }
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: interest.icon)
                                    .font(.system(size: 22, weight: .medium))
                                Text(interest.label)
                                    .font(SeenicFont.body(12, weight: .medium))
                            }
                            .foregroundStyle(selected ? .white : .white.opacity(0.5))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(selected ? SeenicColor.golden.opacity(0.25) : .white.opacity(0.05))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(selected ? SeenicColor.golden : .white.opacity(0.08), lineWidth: 1)
                                    )
                            )
                        }
                    }
                }
                .padding(.horizontal, 28)
            }
            .scrollIndicators(.hidden)

            Spacer()

            Button { advance() } label: {
                Text(selectedInterests.count >= 3 ? "Continue" : "Pick \(3 - selectedInterests.count) more")
                    .font(SeenicFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: SeenicRadius.md)
                            .fill(selectedInterests.count >= 3
                                  ? SeenicColor.goldenGradient
                                  : LinearGradient(colors: [.white.opacity(0.1), .white.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
                    )
            }
            .disabled(selectedInterests.count < 3)
            .padding(.horizontal, 28)
            .padding(.bottom, 80)
        }
    }

    // MARK: - Page 3: Location

    private var locationPage: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(systemName: "location.circle")
                .font(.system(size: 48, weight: .thin))
                .foregroundStyle(SeenicColor.golden)
                .padding(.bottom, 24)

            Text("Find places near you")
                .font(SeenicFont.display(28, weight: .medium))
                .italic()
                .foregroundStyle(.white)
                .padding(.bottom, 10)

            Text("Seenic uses your location to show you\nscenes nearby and along your route.")
                .font(SeenicFont.body(15))
                .foregroundStyle(.white.opacity(0.45))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: 14) {
                Button {
                    locationManager.requestPermission()
                    advance()
                } label: {
                    Text("Enable Location")
                        .font(SeenicFont.body(17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .fill(SeenicColor.goldenGradient)
                        )
                }

                Button { advance() } label: {
                    Text("Not now")
                        .font(SeenicFont.body(15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 80)
        }
    }

    // MARK: - Page 4: Notifications

    private var notificationsPage: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(systemName: "bell.circle")
                .font(.system(size: 48, weight: .thin))
                .foregroundStyle(SeenicColor.golden)
                .padding(.bottom, 24)

            Text("Stay in the loop")
                .font(SeenicFont.display(28, weight: .medium))
                .italic()
                .foregroundStyle(.white)
                .padding(.bottom, 10)

            Text("Get notified when friends share new scenes,\nor when a view near you is trending.")
                .font(SeenicFont.body(15))
                .foregroundStyle(.white.opacity(0.45))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: 14) {
                Button {
                    requestNotifications()
                    completeOnboarding()
                } label: {
                    Text("Enable Notifications")
                        .font(SeenicFont.body(17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                .fill(SeenicColor.goldenGradient)
                        )
                }

                Button { completeOnboarding() } label: {
                    Text("Maybe later")
                        .font(SeenicFont.body(15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 80)
        }
    }

    // MARK: - Helpers

    private func advance() {
        withAnimation {
            currentPage += 1
        }
    }

    private func requestNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    private func completeOnboarding() {
        guard !isSaving else { return }
        isSaving = true

        Task {
            // Persist interests and onboarding flag to Supabase
            if let userId = appState.currentUser?.id {
                struct OnboardingUpdate: Encodable {
                    let interests: [String]
                    let hasCompletedOnboarding: Bool

                    enum CodingKeys: String, CodingKey {
                        case interests
                        case hasCompletedOnboarding = "has_completed_onboarding"
                    }
                }

                let update = OnboardingUpdate(
                    interests: Array(selectedInterests),
                    hasCompletedOnboarding: true
                )

                do {
                    try await SupabaseClientManager.shared.client
                        .from("profiles")
                        .update(update)
                        .eq("id", value: userId)
                        .execute()
                } catch {
                    // Continue even if save fails — we still have local state
                }
            }

            appState.completeOnboarding()
            isSaving = false
            onComplete()
        }
    }
}

// MARK: - Interest Data

struct InterestOption: Identifiable {
    let id: String
    let label: String
    let icon: String
}

extension InterestOption {
    static let all: [InterestOption] = [
        InterestOption(id: "trails", label: "Trails", icon: "figure.hiking"),
        InterestOption(id: "mountains", label: "Mountains", icon: "mountain.2"),
        InterestOption(id: "beaches", label: "Beaches", icon: "water.waves"),
        InterestOption(id: "sunsets", label: "Sunsets", icon: "sunset"),
        InterestOption(id: "lakes", label: "Lakes", icon: "drop"),
        InterestOption(id: "forests", label: "Forests", icon: "leaf"),
        InterestOption(id: "skylines", label: "Skylines", icon: "building.2"),
        InterestOption(id: "desert", label: "Desert", icon: "sun.max"),
        InterestOption(id: "ocean", label: "Ocean", icon: "wind"),
        InterestOption(id: "nightsky", label: "Night Sky", icon: "sparkles"),
        InterestOption(id: "waterfalls", label: "Waterfalls", icon: "humidity"),
        InterestOption(id: "hidden", label: "Hidden Gems", icon: "eye"),
    ]
}

// MARK: - Wave shape from Seenic logo

struct WaveShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let mid = rect.midY

        path.move(to: CGPoint(x: 0, y: mid))
        path.addCurve(
            to: CGPoint(x: w * 0.25, y: mid),
            control1: CGPoint(x: w * 0.08, y: mid - h * 0.8),
            control2: CGPoint(x: w * 0.17, y: mid + h * 0.8)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: mid),
            control1: CGPoint(x: w * 0.33, y: mid - h * 0.8),
            control2: CGPoint(x: w * 0.42, y: mid + h * 0.8)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.75, y: mid),
            control1: CGPoint(x: w * 0.58, y: mid - h * 0.8),
            control2: CGPoint(x: w * 0.67, y: mid + h * 0.8)
        )
        path.addCurve(
            to: CGPoint(x: w, y: mid),
            control1: CGPoint(x: w * 0.83, y: mid - h * 0.6),
            control2: CGPoint(x: w * 0.92, y: mid)
        )
        return path
    }
}
