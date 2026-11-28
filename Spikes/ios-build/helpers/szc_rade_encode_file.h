/*
  szc_rade_encode_file.h
  SkipZone Comms: encode a speech WAV file to a RADE V1 modem WAV file (Phase 2, step TX-0).
  Created 2026-11-27 by Claude for Sal Mancuso (W6SAL).

  The transmit counterpart of szc_rade_decode_file. Only plain C types here, so the Swift
  bridging header needs nothing else. Uses the same SZC_* error codes as the decoder.
*/

#ifndef SZC_RADE_ENCODE_FILE_H
#define SZC_RADE_ENCODE_FILE_H

#include "szc_rade_decode_file.h"   /* SZC_OK, SZC_ERR_* */

#ifdef __cplusplus
extern "C" {
#endif

#define SZC_ERR_FEATURES      -7   /* LPCNet feature extractor didn't start */

typedef struct {
    double input_seconds;    /* speech read (16 kHz) */
    double output_seconds;   /* RADE modem audio written (8 kHz), incl. End of Over */
    int    modem_frames;     /* rade_tx() calls (each = 12 feature frames = 120 ms) */
    int    eoo_samples;      /* samples in the End of Over frame */
    int    callsign_sent;    /* 1 if callsign bits were put in the End of Over */
    int    input_rate;
    int    input_channels;
    int    input_bits;
} szc_encode_result;

/*
  Encode in_path (16 kHz, 16-bit PCM, mono speech WAV) to out_path
  (8 kHz, 16-bit PCM, mono RADE V1 modem WAV, real part scaled by RADE_INT16_SCALE).
  callsign: sent in the End of Over frame (like FreeDV); NULL or "" sends no callsign.
  Returns SZC_OK or an SZC_ERR_* code. Blocking: call it off the main thread.
  RADE is single-context: don't run this while the live receiver is open.
*/
int szc_rade_encode_wav(const char *in_path, const char *out_path,
                        const char *callsign, szc_encode_result *result);

#ifdef __cplusplus
}
#endif

#endif /* SZC_RADE_ENCODE_FILE_H */
