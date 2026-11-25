/*
  szc_rade_rx_stream.h
  SkipZone Comms: streaming RADE receiver for live radio audio.
  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).

  Feed it small chunks of 8 kHz radio audio as they arrive; it keeps its state
  between calls and hands back 16 kHz speech whenever some is ready.
  Python analogy: a C-backed generator you keep calling .send(chunk) on.

  Only plain C types here, so the Swift bridging header needs nothing else.
  Threading: use one szc_rx handle from ONE thread/queue at a time.
  rade_c supports a single RADE context, so open one receiver at a time.
*/

#ifndef SZC_RADE_RX_STREAM_H
#define SZC_RADE_RX_STREAM_H

#ifdef __cplusplus
extern "C" {
#endif

/* Opaque receiver handle (like a Python object you only touch through functions). */
typedef struct szc_rx szc_rx;

/* Snapshot after each push: "now" values plus running totals since open. */
typedef struct {
    /* now */
    int   sync;              /* 1 = receiver is in sync right now */
    float snr_db;            /* SNR estimate (dB, 3 kHz); valid when sync = 1 */
    float freq_offset_hz;    /* frequency offset (Hz); valid when sync = 1 */
    int   eoo;               /* 1 = an End of Over frame arrived during this push */
    int   speech_samples;    /* 16 kHz speech samples written by this push */
    int   dropped_samples;   /* speech samples lost because speech_cap was too small */
    /* totals since szc_rx_open */
    long  total_in_samples;      /* 8 kHz samples pushed */
    long  total_speech_samples;  /* 16 kHz speech samples produced */
    int   total_symbols;         /* receiver calls (one per modem symbol block) */
    int   total_sync_symbols;    /* of those, how many were in sync */
    int   total_valid_frames;    /* receiver calls that produced speech features */
    int   total_eoo;             /* End of Over frames seen */
    float mean_snr_db;           /* mean SNR over valid frames */
} szc_rx_status;

/* Open a receiver. use_v2: 0 = RADE V1 (on air today), 1 = RADE V2.
   Returns NULL on failure. */
szc_rx *szc_rx_open(int use_v2);

/* Close and free. Safe to call with NULL. */
void szc_rx_close(szc_rx *rx);

/* Smallest speech buffer (in samples) that is always big enough for one
   szc_rx_push of n_in input samples. Allocate speech_16k with this size. */
int szc_rx_speech_cap(const szc_rx *rx, int n_in);

/*
  Push n_in samples of 8 kHz mono radio audio (floats, nominal -1.0..+1.0,
  exactly what AVAudioEngine delivers). Any chunk size works (20 ms = 160 is typical).
  Writes up to speech_cap samples of 16 kHz speech (floats, -1.0..+1.0) into speech_16k.
  Fills *status if non-NULL.
  Returns the number of speech samples written (0 is normal while waiting/unsynced),
  or -1 on bad arguments.
*/
int szc_rx_push(szc_rx *rx, const float *in_8k, int n_in,
                float *speech_16k, int speech_cap, szc_rx_status *status);

/* Copy the soft bits from the most recent End of Over frame (V1 only; +1.0/-1.0 style).
   These carry the sender's callsign; decoding them to text is a later step.
   Returns how many bits the frame has (0 if no EOO seen yet). Copies at most cap. */
int szc_rx_last_eoo_bits(const szc_rx *rx, float *out, int cap);

/* Utility: write float speech (-1.0..+1.0) to a 16-bit mono PCM WAV.
   Returns 0 on success, -1 on failure. */
int szc_write_speech_wav(const char *path, const float *speech, int n, int sample_rate);

#ifdef __cplusplus
}
#endif

#endif /* SZC_RADE_RX_STREAM_H */
