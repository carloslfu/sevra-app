---
type: log
---

# Curator log

## [2026-12-01 13:38] update | sevra-app
Moved the native engine to Splash 1.7.4 (protocol 17, six-file header of 193 MB, plain-words capacity errors); check suites, 8/8 header tests, 34/36 model jobs (light set 11/11, failure evals 4/4), live app building, floor and 32K starts passed once

## [2026-12-02 14:48] update | sevra-app
Moved the native engine to Splash 1.7.5 (protocol 17 and header unchanged) and ported its rule that a tag is read only where the model wrote its token; quick and text checks pass, header tests 7/8 (sameAnswers differed on wording), light set 11/11, once each

## [2026-12-02 21:49] fix | sevra-app
sql changes up to 10,000 rows a call: the save limit is 128 MB of captured cells, measured at 1 to 1.8 GB of memory for a moment

## [2026-12-02 22:07] fix | sevra-app
sql arithmetic with + - * / works on the numbers as written, through a guarded rewrite that falls back to the statement as written

## [2026-12-02 22:56] fix | sevra-app
An undone sql call leaves the request's large-change count, so doing it again does not ask; found by the light run after exact arithmetic

