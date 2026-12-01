import SwiftUI

@main
struct SafeCheckApp: App {
    @StateObject private var model = SafeCheckViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
        }
    }
}
