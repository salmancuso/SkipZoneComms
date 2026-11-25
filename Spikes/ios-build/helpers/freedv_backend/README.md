# freedv_backend (copied files)

Unmodified copies of the RADE End-of-Over callsign ("reliable text") decoder from
**freedv/freedv-backend**, BSD 2-Clause, Copyright (c) 2026 Mooneer Salem
(see `LICENSE-freedv-backend`; each file keeps its BSD header).

- Source: https://github.com/freedv/freedv-backend, `src/pipeline/`
- Commit: 49006b029853061ca4e992f9632a51875aa3ecf1 (2026-11-12)
- Copied: 2026-11-25 by Claude for Sal Mancuso (W6SAL)

Files: `rade_text.cpp/.h`, `ldpc_encode.cpp/.h`, `ldpc_decode.cpp/.h`, `HRA_56_56.h`.

Logging: `rade_text.cpp` includes `../util/logging/ulog.h`; SkipZone Comms provides a
no-op stand-in at `helpers/util/logging/ulog.h` instead of shipping microlog.

Built into `librade.a` by `Spikes/ios-build/build-ios.sh` (C++20). Called only through
our C wrapper `helpers/szc_callsign.c` (`szc_decode_callsign`).

Credit in the app's Acknowledgements: Mooneer Salem / FreeDV project (BSD).
