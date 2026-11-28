/*
  szc_rade_tx_stream.c
  SkipZone Comms: streaming RADE V1 transmitter (Phase 2, step TX-2a).
  Created 2026-11-27 by Claude for Sal Mancuso (W6SAL).

  Same pipeline as szc_rade_encode_file.c (adapted from rade_c's rade_tx_wav.c,
  Copyright (C) 2024 David Rowe, BSD-2-Clause; see that file for the full notice), but
  fed in small chunks so it can run live from the mic:
    16 kHz speech → 10 ms frames (160 samples) → LPCNet features → every 12 frames rade_tx()
  EOO callsign exactly like freedv-backend (BSD, Mooneer Salem):
    rade_text_generate_tx_string(rt, call, len, syms, rade_n_eoo_bits(r)); rade_tx_set_eoo_bits(r, syms);
*/

#include <stdlib.h>
#include <string.h>
#include <math.h>

#include "rade_api.h"
#include "rade_dsp.h"
#include "lpcnet.h"
#include "arch.h"
#include "cpu_support.h"

#include "szc_rade_tx_stream.h"
#include "freedv_backend/rade_text.h"

#define SZC_TX_OUT_SCALE (RADE_INT16_SCALE / 32768.0f)   /* 0.5: same level as the TX-0 WAV */

struct szc_tx {
    struct rade    *r;
    LPCNetEncState *net;
    int             arch;
    int             n_features_in;    /* features per modem frame */
    int             n_tx_out;         /* modem samples per modem frame */
    int             n_eoo_out;        /* modem samples in the End of Over */
    int             frames_per_mf;    /* 10 ms feature frames per modem frame (12) */
    float          *features;         /* n_features_in */
    RADE_COMP      *iq;               /* max(n_tx_out, n_eoo_out) */
    opus_int16      pcm[LPCNET_FRAME_SIZE];
    int             pcm_fill;         /* samples waiting in pcm[] */
    int             feat_idx;         /* feature frames waiting in features[] */
    int             modem_frames;
    int             callsign_set;
};

static int szc_tx_write_real(const RADE_COMP *iq, int n, float *out, int cap) {
    int m = n < cap ? n : cap;
    for (int i = 0; i < m; i++) out[i] = iq[i].real * SZC_TX_OUT_SCALE;
    return m;
}

szc_tx *szc_tx_open(const char *callsign) {
    szc_tx *tx = calloc(1, sizeof(szc_tx));
    if (!tx) return NULL;

    tx->arch = opus_select_arch();
    tx->net = lpcnet_encoder_create();
    if (!tx->net) { free(tx); return NULL; }

    rade_initialize();
    char model_name[] = "(unused, built-in weights)";
    tx->r = rade_open(model_name, RADE_VERBOSE_0);
    if (!tx->r) {
        lpcnet_encoder_destroy(tx->net);
        rade_finalize();
        free(tx);
        return NULL;
    }

    tx->n_features_in = rade_n_features_in_out(tx->r);
    tx->n_tx_out = rade_n_tx_out(tx->r);
    tx->n_eoo_out = rade_n_tx_eoo_out(tx->r);
    tx->frames_per_mf = tx->n_features_in / RADE_NB_TOTAL_FEATURES;
    int iq_n = tx->n_eoo_out > tx->n_tx_out ? tx->n_eoo_out : tx->n_tx_out;
    tx->features = calloc((size_t)tx->n_features_in, sizeof(float));
    tx->iq = calloc((size_t)iq_n, sizeof(RADE_COMP));
    if (!tx->features || !tx->iq) { szc_tx_close(tx); return NULL; }

    if (callsign && callsign[0]) {
        int n_bits = rade_n_eoo_bits(tx->r);
        float *syms = calloc((size_t)(n_bits > 0 ? n_bits : 1), sizeof(float));
        rade_text_t rt = rade_text_create();
        if (syms && rt && n_bits > 0) {
            rade_text_generate_tx_string(rt, callsign, (int)strlen(callsign), syms, n_bits);
            rade_tx_set_eoo_bits(tx->r, syms);
            tx->callsign_set = 1;
        }
        if (rt) rade_text_destroy(rt);
        free(syms);
    }
    return tx;
}

void szc_tx_close(szc_tx *tx) {
    if (!tx) return;
    if (tx->r) { rade_close(tx->r); rade_finalize(); }
    if (tx->net) lpcnet_encoder_destroy(tx->net);
    free(tx->features);
    free(tx->iq);
    free(tx);
}

int szc_tx_modem_cap(const szc_tx *tx, int n_in) {
    if (!tx || n_in < 0) return 0;
    /* frames that can complete from what's waiting plus n_in new samples */
    int frames10 = (tx->pcm_fill + n_in) / LPCNET_FRAME_SIZE;
    int mfs = (tx->feat_idx + frames10) / tx->frames_per_mf + 1;
    return mfs * tx->n_tx_out;
}

int szc_tx_end_cap(const szc_tx *tx) {
    return tx ? tx->n_tx_out + tx->n_eoo_out : 0;
}

int szc_tx_push(szc_tx *tx, const float *speech_16k, int n_in, float *modem_8k, int modem_cap) {
    if (!tx || n_in < 0 || (n_in > 0 && !speech_16k) || modem_cap < 0 || (modem_cap > 0 && !modem_8k)) return -1;
    int written = 0;
    for (int i = 0; i < n_in; i++) {
        float v = speech_16k[i] * 32768.0f;          /* same rounding as rade_tx_wav.c */
        if (v > 32767.0f) v = 32767.0f;
        if (v < -32767.0f) v = -32767.0f;
        tx->pcm[tx->pcm_fill++] = (opus_int16)floor(0.5 + (double)v);
        if (tx->pcm_fill == LPCNET_FRAME_SIZE) {
            lpcnet_compute_single_frame_features(tx->net, tx->pcm,
                &tx->features[tx->feat_idx * RADE_NB_TOTAL_FEATURES], tx->arch);
            tx->pcm_fill = 0;
            tx->feat_idx++;
            if (tx->feat_idx >= tx->frames_per_mf) {
                int n = rade_tx(tx->r, tx->iq, tx->features);
                written += szc_tx_write_real(tx->iq, n, modem_8k + written, modem_cap - written);
                tx->feat_idx = 0;
                tx->modem_frames++;
            }
        }
    }
    return written;
}

int szc_tx_end(szc_tx *tx, float *modem_8k, int modem_cap) {
    if (!tx || modem_cap < 0 || (modem_cap > 0 && !modem_8k)) return -1;
    int written = 0;
    if (tx->feat_idx > 0) {   /* zero-pad and send the partial modem frame */
        memset(&tx->features[tx->feat_idx * RADE_NB_TOTAL_FEATURES], 0,
               (size_t)(tx->frames_per_mf - tx->feat_idx) * RADE_NB_TOTAL_FEATURES * sizeof(float));
        int n = rade_tx(tx->r, tx->iq, tx->features);
        written += szc_tx_write_real(tx->iq, n, modem_8k + written, modem_cap - written);
        tx->feat_idx = 0;
        tx->modem_frames++;
    }
    tx->pcm_fill = 0;   /* < 10 ms of speech left over is dropped, like rade_tx_wav.c */
    int n_eoo = rade_tx_eoo(tx->r, tx->iq);
    written += szc_tx_write_real(tx->iq, n_eoo, modem_8k + written, modem_cap - written);
    return written;
}

int szc_tx_modem_frames(const szc_tx *tx) { return tx ? tx->modem_frames : 0; }
int szc_tx_callsign_set(const szc_tx *tx) { return tx ? tx->callsign_set : 0; }
