import SwiftUI

/// A reusable one-message-at-a-time carousel with manual Next/Back stepping,
/// optional auto-advance, and optional auto-dismiss. Used for the "Why
/// SafeCheck asks" notice and the "How to say I'm OK" guidance.
struct MessageCarouselView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    let messages: [String]
    var autoAdvanceSeconds: Double? = nil   // nil = manual stepping only
    var autoDismissSeconds: Double? = nil   // nil = stays until user dismisses
    var onDismiss: (() -> Void)? = nil

    @State private var currentIndex = 0
    @State private var dismissed = false
    @State private var advanceTask: Task<Void, Never>?
    @State private var dismissTask: Task<Void, Never>?

    var body: some View {
        if !dismissed {
            VStack(spacing: 14) {
                // ---- Message area (sizes to its content, never clips) ----
                Text(messages[currentIndex])
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(model.theme.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .id(currentIndex)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.25), value: currentIndex)

                // ---- Page dots ----
                HStack(spacing: 6) {
                    ForEach(0..<messages.count, id: \.self) { i in
                        Circle()
                            .fill(i == currentIndex ? model.theme.accent : model.theme.secondaryText.opacity(0.35))
                            .frame(width: 8, height: 8)
                    }
                }

                // ---- Manual stepping ----
                HStack {
                    Button("Back") {
                        if currentIndex > 0 { currentIndex -= 1 }
                    }
                    .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))
                    .disabled(currentIndex == 0)
                    .opacity(currentIndex == 0 ? 0.4 : 1)

                    Spacer()

                    if currentIndex < messages.count - 1 {
                        Button("Next") {
                            currentIndex += 1
                        }
                        .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
                    } else {
                        Button("Got It") {
                            dismiss()
                        }
                        .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
                    }
                }
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 14).fill(model.theme.card))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(model.theme.accent.opacity(0.5), lineWidth: 1))
            .onAppear { startTimers() }
            .onDisappear { cancelTimers() }
        }
    }

    private func startTimers() {
        cancelTimers()
        if let adv = autoAdvanceSeconds {
            advanceTask = Task {
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: UInt64(adv * 1_000_000_000))
                    guard !Task.isCancelled else { return }
                    await MainActor.run {
                        if currentIndex < messages.count - 1 { currentIndex += 1 }
                    }
                }
            }
        }
        if let dis = autoDismissSeconds {
            dismissTask = Task {
                try? await Task.sleep(nanoseconds: UInt64(dis * 1_000_000_000))
                guard !Task.isCancelled else { return }
                await MainActor.run { dismiss() }
            }
        }
    }

    private func cancelTimers() {
        advanceTask?.cancel()
        dismissTask?.cancel()
        advanceTask = nil
        dismissTask = nil
    }

    private func dismiss() {
        cancelTimers()
        dismissed = true
        onDismiss?()
    }
}
