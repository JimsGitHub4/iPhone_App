import SwiftUI

/// Root view — routes to the correct screen based on the app phase,
/// applies the selected colour scheme, and hosts a three-way appearance toggle
/// (Dark / Light / System) that is visible and tappable on every screen.
struct ContentView: View {
    @EnvironmentObject var model: SafeCheckViewModel
    @Environment(\.colorScheme) var systemColorScheme

    var body: some View {
        ZStack {
            model.theme.background.ignoresSafeArea()

            switch model.phase {
            case .welcome:
                WelcomeView()
            case .contactSelection:
                ContactSelectionView()
            case .okGuidance:
                OKGuidanceView()
            case .ready:
                ReadyView()
            case .countingDown:
                CountdownView()
            case .areYouOK:
                AreYouOKView()
            case .alerted:
                AlertedView()
            case .restartCountdown:
                RestartCountdownView()
            case .restartPrompt:
                RestartPromptView()
            case .dormant:
                DormantView()
            case .turnedOff:
                TurnedOffView()
            }

            // Appearance toggle — always visible, always active.
            VStack {
                HStack {
                    Spacer()
                    AppearanceToggleButton()
                }
                Spacer()
            }
            .padding(12)
        }
        .preferredColorScheme(preferredScheme)
        .onChange(of: systemColorScheme) { _, newValue in
            model.systemIsDark = (newValue == .dark)
        }
        .onAppear {
            model.systemIsDark = (systemColorScheme == .dark)
        }
        .animation(.easeInOut(duration: 0.25), value: model.phase)
        .animation(.easeInOut(duration: 0.25), value: model.isDark)
    }

    /// Resolved .preferredColorScheme — nil (follow system) when in System mode.
    private var preferredScheme: ColorScheme? {
        switch model.appearance {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

/// The persistent appearance button, pinned top-right and shown on every screen.
struct AppearanceToggleButton: View {
    @EnvironmentObject var model: SafeCheckViewModel

    private var labelText: String {
        switch model.appearance {
        case .dark:   return "Light"
        case .light:  return "System"
        case .system: return "Dark"
        }
    }

    private var iconName: String {
        switch model.appearance {
        case .dark:   return "sun.max.fill"
        case .light:  return "gearshape.fill"
        case .system: return "moon.stars.fill"
        }
    }

    private var accessibilityHint: String {
        switch model.appearance {
        case .dark:   return "Switch to Light mode"
        case .light:  return "Switch to System / Automatic mode"
        case .system: return "Switch to Dark mode"
        }
    }

    var body: some View {
        Button {
            model.cycleAppearance()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: iconName)
                Text(labelText)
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
        .accessibilityLabel("Appearance")
        .accessibilityHint(accessibilityHint)
        .transition(.opacity)
    }
}

#Preview {
    ContentView().environmentObject(SafeCheckViewModel())
}
