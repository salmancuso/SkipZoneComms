/*
  szc_rade_tx_stream.h
  SkipZone Comms: streaming RADE V1 transmitter for live mic audio (Phase 2, step TX-2a).
  Created 2026-11-27 by Claude for Sal Mancuso (W6SAL).

  Feed it small chunks of 16 kHz speech as the user talks; it keeps its state between calls
  and hands back 8 kHz RADE modem audio whenever a modem frame (120 ms) is ready.
  At PTT release, szc_tx_end() flushes the last partial frame and sends the End of Over
  (with the callsign given at open). The caller then sends ~1 s of silence before unkeying.
  Python analogy: the transmit twin of szc_rx: a C-backed generator you .send(speech) to.

  Only plain C types here, so the Swift bridging header needs nothing else.
  Threading: use one szc_tx handle from ONE thread/queue at a time.
  rade_c supports a single RADE context: close the receiver (szc_rx) before opening this.
  Output scale matches the TX-0 file encoder and AVAudioEngine floats:
  float = Re{rade_tx()} * RADE_INT16_SCALE / 32768  (= 0.5 × nominal, peaks about -6 dBFS).
*/

#ifndef SZC_RADE_TX_STREAM_H
#define SZC_RADE_TX_STREAM_H

#ifdef __cplusplus
extern "C" {
#endif

typedef struct szc_tx szc_tx;

/* Open a RADE V1 transmitter. callsign goes in the End of Over (NULL or "" = none).
   Returns NULL on failure. */
szc_tx *szc_tx_open(const char *callsign);

/* Close and free. Safe to call with NULL. */
void szc_tx_close(szc_tx *tx);

/* Smallest modem buffer (samples) always big enough for one szc_tx_push of n_in speech samples. */
int szc_tx_modem_cap(const szc_tx *tx, int n_in);

/* Smallest modem buffer (samples) always big enough for szc_tx_end. */
int szc_tx_end_cap(const szc_tx *tx);

/*
  Push n_in samples of 16 kHz mono speech (floats, -1.0..+1.0). Any chunk size works.
  Writes up to modem_cap samples of 8 kHz RADE audio into modem_8k.
  Returns samples written (0 is normal until 120 ms of speech has built up), or -1 on bad args.
*/
int szc_tx_push(szc_tx *tx, const float *speech_16k, int n_in, float *modem_8k, int modem_cap);

/*
  End of over: zero-pads and sends any partial modem frame, then the End of Over frame.
  Returns samples written, or -1 on bad args. After this the handle can be closed.
*/
int szc_tx_end(szc_tx *tx, float *modem_8k, int modem_cap);

/* Totals since open (for tests). */
int szc_tx_modem_frames(const szc_tx *tx);
int szc_tx_callsign_set(const szc_tx *tx);

#ifdef __cplusplus
}
#endif

#endif /* SZC_RADE_TX_STREAM_H */
