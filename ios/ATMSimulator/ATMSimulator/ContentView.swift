import SwiftUI

struct ContentView: View {
    @EnvironmentObject var engine: ATMEngine

    var body: some View {
        if engine.isAuthenticated {
            MainMenuView()
        } else {
            LoginView()
        }
    }
}
