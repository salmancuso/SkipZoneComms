//
//  LogView.swift
//  SkipZone Comms: LOG tab.
//  D3 (2026-11-25): placeholder. D6a (2026-11-25): real contact list + add/edit form.
//  ADIF/CSV export arrives in D6b.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI

/// What the edit sheet is showing: an existing contact or a new one.
struct ContactEditTarget: Identifiable {
    let id = UUID()
    let contact: LogContact
    let isNew: Bool
}

/// One day's worth of contacts for the list.
struct ContactDayGroup: Identifiable {
    let id: String          // "2026-11-25"
    let title: String       // "Wednesday, Nov 25"
    let items: [LogContact]
}

struct LogView: View {
    @State private var contacts: [LogContact] = []
    @State private var target: ContactEditTarget? = nil
    @State private var showExport = false   // ADDED 2026-11-25 (D6b)
    @AppStorage(kTimeShowUTC) private var timeShowUTC = false

    var body: some View {
        NavigationStack {
            Group {
                if contacts.isEmpty {
                    // D3 placeholder text, kept as the empty state
                    ContentUnavailableView(
                        "No contacts yet",
                        systemImage: "list.bullet.rectangle",
                        description: Text("Tap LOG on the Last heard card in COMMS, or + here, to add a contact.")
                    )
                } else {
                    List {
                        Text("\(contacts.count) contact\(contacts.count == 1 ? "" : "s") · times in \(timeShowUTC ? "UTC" : "local time")")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        ForEach(dayGroups) { group in
                            Section(group.title) {
                                ForEach(group.items) { c in
                                    Button {
                                        target = ContactEditTarget(contact: c, isNew: false)
                                    } label: {
                                        row(c)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .onDelete { offsets in
                                    for i in offsets { deleteContact(id: group.items[i].id) }
                                    reload()
                                }
                            }
                        }
                    }
                }
            }
            // ADDED 2026-11-25 (D6b): ADIF/CSV export
            .sheet(isPresented: $showExport) {
                LogExportView()
            }
            .navigationTitle("Log")
            .toolbar {
                // ADDED 2026-11-25 (D6b)
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showExport = true
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                    .disabled(contacts.isEmpty)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        target = ContactEditTarget(contact: makeContactDraft(callsign: "", snrDb: nil, time: nil),
                                                   isNew: true)
                    } label: {
                        Label("New contact", systemImage: "plus")
                    }
                }
            }
            .sheet(item: $target) { t in
                ContactEditView(contact: t.contact, isNew: t.isNew, onSaved: reload)
            }
            .onAppear { reload() }
        }
    }

    private func reload() {
        contacts = loadContacts()
    }

    private var dayGroups: [ContactDayGroup] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeShowUTC ? TimeZone(identifier: "UTC")! : .current
        let keyFormat = DateFormatter()
        keyFormat.calendar = cal
        keyFormat.timeZone = cal.timeZone
        keyFormat.dateFormat = "yyyy-MM-dd"
        let titleFormat = DateFormatter()
        titleFormat.timeZone = cal.timeZone
        titleFormat.setLocalizedDateFormatFromTemplate("EEEE MMM d")

