/*---------------------------------------------------------------------------*\

  szc_rade_rx_stream.c

  SkipZone Comms: streaming RADE receiver (live radio audio in small chunks,
  16 kHz speech out), for the iPhone app's Phase 1 live receive.

  Written 2026-11-24 by Claude for Sal Mancuso (W6SAL). The receive loop,
  input scaling and FARGAN warm-up follow rade_c's src/rade_rx_wav.c
  (Copyright (C) 2024 David Rowe, BSD license below) and the "RADE V1 receive
  loop" in rade_c's RadeAPIUse.md. What is new here:
    - State lives in an szc_rx handle so audio can arrive in any chunk size.
    - An input FIFO collects samples until rade_nin() are ready.
    - Speech comes out as floats for AVAudioEngine instead of a WAV file.
    - Status snapshot (sync, SNR, frequency offset, EOO, totals) per push.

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

#include "szc_rade_rx_stream.h"

/* Input scaling. rade_rx_wav.c feeds rade_rx int16 * (2 / 16384), the real-signal
   scale RadeAPIUse.md calls validated on hardware (~1.22E-4 per int16 step).
   AVAudioEngine floats are int16 / 32768, so the same scale is float * 4.0. */
#define SZC_RX_INPUT_GAIN 4.0f

struct szc_rx {
    struct rade *r;

    /* input FIFO: collects samples until rade_nin() are ready */
    RADE_COMP *in_buf;
    int        in_fill;
    int        nin_max;
    int        nin_nominal;

    /* receiver outputs */
    float *feat_buf;
    int    n_features_out;
    float *eoo_buf;          /* scratch for rade_rx */
    float *eoo_saved;        /* copy of the last EOO frame's bits */
    int    n_eoo_bits;
    int    have_eoo;
    int    max_speech_per_call;

    /* FARGAN vocoder (same 5-frame warm-up as rade_rx_wav.c) */
    FARGANState fargan;
    int   fargan_ready;
    int   cont_frames;
    float cont_buf[5 * NB_TOTAL_FEATURES];

    /* running totals */
    long   total_in;
    long   total_speech;
    int    symbols;
    int    sync_symbols;
    int    valid_frames;
    int    eoo_count;
    double snr_sum;
};

szc_rx *szc_rx_open(int use_v2) {
    szc_rx *rx = calloc(1, sizeof(szc_rx));
    if (!rx) return NULL;

    rade_initialize();
    int flags = RADE_VERBOSE_0;
    if (use_v2) flags |= RADE_MODE_V2;
    char model_name[] = "";                  /* "" = built-in weights (RadeAPIUse.md) */
    rx->r = rade_open(model_name, flags);
    if (!rx->r) { rade_finalize(); free(rx); return NULL; }

    rx->nin_max             = rade_nin_max(rx->r);
    rx->nin_nominal         = rade_nin(rx->r);
    rx->n_features_out      = rade_n_features_in_out(rx->r);
    rx->n_eoo_bits          = rade_n_eoo_bits(rx->r);
    rx->max_speech_per_call = (rx->n_features_out / RADE_NB_TOTAL_FEATURES) * LPCNET_FRAME_SIZE;

    rx->in_buf   = malloc((size_t)rx->nin_max * sizeof(RADE_COMP));
    rx->feat_buf = malloc((size_t)rx->n_features_out * sizeof(float));
    if (rx->n_eoo_bits) {
        rx->eoo_buf   = malloc((size_t)rx->n_eoo_bits * sizeof(float));
        rx->eoo_saved = calloc((size_t)rx->n_eoo_bits, sizeof(float));
    }
    if (!rx->in_buf || !rx->feat_buf ||
        (rx->n_eoo_bits && (!rx->eoo_buf || !rx->eoo_saved))) {
        szc_rx_close(rx);
        return NULL;
    }

    fargan_init(&rx->fargan);
    return rx;
}

void szc_rx_close(szc_rx *rx) {
    if (!rx) return;
    free(rx->in_buf);
    free(rx->feat_buf);
    free(rx->eoo_buf);
    free(rx->eoo_saved);
    if (rx->r) {
        rade_close(rx->r);
        rade_finalize();
    }
    free(rx);
}

int szc_rx_speech_cap(const szc_rx *rx, int n_in) {
    if (!rx || n_in < 0) return 0;
    /* Generous bound: assume rade_nin() could be as small as half its nominal value. */
    int half = rx->nin_nominal / 2;
    if (half < 1) half = 1;
    int max_calls = (n_in + rx->nin_max) / half + 1;
    return max_calls * rx->max_speech_per_call;
}

