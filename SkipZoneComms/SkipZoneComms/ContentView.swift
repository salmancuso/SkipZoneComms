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
        }
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
