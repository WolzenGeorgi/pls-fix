import SwiftUI

@main
struct PlsFixApp: App {
    @State private var projectConnection = ProjectConnection()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(projectConnection)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 900, height: 700)
    }
}
