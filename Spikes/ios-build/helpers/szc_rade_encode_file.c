/*
  szc_rade_encode_file.c
  SkipZone Comms: speech WAV → RADE V1 modem WAV, on the iPhone (Phase 2, step TX-0).
  Created 2026-11-27 by Claude for Sal Mancuso (W6SAL).

  Adapted from rade_c's src/rade_tx_wav.c (Copyright (C) 2024 David Rowe, BSD license below),
  turned into a function that reports results instead of printing them. The End of Over
  callsign is added the way freedv-backend does it (its tests and RADE transmit step):
      rade_text_generate_tx_string(text, call, len, eooSyms, rade_n_eoo_bits(r));
      rade_tx_set_eoo_bits(r, eooSyms);
  (freedv-backend rade_text is BSD, Mooneer Salem.)

  Original rade_tx_wav.c license:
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
#include "lpcnet.h"
#include "arch.h"
#include "cpu_support.h"

#include "szc_rade_encode_file.h"
#include "freedv_backend/rade_text.h"

/* ---- WAV helpers (same as rade_tx_wav.c) ---- */

typedef struct {
    int      sample_rate;
    int      num_channels;
    int      bits_per_sample;
    int      is_float;
    long     data_offset;
    uint32_t data_size;
} szc_enc_wav_info;

static int szc_enc_read_header(FILE *f, szc_enc_wav_info *info) {
    char tag[4];
    uint32_t riff_size;
    if (fread(tag, 1, 4, f) != 4 || memcmp(tag, "RIFF", 4)) return -1;
    if (fread(&riff_size, 4, 1, f) != 1) return -1;
    if (fread(tag, 1, 4, f) != 4 || memcmp(tag, "WAVE", 4)) return -1;
    info->data_offset = -1;
    while (1) {
        char chunk_id[4];
        uint32_t chunk_size;
        if (fread(chunk_id, 1, 4, f) != 4) break;
        if (fread(&chunk_size, 4, 1, f) != 1) break;
        if (memcmp(chunk_id, "fmt ", 4) == 0) {
            if (chunk_size < 16) return -1;
            uint8_t buf[16];
            if (fread(buf, 1, 16, f) != 16) return -1;
            uint16_t audio_fmt, nch, bps;
            uint32_t sr;
            memcpy(&audio_fmt, buf + 0, 2);
            memcpy(&nch, buf + 2, 2);
            memcpy(&sr, buf + 4, 4);
            memcpy(&bps, buf + 14, 2);
            info->sample_rate = (int)sr;
            info->num_channels = (int)nch;
            info->bits_per_sample = (int)bps;
            info->is_float = (audio_fmt == 3);
            if (chunk_size > 16) fseek(f, (long)(chunk_size - 16), SEEK_CUR);
        } else if (memcmp(chunk_id, "data", 4) == 0) {
            info->data_offset = ftell(f);
            info->data_size = chunk_size;
            break;
        } else {
            fseek(f, (long)((chunk_size + 1) & ~1u), SEEK_CUR);
        }
    }
    return (info->data_offset >= 0) ? 0 : -1;
}

static void szc_enc_write_header(FILE *f, int sample_rate, uint32_t data_bytes) {
    uint16_t nch = 1, bps = 16, fmt = 1;
    uint32_t fmt_size = 16;
    uint16_t block_align = (uint16_t)(nch * bps / 8);
    uint32_t byte_rate = (uint32_t)sample_rate * block_align;
    uint32_t riff_size = 36 + data_bytes;
    uint32_t sr = (uint32_t)sample_rate;
    fwrite("RIFF", 1, 4, f); fwrite(&riff_size, 4, 1, f);
    fwrite("WAVE", 1, 4, f);
    fwrite("fmt ", 1, 4, f); fwrite(&fmt_size, 4, 1, f);
    fwrite(&fmt, 2, 1, f); fwrite(&nch, 2, 1, f);
    fwrite(&sr, 4, 1, f); fwrite(&byte_rate, 4, 1, f);
    fwrite(&block_align, 2, 1, f); fwrite(&bps, 2, 1, f);
    fwrite("data", 1, 4, f); fwrite(&data_bytes, 4, 1, f);
}