        var groups: [ContactDayGroup] = []
        for c in contacts {                       // already newest first
            let key = keyFormat.string(from: c.timeUTC)
            if let last = groups.last, last.id == key {
                groups[groups.count - 1] = ContactDayGroup(id: key, title: last.title, items: last.items + [c])
            } else {
                let title = cal.isDateInToday(c.timeUTC) ? "Today · " + titleFormat.string(from: c.timeUTC)
                                                         : titleFormat.string(from: c.timeUTC)
                groups.append(ContactDayGroup(id: key, title: title, items: [c]))
            }
        }
        return groups
    }

    private func row(_ c: LogContact) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(c.callsign.isEmpty ? "(no callsign)" : flagPrefix(c.callsign) + c.callsign)   // CHANGED 2026-11-25 (D7a): flag
                    .font(.system(.title3, design: .monospaced).weight(.bold))
                    .foregroundStyle(.orange)
                Spacer()
                // Text(formatClock(c.timeUTC, utc: timeShowUTC))
                Text(formatTimeOnly(c.timeUTC, utc: timeShowUTC))   // CHANGED 2026-12-03 (Sal, polish #5): the day header already shows the date
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(detailLine(c))
                .font(.footnote.monospacedDigit())
            if !c.name.isEmpty || !c.notes.isEmpty {
                Text([c.name, c.notes].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .contentShape(Rectangle())
    }

    /// "14.2360 USB · 20 m · +12 dB · S 59 / R 57 · QF22"
    private func detailLine(_ c: LogContact) -> String {
        var parts: [String] = []
        if c.frequencyHz > 0 { parts.append(hzToMHzText(c.frequencyHz) + " " + c.sideband) }
        if !c.band.isEmpty { parts.append(c.band) }
        if let s = c.snrDb { parts.append("\(s >= 0 ? "+" : "")\(s) dB") }
        if !c.rstSent.isEmpty || !c.rstRcvd.isEmpty {
            parts.append("S \(c.rstSent.isEmpty ? "-" : c.rstSent) / R \(c.rstRcvd.isEmpty ? "-" : c.rstRcvd)")
        }
        if !c.theirGrid.isEmpty { parts.append(c.theirGrid) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Add / edit form

struct ContactEditView: View {
    let isNew: Bool
    let onSaved: () -> Void
    @State private var c: LogContact
    @State private var freqText: String
    @State private var snrText: String
    @AppStorage(kTimeShowUTC) private var timeShowUTC = false
    @Environment(\.dismiss) private var dismiss
    @FocusState private var typing: Bool

    init(contact: LogContact, isNew: Bool, onSaved: @escaping () -> Void) {
        self.isNew = isNew
        self.onSaved = onSaved
        _c = State(initialValue: contact)
        _freqText = State(initialValue: hzToMHzText(contact.frequencyHz))
        _snrText = State(initialValue: contact.snrDb.map { String($0) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Contact") {
                    TextField("Callsign", text: $c.callsign)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.title3.monospaced())
                        .focused($typing)
                    DatePicker("Time", selection: $c.timeUTC)
                        .environment(\.timeZone, timeShowUTC ? TimeZone(identifier: "UTC")! : .current)
                    TextField("Name (optional)", text: $c.name)
                        .focused($typing)
                    TextField("Their grid (optional)", text: $c.theirGrid)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($typing)
                }

                Section {
                    HStack {
                        TextField("Frequency", text: $freqText)
                            .keyboardType(.decimalPad)
                            .font(.body.monospaced())
                            .focused($typing)
                        Text("MHz").foregroundStyle(.secondary)
                    }
                    Text(freqHint).font(.footnote).foregroundStyle(.secondary)
                } header: {
                    Text("Frequency")
                }

                Section("Signal") {
                    HStack {
                        Text("SNR heard")
                        Spacer()
                        TextField("dB", text: $snrText)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                            .focused($typing)
                    }
                    TextField("Report sent (e.g. 59)", text: $c.rstSent)
                        .keyboardType(.numbersAndPunctuation)
                        .focused($typing)
                    TextField("Report received (e.g. 57)", text: $c.rstRcvd)
                        .keyboardType(.numbersAndPunctuation)
                        .focused($typing)
                }

                Section("Notes") {
                    TextField("Notes (optional)", text: $c.notes, axis: .vertical)
                        .lineLimit(2...5)
                        .focused($typing)
                }

                Section {
                    LabeledContent("Mode", value: "FreeDV RADE V1")
                    LabeledContent("My station", value: [c.myCallsign, c.myGrid].filter { !$0.isEmpty }.joined(separator: " · "))
                } footer: {
                    Text("Times are saved as UTC for logging and exports; shown here in \(timeShowUTC ? "UTC" : "local time").")
                }
            }
            .navigationTitle(isNew ? "Log contact" : "Edit contact")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .bold()
                        .disabled(c.callsign.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { typing = false }.bold()
                }
            }
        }
    }

    private var freqHz: UInt64? {
        mhzTextToHz(freqText.replacingOccurrences(of: ",", with: "."))
    }

    private var freqHint: String {
        guard let hz = freqHz else { return "Band and sideband fill in from the frequency." }
        guard let band = quickBandName(hz: hz) else { return "Not inside a ham band this app knows." }
        return "\(band) · \(sidebandFor(hz: hz))"
    }

    private func save() {
        c.callsign = c.callsign.uppercased().trimmingCharacters(in: .whitespaces)
        c.theirGrid = c.theirGrid.trimmingCharacters(in: .whitespaces)
        if let hz = freqHz {
            c.frequencyHz = hz
            c.band = quickBandName(hz: hz) ?? ""
            c.sideband = sidebandFor(hz: hz)
        }
        c.snrDb = Int(snrText.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "+", with: ""))
        if isNew { addContact(c) } else { updateContact(c) }
        onSaved()
        dismiss()
    }
}

#Preview {
    LogView()
}
