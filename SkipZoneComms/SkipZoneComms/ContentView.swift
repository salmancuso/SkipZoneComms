import SwiftUI
import Playgrounds

struct ContentView: View {
    var body: some View {
        DecodeTestView()   // CHANGED 2026-11-24: was Text("Hello, world!"); Phase 0 decode test screen
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