int szc_rx_push(szc_rx *rx, const float *in_8k, int n_in,
                float *speech_16k, int speech_cap, szc_rx_status *status) {
    if (!rx || n_in < 0 || (n_in > 0 && !in_8k) || speech_cap < 0 ||
        (speech_cap > 0 && !speech_16k)) {
        return -1;
    }

    int written = 0;
    int dropped = 0;
    int eoo_now = 0;
    int i = 0;

    while (i < n_in) {
        int nin  = rade_nin(rx->r);              /* call before every rade_rx() */
        int need = nin - rx->in_fill;
        int take = (n_in - i < need) ? (n_in - i) : need;

        /* real audio to IQ with imag = 0 (same as rade_rx_wav.c) */
        for (int k = 0; k < take; k++) {
            rx->in_buf[rx->in_fill + k].real = in_8k[i + k] * SZC_RX_INPUT_GAIN;
            rx->in_buf[rx->in_fill + k].imag = 0.0f;
        }
        rx->in_fill += take;
        i           += take;

        if (rx->in_fill < nin) break;            /* wait for more audio */

        int has_eoo = 0;
        int n_out   = rade_rx(rx->r, rx->feat_buf, &has_eoo, rx->eoo_buf, rx->in_buf);
        rx->in_fill = 0;

        rx->symbols++;
        if (rade_sync(rx->r)) rx->sync_symbols++;

        if (has_eoo) {
            eoo_now = 1;
            rx->eoo_count++;
            if (rx->n_eoo_bits) {
                memcpy(rx->eoo_saved, rx->eoo_buf, (size_t)rx->n_eoo_bits * sizeof(float));
                rx->have_eoo = 1;
            }
        }

        if (n_out > 0) {
            rx->valid_frames++;
            rx->snr_sum += rade_snrdB_3k_est(rx->r);
            int n_frames = n_out / RADE_NB_TOTAL_FEATURES;

            for (int fi = 0; fi < n_frames; fi++) {
                float *feat = &rx->feat_buf[fi * RADE_NB_TOTAL_FEATURES];

                /* fargan_cont warm-up: buffer the first 5 frames (rade_rx_wav.c) */
                if (!rx->fargan_ready) {
                    memcpy(&rx->cont_buf[rx->cont_frames * RADE_NB_TOTAL_FEATURES],
                           feat, (size_t)RADE_NB_TOTAL_FEATURES * sizeof(float));
                    if (++rx->cont_frames >= 5) {
                        float packed[5 * NB_FEATURES];
                        for (int p = 0; p < 5; p++)
                            memcpy(&packed[p * NB_FEATURES],
                                   &rx->cont_buf[p * NB_TOTAL_FEATURES],
                                   (size_t)NB_FEATURES * sizeof(float));
                        float zeros[FARGAN_CONT_SAMPLES];
                        memset(zeros, 0, sizeof(zeros));
                        fargan_cont(&rx->fargan, zeros, packed);
                        rx->fargan_ready = 1;
                    }
                    continue;
                }

                /* synthesize one 10 ms speech frame */
                float fpcm[LPCNET_FRAME_SIZE];
                fargan_synthesize(&rx->fargan, fpcm, feat);
                for (int s = 0; s < LPCNET_FRAME_SIZE; s++) {
                    float v = fpcm[s];
                    if (v >  1.0f) v =  1.0f;
                    if (v < -1.0f) v = -1.0f;
                    if (written < speech_cap) speech_16k[written++] = v;
                    else dropped++;
                }
            }
        }
    }

    rx->total_in     += n_in;
    rx->total_speech += written;

    if (status) {
        memset(status, 0, sizeof(*status));
        status->sync = rade_sync(rx->r) ? 1 : 0;
        if (status->sync) {
            status->snr_db         = rade_snrdB_3k_est(rx->r);
            status->freq_offset_hz = rade_freq_offset(rx->r);
        }
        status->eoo                  = eoo_now;
        status->speech_samples       = written;
        status->dropped_samples      = dropped;
        status->total_in_samples     = rx->total_in;
        status->total_speech_samples = rx->total_speech;
        status->total_symbols        = rx->symbols;
        status->total_sync_symbols   = rx->sync_symbols;
        status->total_valid_frames   = rx->valid_frames;
        status->total_eoo            = rx->eoo_count;
        status->mean_snr_db          = rx->valid_frames ? (float)(rx->snr_sum / rx->valid_frames) : 0.0f;
    }
    return written;
}

int szc_rx_last_eoo_bits(const szc_rx *rx, float *out, int cap) {
    if (!rx || !rx->have_eoo || rx->n_eoo_bits == 0) return 0;
    if (out && cap > 0) {
        int n = (cap < rx->n_eoo_bits) ? cap : rx->n_eoo_bits;
        memcpy(out, rx->eoo_saved, (size_t)n * sizeof(float));
    }
    return rx->n_eoo_bits;
}

/* ---- WAV writer (header layout as in rade_rx_wav.c) ---- */

static void szc_stream_wav_header(FILE *f, int sample_rate, uint32_t data_bytes) {
    uint16_t nch = 1, bps = 16, fmt = 1;
    uint32_t fmt_size    = 16;
    uint16_t block_align = (uint16_t)(nch * bps / 8);
    uint32_t byte_rate   = (uint32_t)sample_rate * block_align;
    uint32_t riff_size   = 36 + data_bytes;
    uint32_t sr          = (uint32_t)sample_rate;

    fwrite("RIFF", 1, 4, f);  fwrite(&riff_size, 4, 1, f);
    fwrite("WAVE", 1, 4, f);
    fwrite("fmt ", 1, 4, f);  fwrite(&fmt_size, 4, 1, f);
    fwrite(&fmt, 2, 1, f);    fwrite(&nch, 2, 1, f);
    fwrite(&sr, 4, 1, f);     fwrite(&byte_rate, 4, 1, f);
    fwrite(&block_align, 2, 1, f); fwrite(&bps, 2, 1, f);
    fwrite("data", 1, 4, f);  fwrite(&data_bytes, 4, 1, f);
}

int szc_write_speech_wav(const char *path, const float *speech, int n, int sample_rate) {
    if (!path || n < 0 || (n > 0 && !speech) || sample_rate <= 0) return -1;
    FILE *f = fopen(path, "wb");
    if (!f) return -1;
    szc_stream_wav_header(f, sample_rate, (uint32_t)n * 2u);
    for (int i = 0; i < n; i++) {
        float v = speech[i] * 32768.0f;          /* same rounding as rade_rx_wav.c */
        if (v >  32767.0f) v =  32767.0f;
        if (v < -32767.0f) v = -32767.0f;
        int16_t s = (int16_t)floor(0.5 + (double)v);
        fwrite(&s, 2, 1, f);
    }
    fclose(f);
    return 0;
}
