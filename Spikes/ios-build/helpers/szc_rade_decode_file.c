/*---------------------------------------------------------------------------*\

  szc_rade_decode_file.c

  SkipZone Comms: decode a RADE WAV file to a speech WAV file, as a library
  function the iPhone app can call (no main(), no getopt, no console needed).

  Adapted 2026-11-24 by Claude for Sal Mancuso (W6SAL) from rade_c's
  src/rade_rx_wav.c (Copyright (C) 2024 David Rowe, BSD license below).
  Changes from the original:
    - main() became szc_rade_decode_wav(); results go into szc_decode_result
      instead of being printed.
    - Command-line options and the V2 diagnostic file outputs were removed.
    - Added a sync-symbol and End of Over counter for the app's display.
  The receive loop and FARGAN warm-up are kept exactly as the original.

\*---------------------------------------------------------------------------*/

/*
  Copyright (C) 2024 David Rowe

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
  A PARTICULAR PURPOSE ARE DISCLAIMED.  IN NO EVENT SHALL THE FOUNDATION OR
  CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
  EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
  PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
  PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
  LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
  NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
  SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
*/

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>

#include "rade_api.h"
#include "rade_dsp.h"
#include "fargan.h"
#include "lpcnet.h"

#include "szc_rade_decode_file.h"

/* ---- WAV file I/O (same as rade_rx_wav.c) ---- */

#define WAV_FMT_PCM   1
#define WAV_FMT_FLOAT 3

typedef struct {
    int      sample_rate;
    int      num_channels;
    int      bits_per_sample;
    int      is_float;
    long     data_offset;
    uint32_t data_size;
} szc_wav_info;

static int szc_wav_read_header(FILE *f, szc_wav_info *info) {
    char     tag[4];
    uint32_t riff_size;

    if (fread(tag, 1, 4, f) != 4 || memcmp(tag, "RIFF", 4)) return -1;
    if (fread(&riff_size, 4, 1, f) != 1) return -1;
    if (fread(tag, 1, 4, f) != 4 || memcmp(tag, "WAVE", 4)) return -1;

    info->data_offset = -1;

    while (1) {
        char     chunk_id[4];
        uint32_t chunk_size;
        if (fread(chunk_id, 1, 4, f) != 4) break;
        if (fread(&chunk_size, 4, 1, f) != 1) break;

        if (memcmp(chunk_id, "fmt ", 4) == 0) {
            if (chunk_size < 16) return -1;
            uint8_t buf[16];
            if (fread(buf, 1, 16, f) != 16) return -1;

            uint16_t audio_fmt, nch, bps;
            uint32_t sr;
            memcpy(&audio_fmt, buf + 0,  2);
            memcpy(&nch,       buf + 2,  2);
            memcpy(&sr,        buf + 4,  4);
            memcpy(&bps,       buf + 14, 2);

            info->sample_rate     = (int)sr;
            info->num_channels    = (int)nch;
            info->bits_per_sample = (int)bps;
            info->is_float        = (audio_fmt == WAV_FMT_FLOAT);

            if (chunk_size > 16)
                fseek(f, (long)(chunk_size - 16), SEEK_CUR);

        } else if (memcmp(chunk_id, "data", 4) == 0) {
            info->data_offset = ftell(f);
            info->data_size   = chunk_size;
            break;
        } else {
            fseek(f, (long)((chunk_size + 1) & ~1u), SEEK_CUR);
        }
    }
    return (info->data_offset >= 0) ? 0 : -1;
}

/* Read the 16-bit mono payload as floats. Stops cleanly if the file is shorter
   than the header claims (small change from the original, which gave up). */
static float *szc_wav_read_mono_float(FILE *f, const szc_wav_info *info, long *n_out) {
    long n = (long)info->data_size / 2;

    float *buf = malloc((size_t)(n > 0 ? n : 1) * sizeof(float));
    if (!buf) return NULL;

    long i = 0;
    for (; i < n; i++) {
        int16_t tmp;
        if (fread(&tmp, 2, 1, f) != 1) break;
        buf[i] = tmp * (2.0f / RADE_INT16_SCALE);
    }
    *n_out = i;
    return buf;
}

