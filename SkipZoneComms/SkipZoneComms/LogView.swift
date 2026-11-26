//
//  LogView.swift
//  SkipZone Comms: LOG tab (feature D3 placeholder; contacts, Heard list and
//  ADIF/CSV export arrive in D6).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI

struct LogView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "No contacts yet",
                systemImage: "list.bullet.rectangle",
                description: Text("Contacts you log from COMMS will show here, with ADIF or CSV export by email.")
            )
            .navigationTitle("Log")
        }
    }
}

#Preview {
    LogView()
}
