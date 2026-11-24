# License Audit: RADE C library (freedv/rade_c)

As of 2026-11-15. Audited from local clones in vendor/ (read only, nothing built or linked). Claude is not a lawyer; this is context, not legal advice.

**Verdict:** rade_c is clean for a free App Store app. Every source file is BSD-style; there is no GPL or LGPL text anywhere in the repo. The only open licensing item is the FreeDV on-air callsign (EOO text) format, which lives outside rade_c.

## What was cloned
| Repo | Commit | Notes |
| --- | --- | --- |
| freedv/rade_c | 77980d6 (2026-11-16 ACST, "Merge pull request #31 from freedv/dr-v2-wrong-k") | Official FreeDV C library, RADE V1 + V2 |
| peterbmarks/radae_nopy | 9332f3c (2026-07-16) | Now only a README: "This repository has moved to freedv/rade_c." Nothing else to audit. |

## Findings
| Component | Where | License found | App Store OK? |
| --- | --- | --- | --- |
| Repo license | rade_c/LICENSE | BSD 2-Clause, "Copyright (c) 2026, Peter B Marks" | Yes, with notice in the app |
| Core RADE code (rade_api, tx, rx, ofdm, acq, sync, dsp, bpf, v2) | src/ | BSD-style headers, Copyright (C) 2024/2025 David Rowe | Yes |
| Neural encoder/decoder core | src/rade_enc.c, rade_dec.c, rade_core.h | BSD-style, Copyright (c) 2022 Amazon, written by Jan Buethe (LPCNet/Opus lineage) | Yes |
| Model weights | src/*_data.c / *_data.h (auto-generated from checkpoints) | No per-file header; covered by repo BSD-2 LICENSE | Yes |
| KISS FFT | src/kiss_fft*.c/h | BSD-style, Copyright (c) 2003-2010 Mark Borgerding | Yes |
| Opus + FARGAN/LPCNet | Downloaded at build time by cmake/BuildOpus.cmake from xiph/opus commit 940d4e5, plus two small patches (src/opus-nnet.*.diff, 37 lines) | BSD 3-Clause + royalty-free patent grants (Xiph, Broadcom, Microsoft) | Yes, with notice |
| GPL / LGPL | grep of src/, cmake/, test/, CMakeLists.txt | None found | n/a |
| Files with no header | test programs, generated weight files, a few headers | Covered by repo LICENSE | Yes |

## The one open item: on-air callsign (EOO text)
- rade_c only moves raw EOO bits (rade_tx_set_eoo_bits, EOO soft bits out of rade_rx). It contains no on-air callsign encoder.
- src/rade_v1_text_test.c uses a simple 7-bit ASCII test scheme. HYPOTHESIS: this is not the format FreeDV GUI puts on the air, so it likely won't interoperate.
- FreeDV GUI's rade_text (reported BSD-2) uses codec2 parts reported as LGPL-2.1 (per downstream credit lists and Lee BX4ACP's notes). Not verified from source here.
- LGPL plus static linking on iOS is awkward (users must be able to relink). Options: (1) ask David/Peter whether a BSD version of the on-air EOO text format exists or can be offered; (2) implement the format clean-room from a written spec, if the PLT provides one; (3) ship receive/transmit first without callsign display.
- RADE voice decode/encode does not depend on this. Phase 0/1 can proceed.

## Obligations when we ship
- Acknowledgements screen in the app with the full BSD notices: rade_c (Peter B Marks; David Rowe), Amazon/Jan Buethe (LPCNet-derived code), Mark Borgerding (KISS FFT), Xiph.Org Opus (BSD-3 + patent grant link).
- Keep copyright headers intact in any source we vendor.
- Pin the rade_c commit (V2 API and weights may change without notice per the README).

## Housekeeping
- vendor/ is a set of nested git clones inside the SkipZoneComms repo. Add vendor/ to .gitignore (or use a pinned submodule) before committing.