static void szc_wav_write_header(FILE *f, int sample_rate, uint32_t data_bytes) {
    uint16_t nch         = 1;
    uint16_t bps         = 16;
    uint16_t fmt         = WAV_FMT_PCM;
    uint32_t fmt_size    = 16;
    uint16_t block_align = (uint16_t)(nch * bps / 8);
    uint32_t byte_rate   = (uint32_t)sample_rate * block_align;
    uint32_t riff_size   = 36 + data_bytes;
    uint32_t sr          = (uint32_t)sample_rate;

    fwrite("RIFF",       1, 4, f);  fwrite(&riff_size,   4, 1, f);
    fwrite("WAVE",       1, 4, f);
    fwrite("fmt ",       1, 4, f);  fwrite(&fmt_size,    4, 1, f);
    fwrite(&fmt,         2, 1, f);  fwrite(&nch,         2, 1, f);
    fwrite(&sr,          4, 1, f);  fwrite(&byte_rate,   4, 1, f);
    fwrite(&block_align, 2, 1, f);  fwrite(&bps,         2, 1, f);
    fwrite("data",       1, 4, f);  fwrite(&data_bytes,  4, 1, f);
}

/* ---- The one public function ---- */

int szc_rade_decode_wav(const char *in_path, const char *out_path,
                        int use_v2, szc_decode_result *result) {
    szc_decode_result res;
    memset(&res, 0, sizeof(res));

    /* ---------------------------------------------------- read input WAV */
    FILE *fin = fopen(in_path, "rb");
    if (!fin) { if (result) *result = res; return SZC_ERR_OPEN_INPUT; }

    szc_wav_info wav;
    memset(&wav, 0, sizeof(wav));
    if (szc_wav_read_header(fin, &wav) != 0) {
        fclose(fin);
        if (result) *result = res;
        return SZC_ERR_NOT_WAV;
    }
    res.input_rate     = wav.sample_rate;
    res.input_channels = wav.num_channels;
    res.input_bits     = wav.bits_per_sample;

    if (wav.bits_per_sample != 16 || wav.is_float ||
        wav.sample_rate != RADE_FS || wav.num_channels != 1) {
        fclose(fin);
        if (result) *result = res;
        return SZC_ERR_BAD_FORMAT;
    }

    long  n_8k  = 0;
    float *audio = szc_wav_read_mono_float(fin, &wav, &n_8k);
    fclose(fin);
    if (!audio) { if (result) *result = res; return SZC_ERR_NO_MEMORY; }
    res.input_seconds = (double)n_8k / RADE_FS;

    /* ------------------------------------------- real to IQ (imag = 0) */
    RADE_COMP *iq = malloc((size_t)(n_8k > 0 ? n_8k : 1) * sizeof(RADE_COMP));
    if (!iq) { free(audio); if (result) *result = res; return SZC_ERR_NO_MEMORY; }
    for (long i = 0; i < n_8k; i++) {
        iq[i].real = audio[i];
        iq[i].imag = 0.0f;
    }
    free(audio);

    /* ------------------------------------------------ open RADE receiver */
    rade_initialize();
    int flags = RADE_VERBOSE_0;              /* quiet: no per-frame console output */
    if (use_v2) flags |= RADE_MODE_V2;
    char model_name[] = "(unused, built-in weights)";
    struct rade *r = rade_open(model_name, flags);
    if (!r) {
        free(iq);
        rade_finalize();
        if (result) *result = res;
        return SZC_ERR_RADE_OPEN;
    }

    int nin_max        = rade_nin_max(r);
    int n_features_out = rade_n_features_in_out(r);
    int n_eoo_bits     = rade_n_eoo_bits(r);

    RADE_COMP *rx_buf   = malloc((size_t)nin_max        * sizeof(RADE_COMP));
    float     *feat_buf = malloc((size_t)n_features_out * sizeof(float));
    float     *eoo_buf  = n_eoo_bits ? malloc((size_t)n_eoo_bits * sizeof(float)) : NULL;
    if (!rx_buf || !feat_buf || (n_eoo_bits && !eoo_buf)) {
        free(iq); free(rx_buf); free(feat_buf); free(eoo_buf);
        rade_close(r); rade_finalize();
        if (result) *result = res;
        return SZC_ERR_NO_MEMORY;
    }

    /* ------------------------------------------------ open FARGAN vocoder */
    FARGANState fargan;
    fargan_init(&fargan);
    int   fargan_ready = 0;
    float cont_buf[5 * NB_TOTAL_FEATURES];
    int   cont_frames  = 0;

    /* ------------------------------------------------- open output WAV */
    FILE *fout = fopen(out_path, "wb");
    if (!fout) {
        free(iq); free(rx_buf); free(feat_buf); free(eoo_buf);
        rade_close(r); rade_finalize();
        if (result) *result = res;
        return SZC_ERR_OPEN_OUTPUT;
    }
    szc_wav_write_header(fout, RADE_FS_SPEECH, 0);
    uint32_t total_bytes = 0;

    /* ------------------------------------------------- demodulation loop */
    long  iq_pos  = 0;
    float snr_sum = 0.0f;

    while (iq_pos < n_8k) {
        int  nin       = rade_nin(r);
        long remaining = n_8k - iq_pos;

        if (remaining < nin) {
            memset(rx_buf, 0, (size_t)nin * sizeof(RADE_COMP));
            memcpy(rx_buf, &iq[iq_pos], (size_t)remaining * sizeof(RADE_COMP));
            iq_pos = n_8k;
        } else {
            memcpy(rx_buf, &iq[iq_pos], (size_t)nin * sizeof(RADE_COMP));
            iq_pos += nin;
        }

        int has_eoo = 0;
        int n_out   = rade_rx(r, feat_buf, &has_eoo, eoo_buf, rx_buf);

        if (has_eoo) res.eoo_count++;              /* ADDED: for the app display */
        if (rade_sync(r)) res.sync_symbols++;      /* ADDED: for the app display */

        if (n_out > 0) {
            res.valid_frames++;
            snr_sum += rade_snrdB_3k_est(r);
            int n_frames = n_out / RADE_NB_TOTAL_FEATURES;

            for (int fi = 0; fi < n_frames; fi++) {
                float *feat = &feat_buf[fi * RADE_NB_TOTAL_FEATURES];

                /* fargan_cont warm-up: buffer the first 5 frames */
                if (!fargan_ready) {
                    memcpy(&cont_buf[cont_frames * RADE_NB_TOTAL_FEATURES],
                           feat, (size_t)RADE_NB_TOTAL_FEATURES * sizeof(float));
                    if (++cont_frames >= 5) {
                        float packed[5 * NB_FEATURES];
                        for (int i = 0; i < 5; i++)
                            memcpy(&packed[i * NB_FEATURES],
                                   &cont_buf[i * NB_TOTAL_FEATURES],
                                   (size_t)NB_FEATURES * sizeof(float));
                        float zeros[FARGAN_CONT_SAMPLES];
                        memset(zeros, 0, sizeof(zeros));
                        fargan_cont(&fargan, zeros, packed);
                        fargan_ready = 1;
                    }
                    continue;
                }

                /* synthesize one 10 ms speech frame */
                float   fpcm[LPCNET_FRAME_SIZE];
                int16_t pcm[LPCNET_FRAME_SIZE];
                fargan_synthesize(&fargan, fpcm, feat);
                for (int s = 0; s < LPCNET_FRAME_SIZE; s++) {
                    float v = fpcm[s] * 32768.0f;
                    if (v >  32767.0f) v =  32767.0f;
                    if (v < -32767.0f) v = -32767.0f;
                    pcm[s] = (int16_t)floor(0.5 + (double)v);
                }
                fwrite(pcm, sizeof(int16_t), (size_t)LPCNET_FRAME_SIZE, fout);
                total_bytes += (uint32_t)(LPCNET_FRAME_SIZE * (int)sizeof(int16_t));
            }
        }
        res.symbols++;
    }

    /* ------------------------------------------------------ finish WAV */
    fseek(fout, 0, SEEK_SET);
    szc_wav_write_header(fout, RADE_FS_SPEECH, total_bytes);
    fclose(fout);

    res.output_seconds = (double)total_bytes / (2.0 * RADE_FS_SPEECH);
    res.snr_db_mean    = res.valid_frames ? snr_sum / res.valid_frames : 0.0f;

    free(iq); free(rx_buf); free(feat_buf); free(eoo_buf);
    rade_close(r);
    rade_finalize();

    if (result) *result = res;
    return SZC_OK;
}
