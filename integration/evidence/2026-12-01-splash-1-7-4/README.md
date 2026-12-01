# Splash 1.7.4, December 1, 2026

The upgrade from Splash 1.7.3 to 1.7.4 (commit `63603d4`), tested once each at the owner's word ("test every single thing", `db/sources/notes/2026/12/splash-1-7-4-upgrade-approval.md`). Inkling 2 Mini 4-bit with its DFlash2 draft, on the 48 GiB Apple M5 Pro (20 GPU cores), macOS 26.6.2. Other sessions were rendering video on the Mac at the same time, with 5.4 of 6 GB of swap in use, so the timings here describe a loaded Mac and do not compare with earlier runs.

The installed app and `output/native` are the same build, executable UUID `F48D8983-F434-3B90-A2A9-4194725A6F81`, engine `adffac91…` as pinned. Its prompt header is 6,041 tokens (inputs `50a5eb7e…`), 192.8 MB in six files.

| File | What ran | Result |
| --- | --- | --- |
| `header-tests.json`, `header-tests.log` | `.build/debug/sevra-agent-checks --header-tests MODELS output/native/bin/NativeRuntime/libllguidance.dylib output/native/bin/NativeRuntime/engine/splash .build/prompt-header NEW_DIR`, 12 GiB engine | 8 of 8 in 5 min 8 s |
| `all-jobs/`, `all-jobs.log` | `python3 scripts/check_chat_jobs.py --jobs '*' --long-run-approved --output DIR`, 20 GiB engine | 34 of 36 in 14 min: the light set 11 of 11, the failure evals 4 of 4, the `defaults.*` jobs 4 of 4; `build.app` and `change.remove_document` failed (transcripts kept) |
| `app-building/`, `app-building.log` | `SEVRA_APP_CASES="Stock desk" python3 scripts/check_native_app_authoring.py --live MODELS GUIDANCE ENGINE DIR` | Passed in 20 min 22 s: saved after 3 synthetic checks, edited to add a Clear form button and saved again after 5. The test workbook is left out |
| `floor/`, `floor.log` | `SEVRA_ACT_AS_FREE_GIB=12 python3 scripts/check_chat_jobs.py --jobs read.supplier_comparison --output DIR` | The engine started at the 8 GiB 64 MiB floor with 64K of context; the job passed in 31.7 s of model time |
| `context-32k/`, `context-32k.log` | `SEVRA_ACT_AS_MEMORY_GIB=24 python3 scripts/check_chat_jobs.py --jobs read.supplier_comparison --output DIR` | 32K of context from the 64K header; passed in 3.4 s of model time |
| `chat-timing.jsonl`, `chat-timing.log` | The five-message conversation through the product's chat path: `.build/chat-timing-release/release/sevra-product-checks --first-request MODELS output/native/bin WORKBOOK "hi" "what can you do for me?" "tell me more about the first one" "what's in this workbook?" "thanks"`, on a `sevra demo` workbook, 12 GiB engine | All five turns answered, 21.6, 14.2, 63.1, 47.1 and 12.2 s; the header resumed on every turn |

Not in this folder, and passed once each: `scripts/check.sh --quick` (5 min 46 s) and `scripts/check.sh` (11 min 38 s, the packaged app journeys included); 39 Splash checks; the agent suite after the capacity message changed.

The two failed jobs, read from their transcripts and not run again:

- `change.remove_document`: asked to "remove it" after saving a story, the model asked whether the story or the Supplier comparison table was meant, as removing is destructive. Removing already waits for the person's confirmation. It passed on 1.7.3 on November 29.
- `build.app`: the model read the app guide and the Parts table, ran one script three times while the host said it had just run, and ended by asking to confirm instead of saving. On 1.7.3 on November 30 it reached the save, where the command line stops by design. The live app building above passed.

Not run: the app's window, because the owner declined screen access for it; the older Excel, Home and chat live probes of `check_native_app_authoring.py`; a 1.7.3 against 1.7.4 timing under matched conditions.
