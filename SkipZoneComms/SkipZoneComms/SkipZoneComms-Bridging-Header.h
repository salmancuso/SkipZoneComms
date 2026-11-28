//
//  SkipZoneComms-Bridging-Header.h
//  SkipZone Comms: the C functions Swift is allowed to see.
//  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).
//
//  Python analogy: like a ctypes declaration list. Every function in the
//  headers below becomes callable from Swift with no extra glue code.
//
//  Rule: only include our own szc_*.h headers here. Never rade_api.h
//  (it drags in Opus internals that Swift can't parse).
//

#include "szc_rade_decode_file.h"
#include "szc_rade_rx_stream.h"   // ADDED 2026-11-24: streaming receiver (Phase 1)
#include "szc_callsign.h"         // ADDED 2026-11-25: End of Over callsign decode (feature C2)
#include "szc_rade_encode_file.h" // ADDED 2026-11-27: speech WAV → RADE WAV encoder (Phase 2, TX-0)
#include "szc_rade_tx_stream.h"   // ADDED 2026-11-27: streaming RADE transmitter (Phase 2, TX-2a)
