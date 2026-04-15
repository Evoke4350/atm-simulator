import SwiftUI

@main
struct ATMSimulatorApp: App {
    @StateObject private var engine = ATMEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(engine)
        }
    }
}
