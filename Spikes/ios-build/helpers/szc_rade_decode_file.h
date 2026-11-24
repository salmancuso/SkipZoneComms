/*
  szc_rade_decode_file.h
  SkipZone Comms: decode a RADE WAV file to a speech WAV file.
  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).

  Only plain C types here, so the Swift bridging header needs nothing else.
  Python analogy: this is the "def" line plus a small dataclass for the result.
*/

#ifndef SZC_RADE_DECODE_FILE_H
#define SZC_RADE_DECODE_FILE_H

#ifdef __cplusplus
extern "C" {
#endif

/* Error codes returned by szc_rade_decode_wav (0 = success). */
#define SZC_OK                 0
#define SZC_ERR_OPEN_INPUT    -1
#define SZC_ERR_NOT_WAV       -2
#define SZC_ERR_BAD_FORMAT    -3   /* must be 8000 Hz, 16-bit PCM, mono */
#define SZC_ERR_NO_MEMORY     -4
#define SZC_ERR_RADE_OPEN     -5
#define SZC_ERR_OPEN_OUTPUT   -6

/* What happened during the decode (filled in even on most errors). */
typedef struct {
    double input_seconds;    /* length of the RADE modem audio read */
    double output_seconds;   /* length of the decoded speech written */
    int    symbols;          /* OFDM symbols fed to the receiver */
    int    valid_frames;     /* receiver calls that produced speech features */
    int    sync_symbols;     /* symbols where the receiver reported sync */
    int    eoo_count;        /* End of Over frames seen */
    float  snr_db_mean;      /* mean SNR (dB, 3 kHz) while producing features */
    int    input_rate;       /* sample rate found in the input file */
    int    input_channels;   /* channels found in the input file */
    int    input_bits;       /* bits per sample found in the input file */
} szc_decode_result;

/*
  Decode in_path (8 kHz, 16-bit PCM, mono RADE WAV) to out_path
  (16 kHz, 16-bit PCM, mono speech WAV).
  use_v2: 0 = RADE V1 (on-air today), 1 = RADE V2.
  Returns SZC_OK or one of the SZC_ERR_* codes. Blocking: call it off the main thread.
*/
int szc_rade_decode_wav(const char *in_path, const char *out_path,
                        int use_v2, szc_decode_result *result);

#ifdef __cplusplus
}
#endif

#endif /* SZC_RADE_DECODE_FILE_H */
