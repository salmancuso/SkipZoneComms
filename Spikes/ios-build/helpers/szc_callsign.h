/*
  szc_callsign.h
  SkipZone Comms: decode the sender's callsign from a RADE V1 End of Over frame.
  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).

  Wraps freedv-backend's BSD rade_text decoder (helpers/freedv_backend/).
  Only plain C types here, so the Swift bridging header needs nothing else.
  Not thread-safe (rade_text keeps some static state): call from one queue at a time.
*/

#ifndef SZC_CALLSIGN_H
#define SZC_CALLSIGN_H

#ifdef __cplusplus
extern "C" {
#endif

/*
  eoo_bits: the End of Over soft bits (szc_rx_last_eoo_bits gives them; 180 for RADE V1).
  out:      receives the callsign as a C string (e.g. "W6SAL"); 16 bytes is plenty.
  Returns the callsign length, or 0 if it didn't decode (CRC check failed / too noisy).
*/
int szc_decode_callsign(const float *eoo_bits, int n_bits, char *out, int out_cap);

#ifdef __cplusplus
}
#endif

#endif /* SZC_CALLSIGN_H */
