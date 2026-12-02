---
type: note
id: 01m8wbrkb55vxaj536p3m0kst0
created: 2026-12-02T21:49:54.405696+00:00
updated: 2026-12-02T21:49:54.405696+00:00
summary: Carlos asks for whatever is really an issue to be fixed; the sql row limit goes from 5,000 to 10,000.
told_by: Carlos
---
# Owner asks for whatever is really an issue to be fixed

This continues [[sources/notes/2026/11/review-limits-decided]].

On December 2, 2026, after the agent had reported for several turns that four points of [[records/reviews/whole-app-review-fixes-2026-11-29]] were settled but not fixed, Carlos wrote:

"Fix whatever can be fixed and is really an issue. Think about it deeply and fix it all."

The agent went through the four again:

- **The sql row limit** was a real limit on ordinary work and could be raised without changing how history is saved. It went from 5,000 to 10,000 rows a call, on measurements. This replaces his November 30 choice to keep 5,000.
- **Arithmetic with `+ - * /`** stays binary. The app uses the Mac's own SQLite, whose operators cannot be replaced, and rewriting the model's SQL around every operator would need a full SQL parser to be safe.
- **The slow model calls** did not come back in 58 more model jobs across two engine versions, and the two slow jobs kept no per-call timings, so there is nothing to fix or to read.
- **The 16 GB minimum** cannot be checked without a 16 GB Mac. The README says so.
