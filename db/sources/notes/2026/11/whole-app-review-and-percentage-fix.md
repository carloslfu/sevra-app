---
type: note
id: 01m8n1n6yrwm7rayn32zp756st
created: 2026-11-30T01:38:36.632205+00:00
updated: 2026-11-30T01:38:36.632205+00:00
summary: Carlos asks for an adversarial review of the whole app on Inkling, then for the fix to the refused percentage falls it found.
told_by: Carlos
---
# Owner asks for a whole-app review, then for the percentage fix

On November 29, 2026, Carlos asked:

"Is Sevra good now? Check every single use case. Check every single thing about it. Do another thorough review. Check if, with the new model it's using, everything is better. Check if it is reliable now. Do an adversarial code review of every single thing, and do an adversarial review of every single detail and every single use case."

The review was answered in chat and changed no files. One of its findings: a reply that states a percentage fall is refused every time, so the request ends with "Couldn't finish". Asked whether to fix that refusal now, he answered:

"Yes, fix it"

## What this asks for

- The fix to the percentage check, with its check that needs no model.
- A build and an install on this Mac, and the model runs the light testing direction allows, to confirm it ([[sources/notes/2026/11/light-testing-direction]]).
- It does not ask for a push or a release, and it does not cover the review's other findings.

## What changed

The percentage check, recorded in [[records/plans/general-chat-tools]] under "Percentage falls, November 29, 2026".
