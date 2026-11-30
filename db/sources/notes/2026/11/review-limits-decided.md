---
type: note
id: 01m8pdarmp0jh7fszvvptwmk01
created: 2026-11-30T14:21:51.638603+00:00
updated: 2026-11-30T14:21:51.638603+00:00
summary: 'Carlos settles the four limits the November 29 review left open: keep 5,000 rows, 16 GB minimum, keep the header, close the slow calls.'
told_by: Carlos
---
# Owner settles the four limits the review left open

This continues [[sources/notes/2026/11/whole-app-review-and-percentage-fix]] and closes [[records/reviews/whole-app-review-fixes-2026-11-29]].

On November 30, 2026 the agent put four questions to Carlos, each with its measurements. He chose:

- **The 5,000-row limit on a sql change:** "Keep 5,000". Larger changes are done in batches, each with its own undo. The other choices were a 256 MB save with a 20,000-row limit, and recording row history per change instead of per row.
- **The smallest Mac Sevra supports:** "16 GB". The basis is the test Mac acting as a 16 GB one, where two model jobs passed with calls of 8 to 15 seconds instead of about 3. No real 16 GB Mac has been used.
- **The 0.6 GB prepared prompt in every build:** "Keep it".
- **The two slow Inkling calls:** "Close as not reproduced". They were seen once each in the first two light-set runs and in none of the three after. The job evidence keeps paging counts for the next one.

Earlier the same day he wrote "Push them" for the 32 commits of review fixes, and they were pushed.
