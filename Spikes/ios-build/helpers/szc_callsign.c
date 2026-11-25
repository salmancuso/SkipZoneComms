/*
  szc_callsign.c
  SkipZone Comms: decode the sender's callsign from a RADE V1 End of Over frame.
  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).

  Uses freedv-backend's rade_text (BSD, Mooneer Salem), the same way FreeDV does:
  rade_text_rx(text, eooOut, rade_n_eoo_bits / 2)  (freedv-backend RADEReceiveStep.cpp).
*/

#include <string.h>

#include "szc_callsign.h"
#include "freedv_backend/rade_text.h"

typedef struct {
    char text[16];
    int  len;
} szc_callsign_result;

/* rade_text calls this when the CRC checks out. */
static void szc_on_callsign(rade_text_t rt, const char *txt, int length, void *state) {
    (void)rt;
    szc_callsign_result *r = (szc_callsign_result *)state;
    int n = length;
    if (n > (int)sizeof(r->text) - 1) n = (int)sizeof(r->text) - 1;
    if (n < 0) n = 0;
    memcpy(r->text, txt, (size_t)n);
    r->text[n] = 0;
    r->len = n;
}

int szc_decode_callsign(const float *eoo_bits, int n_bits, char *out, int out_cap) {
    if (!eoo_bits || n_bits < 112 || !out || out_cap < 2) return 0;
    out[0] = 0;

    szc_callsign_result r;
    memset(&r, 0, sizeof(r));

    rade_text_t rt = rade_text_create();
    if (!rt) return 0;
    rade_text_set_rx_callback(rt, szc_on_callsign, &r);

    /* rade_text_rx takes a non-const pointer; work on a copy so the caller's bits stay intact. */
    float tmp[512];
    int n = n_bits < 512 ? n_bits : 512;
    memcpy(tmp, eoo_bits, (size_t)n * sizeof(float));
    rade_text_rx(rt, tmp, n / 2);          /* symbols = bits / 2 (I/Q pairs) */
    rade_text_destroy(rt);

    if (r.len <= 0) return 0;
    int m = r.len < out_cap - 1 ? r.len : out_cap - 1;
    memcpy(out, r.text, (size_t)m);
    out[m] = 0;
    return m;
}
