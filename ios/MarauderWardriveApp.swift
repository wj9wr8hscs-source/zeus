import SwiftUI

@main
struct MarauderWardriveApp: App {
    @StateObject private var store = CaptureStore()
    @StateObject private var transport = TransportDiscovery()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(transport)
                .preferredColorScheme(.dark)
        }
    }
}