/* Real part of the IQ samples as 16-bit PCM (nominal 1.0 → 16384, 6 dB headroom). */
static uint32_t szc_enc_write_real(FILE *f, int16_t *out_buf, const RADE_COMP *iq, int n) {
    for (int i = 0; i < n; i++) {
        float v = iq[i].real * RADE_INT16_SCALE;
        if (v > 32767.0f) v = 32767.0f;
        if (v < -32767.0f) v = -32767.0f;
        out_buf[i] = (int16_t)floor(0.5 + (double)v);
    }
    fwrite(out_buf, sizeof(int16_t), (size_t)n, f);
    return (uint32_t)(n * (int)sizeof(int16_t));
}

/* ---- The encoder ---- */

int szc_rade_encode_wav(const char *in_path, const char *out_path,
                        const char *callsign, szc_encode_result *result) {
    szc_encode_result dummy;
    if (!result) result = &dummy;
    memset(result, 0, sizeof(*result));

    /* 1. Read the speech WAV (16 kHz, 16-bit, mono). */
    FILE *fin = fopen(in_path, "rb");
    if (!fin) return SZC_ERR_OPEN_INPUT;
    szc_enc_wav_info wav;
    if (szc_enc_read_header(fin, &wav) != 0) { fclose(fin); return SZC_ERR_NOT_WAV; }
    result->input_rate = wav.sample_rate;
    result->input_channels = wav.num_channels;
    result->input_bits = wav.bits_per_sample;
    if (wav.bits_per_sample != 16 || wav.is_float || wav.sample_rate != RADE_FS_SPEECH || wav.num_channels != 1) {
        fclose(fin);
        return SZC_ERR_BAD_FORMAT;
    }
    long n_16k = (long)wav.data_size / 2;
    int16_t *speech = malloc((size_t)(n_16k > 0 ? n_16k : 1) * sizeof(int16_t));
    if (!speech) { fclose(fin); return SZC_ERR_NO_MEMORY; }
    n_16k = (long)fread(speech, sizeof(int16_t), (size_t)n_16k, fin);
    fclose(fin);
    result->input_seconds = (double)n_16k / RADE_FS_SPEECH;

    /* 2. Feature extractor + RADE transmitter (V1, built-in weights). */
    int arch = opus_select_arch();
    LPCNetEncState *net = lpcnet_encoder_create();
    if (!net) { free(speech); return SZC_ERR_FEATURES; }

    rade_initialize();
    char model_name[] = "(unused, built-in weights)";
    struct rade *r = rade_open(model_name, RADE_VERBOSE_0);
    if (!r) {
        lpcnet_encoder_destroy(net);
        free(speech);
        rade_finalize();
        return SZC_ERR_RADE_OPEN;
    }

    int n_features_in = rade_n_features_in_out(r);
    int n_tx_out = rade_n_tx_out(r);
    int n_eoo_out = rade_n_tx_eoo_out(r);
    int frames_per_mf = n_features_in / RADE_NB_TOTAL_FEATURES;   /* 12 feature frames per modem frame */

    float *features_in = malloc((size_t)n_features_in * sizeof(float));
    RADE_COMP *tx_out = malloc((size_t)n_tx_out * sizeof(RADE_COMP));
    RADE_COMP *eoo_out = malloc((size_t)n_eoo_out * sizeof(RADE_COMP));
    int out_buf_n = (n_eoo_out > n_tx_out) ? n_eoo_out : n_tx_out;
    int16_t *out_buf = malloc((size_t)out_buf_n * sizeof(int16_t));
    if (!features_in || !tx_out || !eoo_out || !out_buf) {
        free(features_in); free(tx_out); free(eoo_out); free(out_buf); free(speech);
        lpcnet_encoder_destroy(net);
        rade_close(r); rade_finalize();
        return SZC_ERR_NO_MEMORY;
    }

    /* 3. Callsign into the End of Over frame (V1), exactly like freedv-backend. */
    if (callsign && callsign[0]) {
        int n_eoo_bits = rade_n_eoo_bits(r);
        float *eoo_syms = calloc((size_t)(n_eoo_bits > 0 ? n_eoo_bits : 1), sizeof(float));
        rade_text_t rt = rade_text_create();
        if (eoo_syms && rt && n_eoo_bits > 0) {
            rade_text_generate_tx_string(rt, callsign, (int)strlen(callsign), eoo_syms, n_eoo_bits);
            rade_tx_set_eoo_bits(r, eoo_syms);
            result->callsign_sent = 1;
        }
        if (rt) rade_text_destroy(rt);
        free(eoo_syms);
    }

    /* 4. Output WAV (header patched at the end). */
    FILE *fout = fopen(out_path, "wb");
    if (!fout) {
        free(features_in); free(tx_out); free(eoo_out); free(out_buf); free(speech);
        lpcnet_encoder_destroy(net);
        rade_close(r); rade_finalize();
        return SZC_ERR_OPEN_OUTPUT;
    }
    szc_enc_write_header(fout, RADE_FS, 0);
    uint32_t total_bytes = 0;

    /* 5. Speech → 10 ms feature frames → every 12 frames, one modem frame. */
    long pos = 0;
    int feat_idx = 0;
    while (pos + LPCNET_FRAME_SIZE <= n_16k) {
        lpcnet_compute_single_frame_features(net, (opus_int16 *)&speech[pos],
                                             &features_in[feat_idx * RADE_NB_TOTAL_FEATURES], arch);
        pos += LPCNET_FRAME_SIZE;
        feat_idx++;
        if (feat_idx >= frames_per_mf) {
            int n_out = rade_tx(r, tx_out, features_in);
            total_bytes += szc_enc_write_real(fout, out_buf, tx_out, n_out);
            feat_idx = 0;
            result->modem_frames++;
        }
    }
    if (feat_idx > 0) {   /* zero-pad and send the last partial modem frame */
        memset(&features_in[feat_idx * RADE_NB_TOTAL_FEATURES], 0,
               (size_t)(frames_per_mf - feat_idx) * RADE_NB_TOTAL_FEATURES * sizeof(float));
        int n_out = rade_tx(r, tx_out, features_in);
        total_bytes += szc_enc_write_real(fout, out_buf, tx_out, n_out);
        result->modem_frames++;
    }

    /* 6. End of Over (carries the callsign bits set above). */
    int n_eoo = rade_tx_eoo(r, eoo_out);
    total_bytes += szc_enc_write_real(fout, out_buf, eoo_out, n_eoo);
    result->eoo_samples = n_eoo;

    /* ADDED 2026-11-27: 1 s of silence after the End of Over. The receiver works in whole
       blocks, so without a tail the last partial block (holding the EOO) never gets processed
       and the callsign is lost. On air the same applies: stay keyed briefly after the EOO. */
    {
        int16_t zeros[RADE_FS / 10];   /* 100 ms of silence */
        memset(zeros, 0, sizeof(zeros));
        for (int k = 0; k < 10; k++) {
            fwrite(zeros, sizeof(int16_t), (size_t)(RADE_FS / 10), fout);
            total_bytes += (uint32_t)sizeof(zeros);
        }
    }

    fseek(fout, 0, SEEK_SET);
    szc_enc_write_header(fout, RADE_FS, total_bytes);
    fclose(fout);
    result->output_seconds = (double)total_bytes / (2.0 * RADE_FS);

    free(features_in); free(tx_out); free(eoo_out); free(out_buf); free(speech);
    lpcnet_encoder_destroy(net);
    rade_close(r);
    rade_finalize();
    return SZC_OK;
}
