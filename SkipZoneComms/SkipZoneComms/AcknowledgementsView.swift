//
//  AcknowledgementsView.swift
//  SkipZoneComms
//
//  ADDED 2026-12-03 (Sal): thanks to the FreeDV team, plus the open-source notices the
//  BSD licenses require us to ship with the app ("Redistributions in binary form must
//  reproduce the above copyright notice..."). License text below is copied exactly from
//  vendor/rade_c, vendor/freedv-backend and the Opus COPYING file.
//
//  Per Peter Marks VK3TPM (FreeDV PLT, 2026-11-14): third-party apps must be clearly
//  distinguished from the reference FreeDV app. The first section says so.
//

import SwiftUI

/// One open-source component and its full license text.
struct OpenSourceNotice: Identifiable {
    var id: String { name }
    let name: String
    let summary: String      // one line shown in the list
    let license: String      // full text shown on tap
}

struct AcknowledgementsView: View {
    var body: some View {
        List {
            Section {
                Text("SkipZone Comms is an independent app, compatible with FreeDV RADE. It is not the official FreeDV app; for that, visit freedv.org.")
                Text("Built with the blessing of the FreeDV Project Leadership Team.")
                    .foregroundStyle(.secondary)
                Link(destination: URL(string: "https://freedv.org")!) {
                    Label("freedv.org", systemImage: "safari")
                }
            }

            Section {
                person("David Rowe VK5DGR", "Creator of FreeDV and RADE, the radio autoencoder that makes this app possible.")
                person("Peter Marks VK3TPM", "Wrote the C port of RADE V1 that this app runs on, and welcomed this project on behalf of the team.")
                person("Mooneer Salem K6AQ", "His freedv-backend code sends and decodes the callsign at the end of each over.")
                person("Walter Holmes K5WH", "And the rest of the FreeDV Project Leadership Team.")
            } header: {
                Text("Thank you, FreeDV team")
            } footer: {
                Text("RADE is the work of many volunteers. If you enjoy this app, let them know at freedv.org.")
            }

            Section {
                ForEach(openSourceNotices) { n in
                    NavigationLink {
                        LicenseTextView(title: n.name, text: n.license)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(n.name)
                            Text(n.summary).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Open source")
            } footer: {
                Text("Tap any item for its full license.")
            }

            Section("Data and services") {
                // CHANGED 2026-12-03 (Sal): dropped "used with permission" for consistency with the other credits
                person("cty.dat", "Amateur Radio Country Files by Jim Reisert AD1C (country-files.com).")
                person("FreeDV Reporter", "qso.freedv.org, run by the FreeDV project.")
                person("callook.info", "US callsign lookups from FCC data.")
                person("HamQTH.com", "Callsign lookups outside the US. Data provided by HamQTH.com.")
            }
        }
        .navigationTitle("Acknowledgements")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func person(_ name: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).bold()
            Text(detail).font(.callout).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

/// Full license text, selectable so people can copy it.
struct LicenseTextView: View {
    let title: String
    let text: String

    var body: some View {
        ScrollView {
            Text(text)
                .font(.footnote.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - License texts (copied exactly from the source files)

private let bsd2Body = """
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
"""

/// rade_api.c / rade_enc.c style header body (David Rowe; Amazon / Jan Buethe).
private let radeHeaderBody = """
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

- Redistributions of source code must retain the above copyright
notice, this list of conditions and the following disclaimer.

- Redistributions in binary form must reproduce the above copyright
notice, this list of conditions and the following disclaimer in the
documentation and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
``AS IS'' AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER
OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
"""

/// David Rowe's rade_api.c header says "SHALL THE FOUNDATION OR CONTRIBUTORS"; kept exactly.
private let radeApiHeaderBody = radeHeaderBody.replacingOccurrences(
    of: "IN NO EVENT SHALL THE COPYRIGHT OWNER\nOR CONTRIBUTORS",
    with: "IN NO EVENT SHALL THE FOUNDATION OR\nCONTRIBUTORS")

private let kissFftLicense = """
Copyright (c) 2003-2010, Mark Borgerding

All rights reserved.

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:

    * Redistributions of source code must retain the above copyright notice,
this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above copyright notice,
this list of conditions and the following disclaimer in the documentation and/or
other materials provided with the distribution.
    * Neither the author nor the names of any contributors may be used to
endorse or promote products derived from this software without specific prior
written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
"""

private let opusLicense = """
Copyright 2001-2023 Xiph.Org, Skype Limited, Octasic,
                    Jean-Marc Valin, Timothy B. Terriberry,
                    CSIRO, Gregory Maxwell, Mark Borgerding,
                    Erik de Castro Lopo, Mozilla, Amazon

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

- Redistributions of source code must retain the above copyright
notice, this list of conditions and the following disclaimer.

- Redistributions in binary form must reproduce the above copyright
notice, this list of conditions and the following disclaimer in the
documentation and/or other materials provided with the distribution.

- Neither the name of Internet Society, IETF or IETF Trust, nor the
names of specific contributors, may be used to endorse or promote
products derived from this software without specific prior written
permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
``AS IS'' AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER
OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

Opus is subject to the royalty-free patent licenses which are
specified at:

Xiph.Org Foundation:
https://datatracker.ietf.org/ipr/1524/

Microsoft Corporation:
https://datatracker.ietf.org/ipr/1914/

Broadcom Corporation:
https://datatracker.ietf.org/ipr/1526/
"""

let openSourceNotices: [OpenSourceNotice] = [
    OpenSourceNotice(
        name: "rade_c (RADE library)",
        summary: "BSD 2-Clause · Peter B Marks",
        license: "BSD 2-Clause License\n\nCopyright (c) 2026, Peter B Marks\n\n" + bsd2Body),
    OpenSourceNotice(
        name: "RADE modem and API",
        summary: "BSD-style · David Rowe",
        license: "Copyright (C) 2024 David Rowe\n\n" + radeApiHeaderBody),
    OpenSourceNotice(
        name: "RADE neural encoder/decoder",
        summary: "BSD-style · Amazon, written by Jan Buethe",
        license: "Copyright (c) 2022 Amazon\nWritten by Jan Buethe\n\n" + radeHeaderBody),
    OpenSourceNotice(
        name: "freedv-backend (callsign text, LDPC)",
        summary: "BSD 2-Clause · Mooneer Salem",
        license: "BSD 2-Clause License\n\nCopyright (c) 2026, Mooneer Salem\n\n" + bsd2Body),
    OpenSourceNotice(
        name: "Opus, LPCNet and FARGAN",
        summary: "BSD 3-Clause + royalty-free patent licenses · Xiph.Org and contributors",
        license: opusLicense),
    OpenSourceNotice(
        name: "KISS FFT",
        summary: "BSD 3-Clause · Mark Borgerding",
        license: kissFftLicense),
]

#Preview {
    NavigationStack { AcknowledgementsView() }
}
