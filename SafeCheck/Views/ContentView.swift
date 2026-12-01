import SwiftUI

/// Root view — routes to the correct screen based on the app phase,
/// applies the selected colour scheme, and hosts a Dark Mode toggle that is
/// visible and tappable on every screen.
struct ContentView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        ZStack {
            model.theme.background.ignoresSafeArea()

            switch model.phase {
            case .welcome:
                WelcomeView()
            case .contactSelection:
                ContactSelectionView()
            case .ready:
                ReadyView()
            case .countingDown:
                CountdownView()
            case .areYouOK:
                AreYouOKView()
            case .alerted:
                AlertedView()
            case .turnedOff:
                TurnedOffView()
            }

            // Dark Mode toggle — always visible, always active.
            VStack {
                HStack {
                    Spacer()
                    DarkModeToggleButton()
                }
                Spacer()
            }
            .padding(12)
        }
        .preferredColorScheme(model.isDarkMode ? .dark : .light)
        .animation(.easeInOut(duration: 0.25), value: model.phase)
        .animation(.easeInOut(duration: 0.25), value: model.isDarkMode)
    }
}

/// The persistent Dark Mode button, pinned top-right and shown on every screen.
struct DarkModeToggleButton: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        Button {
            model.toggleDarkMode()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: model.isDarkMode ? "sun.max.fill" : "moon.stars.fill")
                Text(model.isDarkMode ? "Light" : "Dark")
            }
            .font(.subheadline.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(model.theme.accent.opacity(0.22))
            )
            .overlay(
                Capsule().stroke(model.theme.accent, lineWidth: 1.5)
            )
            .foregroundStyle(model.theme.accent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.isDarkMode ? "Switch to Light Mode" : "Switch to Dark Mode")
        .transition(.opacity)
    }
}

#Preview {
    ContentView().environmentObject(SafeCheckViewModel())
}
