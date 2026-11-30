import SwiftUI
import Playgrounds

struct ContentView: View {
    @AppStorage(kSetupComplete) private var setupComplete = false   // ADDED 2026-11-25 (setup)

    var body: some View {
        // CHANGED 2026-11-24 (Phase 1 step 3): two tabs. Was just DecodeTestView() (before that, "Hello, world!").
        // CHANGED 2026-11-25 (D3): tabs are now COMMS, MAP, LOG, STATION (Direction A v2).
        // Tests moved to Station > Diagnostics. Old tab list kept below as a comment.
        //   LiveRxView()     .tabItem { Label("Live RX", systemImage: "dot.radiowaves.left.and.right") }
        //   DecodeTestView() .tabItem { Label("Tests", systemImage: "checklist") }
        //   MapView()        .tabItem { Label("Map", systemImage: "map") }
        //   StationView()    .tabItem { Label("Station", systemImage: "antenna.radiowaves.left.and.right") }
        TabView {
            LiveRxView()
                .tabItem { Label("COMMS", systemImage: "dot.radiowaves.left.and.right") }
            // ADDED 2026-11-25 (feature C3): FreeDV Reporter stations on a map
            MapView()
                .tabItem { Label("MAP", systemImage: "map") }
            // ADDED 2026-11-25 (D3): contact log placeholder (filled in by D6)
            LogView()
                .tabItem { Label("LOG", systemImage: "list.bullet.rectangle") }
            // ADDED 2026-11-25 (feature C1): station settings + FreeDV Reporter
            StationView()
                // CHANGED 2026-11-29 (Sal): tab renamed STATION → SETTINGS
                .tabItem { Label("SETTINGS", systemImage: "gearshape") }
        }
        .onAppear { startReporterIfEnabled() }   // ADDED 2026-11-25: resume reporting if it was on
        .task { await runLiveRxBackgroundLoop() }   // ADDED 2026-11-25 (D4a): receive keeps running on every tab
        // ADDED 2026-11-25: first-run setup, full screen until finished (SetupView.swift)
        .fullScreenCover(isPresented: Binding(get: { !setupComplete }, set: { _ in })) {
            SetupView()
        }
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
