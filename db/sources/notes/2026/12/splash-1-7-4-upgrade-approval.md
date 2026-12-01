---
type: note
id: 01m8rrh2mw8d02pr6b5tj61xfe
created: 2026-12-01T12:16:01.692704+00:00
updated: 2026-12-01T12:16:09.844998+00:00
summary: Carlos asks for the Splash 1.7.4 upgrade, tested in full.
told_by: Carlos
---
# Owner asks for the Splash 1.7.4 upgrade, tested in full

On November 29, 2026, Carlos asked for the latest Splash version (1.7.4, published November 28; the app and his Splash.app were on 1.7.3), then asked for an in-depth review of every 1.7.4 change and whether it is worth updating. He was told that for Sevra it is worth it but not a drop-in: faster decode at Sevra's 16-row steps on M5 GPUs, a short shared head now keeps its cache state, fewer disk-cache and memory failures, clearer capacity errors; that the headline gains (more context in the same memory, fewer SSD writes, crash recovery, multi-lane speed, int8 prefill, tool-call fixes) do not apply to Sevra's one lane, emptied cache, bf16 activations and grammar; and that adoption needs protocol 17, the header's new window files, a remade header and the evidence run again.

On December 1, 2026, after confirming 1.7.4 was still the latest, he answered: "yes, upgrade Sevra to 1.7.4 do it all and test that everything works. Test every single thing."

This approves the pin move to Splash 1.7.4 and the update-splash skill's work, and asks for every check to run once. The light testing rules still govern how: English only, one run each, no reruns or repeated timings. It does not by itself approve a push or a release.
