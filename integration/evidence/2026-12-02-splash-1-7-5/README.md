# Splash 1.7.5, December 2, 2026

The upgrade from Splash 1.7.4 to 1.7.5 (commit `c04c7ce`), at the owner's word (`db/sources/notes/2026/12/splash-1-7-5-upgrade-approval.md`), tested once each by the light testing rules. Inkling 2 Mini 4-bit with its DFlash2 draft, on the 48 GiB Apple M5 Pro (20 GPU cores), macOS 26.6.2.

The installed app and `output/native` are the same build, executable UUID `E27EF9BD-E030-3D9B-ABB9-918F084F11E9`, engine `314162ea…` as pinned. The prompt header was made again by the 1.7.5 engine: the same inputs (`50a5eb7e…`), cache name (`615df91d…`), 6,041 tokens and 192.8 MB in six files as on 1.7.4; the engine took back 1 state over 188 KV blocks.

| File | What ran | Result |
| --- | --- | --- |
| `header-tests.json`, `header-tests.log` | `.build/debug/sevra-agent-checks --header-tests MODELS output/native/bin/NativeRuntime/libllguidance.dylib output/native/bin/NativeRuntime/engine/splash .build/prompt-header NEW_DIR`, 12 GiB engine | 7 of 8 in 3 min 42 s; `sameAnswers` failed (below) |
| `light-set/`, `light-set.log` | `python3 scripts/check_chat_jobs.py --output DIR` | 11 of 11 in 2 min 36 s, 55.5 s of model time |

Not in this folder, and passed once each: `scripts/check.sh --quick` (2 min 50 s); `scripts/check_splash_text.py` with the 1.7.5 fixtures, 34 exact prompts, 84 streaming decodes and 32 output projections across 4,067 chunk layouts.

`sameAnswers`, read from its result and not run again: the restored header resumed 6,016 tokens and answered "Which supplier is cheaper?" in 3 decisions, word for word as the restored run on 1.7.4 did. The run that computed the header diverged from it at token 64 (66 on 1.7.4), then added "about 12.73% less", which took a fourth decision; the test reads the extra number as a different fact. The test notes that the engine does not repeat token for token across processes. The other seven passed, and a restored first turn took 25.5 s against 33.2 s computed (27.9 and 36.3 s on 1.7.4, on a busier Mac).

Not run: the app window; all 36 model jobs; app building; the floor and 32K starts; a matched 1.7.4 against 1.7.5 timing. 1.7.5's speed changes are for M3, M4 and other M5 GPUs, none of which ran here.
