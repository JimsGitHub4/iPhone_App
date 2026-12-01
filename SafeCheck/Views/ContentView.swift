import SwiftUI

/// Root view — routes to the correct screen based on the app phase.
struct ContentView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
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
        }
        .animation(.easeInOut(duration: 0.25), value: model.phase)
    }
}

#Preview {
    ContentView().environmentObject(SafeCheckViewModel())
}
