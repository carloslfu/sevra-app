---
type: note
id: 01m8hznxb129mkmee3gkpq8x5g
created: 2026-11-28T21:06:19.105074+00:00
updated: 2026-11-28T21:06:19.105074+00:00
summary: Carlos asks to replace Qwen3.6 with Inkling 2 Mini in every place, after the failure-eval screen.
told_by: Carlos
---
# Owner asks to replace Qwen with Inkling 2 Mini everywhere

On November 28, 2026, Carlos was shown a screen of the four model failure evals. Outside the app's engine path, through Splash 1.7.3's server with Sevra's own tools, Inkling 2 Mini passed the PTO job, which Qwen3.6-35B-A3B failed with the same made-up July dates as in the app. Both passed payroll. The automation jobs could not be scored there. Inkling was about 2 to 4 times slower per job.

Asked whether to scope a port or first screen the light jobs, he answered that it was a yes because Inkling is clearly better, enough to make up for the speed, and then:

> Okay, do it. Replace the other one in every single place. Replace Qwen 3.6 in every single place. Do deep research of the whole codebase: every single feature, every single thing that it does, the header, etc., and replace it with this one. Be sure it is optimal, good, and well integrated.

He then approved downloading `mlx-community/Inkling-2-Mini-4bit` (17.3 GB, revision 9c0e2960609ba7cb40daf92c6f7bf8ed56e1dd62) from Hugging Face.

This authorizes replacing the app's only model, Qwen3.6-35B-A3B 4-bit with its DFlash2 draft, by Inkling 2 Mini 4-bit with its DFlash2 draft, in setup, prompt rendering, output, grammar, reasoning, the prompt header, memory sizing, checks, product text and records. Dated evidence stays as it was. It does not authorize a push or a release. The light testing rules still apply.
