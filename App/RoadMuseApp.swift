import SwiftUI

@main
struct RoadMuseApp: App {
    @StateObject private var studio = Studio()

    var body: some Scene {
        #if os(macOS)
        Window("路映 · iPhone 界面预览", id: "roadmuse") {
            RootView().environmentObject(studio)
                .frame(minWidth: 390, idealWidth: 400, maxWidth: 540, minHeight: 650, idealHeight: 820)
        }
        .defaultSize(width: 400, height: 820)
        .windowResizability(.contentSize)
        #else
        WindowGroup { RootView().environmentObject(studio) }
        #endif
    }
}
