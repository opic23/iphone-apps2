import SwiftUI

@main
struct ChoresApp: App {
    @StateObject private var store = Store()
    @StateObject private var confetti = Confetti()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(confetti)
                .overlay {
                    ConfettiLayer(confetti: confetti)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }
                .preferredColorScheme(.light)
        }
    }
}

func isPresent<T>(_ binding: Binding<T?>) -> Binding<Bool> {
    Binding(
        get: { binding.wrappedValue != nil },
        set: { if !$0 { binding.wrappedValue = nil } }
    )
}
