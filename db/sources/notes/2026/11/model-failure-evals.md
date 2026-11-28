---
type: note
id: 01mhqsb6dzxw1n7xh5az1hxjz7
created: 2026-11-28T14:38:10.938026+00:00
updated: 2026-11-28T14:38:10.938026+00:00
summary: 'Carlos asks for the model failure modes saved as evals of the real thing, collected over time to compare models.'
told_by: Carlos
---
# Owner asks for the model failure modes saved as evals

This continues [[sources/notes/2026/11/light-testing-direction]].

On November 28, 2026, after the agent listed how the local model fails (placeholders, fields that do not belong, made-up ids, dropped detail, required columns the request did not fill, missing summaries, numbers no query produced and numbered weekdays) and said the model mostly recovers only when the app refuses with a clear message, Carlos wrote:

"Save all of these failure modes as evals so we know when things fail or not. They should be testing the real thing. If the model fails, we should know. This is the basics. We're going to be collecting these evals of where the model fails so we can check many models."

Earlier in the same conversation he said these are failures of the model itself, not of the app's infrastructure.

## What changed

The failure jobs in `scripts/check_chat_jobs.py`, recorded in [[records/plans/general-chat-tools]].
