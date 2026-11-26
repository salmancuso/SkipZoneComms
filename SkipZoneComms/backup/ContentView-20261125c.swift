import SwiftUI
import Playgrounds

struct ContentView: View {
    var body: some View {
        // CHANGED 2026-11-24 (Phase 1 step 3): two tabs. Was just DecodeTestView() (before that, "Hello, world!").
        TabView {
            LiveRxView()
                .tabItem { Label("Live RX", systemImage: "dot.radiowaves.left.and.right") }
            DecodeTestView()
                .tabItem { Label("Tests", systemImage: "checklist") }
            // ADDED 2026-11-25 (feature C1): station settings + FreeDV Reporter
            // ADDED 2026-11-25 (feature C3): FreeDV Reporter stations on a map
            MapView()
                .tabItem { Label("Map", systemImage: "map") }
            StationView()
                .tabItem { Label("Station", systemImage: "antenna.radiowaves.left.and.right") }
        }
        .onAppear { startReporterIfEnabled() }   // ADDED 2026-11-25: resume reporting if it was on
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
