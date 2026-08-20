import SwiftUI

@main
struct ProfileDeckApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("ProfileDeck") {
            MainView(model: model)
                .frame(minWidth: 960, minHeight: 640)
        }
        .windowResizability(.contentSize)
    }
}
