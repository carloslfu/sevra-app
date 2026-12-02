---
type: note
id: 01m8vjz3ghpvn8wkv2nf3bzfjp
created: 2026-12-02T14:36:33.169139+00:00
updated: 2026-12-02T14:36:36.004197+00:00
summary: Carlos asks for the Splash 1.7.5 upgrade.
told_by: Carlos
---
# Owner asks for the Splash 1.7.5 upgrade

On December 2, 2026, after Sevra moved to Splash 1.7.4 and Splash 1.7.5 was published (December 2, 01:24 UTC), Carlos asked to "check the new changes and if it would benefit us". He was told that on his 20-core M5 Pro almost nothing changes; that 1.7.5 gives back the MoE speed M3 and M4 GPUs lost in 1.7.4 and plans the base M5, the 40-core M5 Max and the M5 Ultra with a memory rate; that the idle release of the prefix cache, the tool-call and quoted-tag fixes, the scheduling lift and the re-run after an engine failure belong to Splash's server or to an engine Sevra already stops after ten idle minutes; and that the upgrade looked like a pin move with no code change, tested with the quick checks, the header tests and the light set. After a short summary he answered: "do it!!"

This approves the pin move to Splash 1.7.5 and the update-splash skill's work, tested by the light testing rules: the quick checks, the header tests and the light set, once each. It does not by itself approve a push or a release.
