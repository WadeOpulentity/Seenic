import SwiftUI

/// What is being reported — routes the submission to the right service call.
enum ReportTarget {
    case post(id: String)
    case comment(id: String)
    case user(id: String, username: String)
    case route(id: String)

    var noun: String {
        switch self {
        case .post: return "post"
        case .comment: return "comment"
        case .user: return "user"
        case .route: return "route"
        }
    }
}

struct ReportSheet: View {
    let target: ReportTarget
    @Environment(\.dismiss) private var dismiss
    @Environment(\.services) private var services

    @State private var selectedReason: ReportReason?
    @State private var details = ""
    @State private var isSubmitting = false
    @State private var submitError: String?
    @State private var submitted = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if submitted {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(SeenicColor.golden)
                        Text("Report submitted")
                            .font(SeenicFont.body(18, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Thanks for helping keep Seenic safe.\nOur team will review this \(target.noun) within 24 hours.")
                            .font(SeenicFont.body(14))
                            .foregroundStyle(.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                    }
                    Spacer()
                    SeenicButton(title: "Done") { dismiss() }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            Text("Why are you reporting this \(target.noun)?")
                                .font(SeenicFont.body(15, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                                .padding(.top, 8)

                            VStack(spacing: 0) {
                                ForEach(ReportReason.allCases) { reason in
                                    Button {
                                        selectedReason = reason
                                        HapticEngine.selection()
                                    } label: {
                                        HStack {
                                            Text(reason.label)
                                                .font(SeenicFont.body(16))
                                                .foregroundStyle(.white)
                                            Spacer()
                                            Image(systemName: selectedReason == reason ? "checkmark.circle.fill" : "circle")
                                                .font(.system(size: 20))
                                                .foregroundStyle(selectedReason == reason ? SeenicColor.golden : .white.opacity(0.2))
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 14)
                                    }
                                    if reason != ReportReason.allCases.last {
                                        Divider().overlay(.white.opacity(0.08))
                                    }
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

                            TextField("Add details (optional)", text: $details, axis: .vertical)
                                .font(SeenicFont.body(15))
                                .foregroundStyle(.white)
                                .lineLimit(3...6)
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: SeenicRadius.md)
                                        .fill(.white.opacity(0.05))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: SeenicRadius.md)
                                                .stroke(.white.opacity(0.08), lineWidth: 1)
                                        )
                                )

                            if let submitError {
                                Text(submitError)
                                    .font(SeenicFont.body(13))
                                    .foregroundStyle(.red.opacity(0.9))
                            }
                        }
                        .padding(.horizontal, 20)
                    }

                    SeenicButton(title: isSubmitting ? "Submitting…" : "Submit Report") {
                        await submit()
                    }
                    .disabled(selectedReason == nil || isSubmitting)
                    .opacity(selectedReason == nil ? 0.4 : 1)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
            .background(SeenicColor.dark)
            .navigationTitle("Report")
            .navigationBarTitleDisplayMode(.inline)
            .preferredColorScheme(.dark)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
    }

    private func submit() async {
        guard let reason = selectedReason, !isSubmitting else { return }
        isSubmitting = true
        submitError = nil
        do {
            switch target {
            case .post(let id):
                try await services.moderation.reportPost(id: id, reason: reason, details: details)
            case .comment(let id):
                try await services.moderation.reportComment(id: id, reason: reason, details: details)
            case .user(let id, _):
                try await services.moderation.reportUser(id: id, reason: reason, details: details)
            case .route(let id):
                try await services.moderation.reportRoute(id: id, reason: reason, details: details)
            }
            submitted = true
            HapticEngine.success()
        } catch {
            submitError = "Couldn't submit the report. Please try again."
        }
        isSubmitting = false
    }
}
