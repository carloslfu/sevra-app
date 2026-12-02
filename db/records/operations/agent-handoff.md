---
type: operational
meta-type: operational
id: 01m659x4nd2q89tkpzzsssd7yr
created: 2026-10-30T02:23:30.477380+00:00
updated: 2026-11-30T03:58:04.313956+00:00
summary: 'Where the app stands now: what is built, open owner decisions, known limits and how to work here. Earlier checkpoints are in the handoff history.'
title: Agent handoff
---
# Agent handoff

Where the app stands, for the next agent. This page holds the current state only. Replace a section when it changes instead of adding a dated one; the details of a change belong in its plan or review. The log of earlier checkpoints, October 30 to November 25, 2026, is in [[records/operations/agent-handoff-history]].

## Checkout context

The [[sources/notes/2026/11/durable-agent-checkout-context|owner requires durable checkout context]] in agent instructions and handoff notes. Start by confirming the repository root and current Git status. This app retains its own Git history, remote and public knowledge store even when nested inside another workspace.

If a parent `../AGENTS.md` exists, read its machine-specific checkout and recovery notes before changing local layout, deleting caches or assuming another checkout is redundant. Standalone clones do not require a parent workspace or private repository. Do not copy local paths, private manifests or machine preferences into tracked public files.

Preserve unpublished branches, reflogs, linked worktrees, ignored workbooks, models and build evidence when relocating a checkout. A clean primary tree and synced main branch do not prove that all local state is published. A relocation also does not rebuild or install the app; verify the actual installed executable against the intended packaged build before claiming it is current.

Another agent may be working in the same checkout. Commit only the files your change touched, and leave other uncommitted work alone.

## What Sevra is

A spreadsheet you run by talking to it, with a local model: chat is the input, the workbook keeps the database in typed tables with history and Undo, and spaces (Home and saved views) are the output ([[sources/notes/2026/11/chat-and-spaces-product]]). It is a free source preview for Apple silicon Macs, not a signed or notarized release. The first tagged source preview, `v0.1.0-preview.1`, is a GitHub prerelease with notes and no installer, published November 29, 2026 at commit `142429f` after `scripts/check.sh` passed once. The second, `v0.1.0-preview.2`, was published the same way on November 30 at commit `f97286c1`, where `sevra version` reported `0.1.0-preview.2`. The third, `v0.1.0-preview.3`, followed the same day at commit `26ce24f0` (version `0.1.0-preview.3`, build 3) after `scripts/check.sh` and the packaged app journeys passed once. A DMG still waits for Developer ID and notarization ([[records/plans/macos-installer-and-updates]]).

## What is built, as of November 30, 2026

- **Chat works through seven general tools**, `search`, `read`, `sql`, `run`, `save`, `ask` and `finish`, and nothing else ([[records/plans/general-chat-tools]], "The build so far"). SQL changes tables at once through the recorded write path, with Undo. Scripts run in a sandbox that reaches only the workbook. The prompt header is made at build time and restored when the engine starts.
- **Open choices get defaults.** When a request leaves a name, layout or place open, the model picks one and says so. A request stops when it makes no progress instead of at a step limit.
- **Plain chats.** Each workbook has a list of chats with only their own messages; threads and the main conversation are gone ([[records/plans/simple-chats]]).
- **Saved tools.** A workbook carries its own SQL or script tools, granted per Mac. Tools run by name in chat, from a view's button, as `tools.run` actions in workflows and from automations that follow a saved check.
- **Remove and restore** work for every saved kind, in chat with a confirmation and in the app with a Removed list, which also holds tables removed with `DROP TABLE`. From the command line and MCP they work for everything but an app or an automation.
- **The whole-app review of November 29** and the fix for each of its findings are in [[records/reviews/whole-app-review-fixes-2026-11-29]]: what sql, views, saved tools, automations, import, the app window, the command line and the installer do differently now, and the limits that stay.
- **Chat questions are answered in the composer**, with one-tap buttons for choices, and every box that writes to Sevra has the microphone.
- **The stock ledger is gone.** Stock movements, balances, receiving, stock threshold automations and the supplier-quote guard were removed on November 25 ([[records/reviews/chat-spreadsheet-cleanup-2026-11-25]]). Inventory is ordinary tables and saved tools.
- **The model** is Inkling 2 Mini 4-bit with its DFlash2 draft, since November 28, 2026 ([[records/specs/splash-integration]], "Inkling 2 Mini, November 28"). It replaced Qwen3.6-35B-A3B everywhere; every grammar has it reason first under a budget.
- **The engine** is Splash 1.7.5, since December 2 ([[records/specs/splash-integration]], "Splash 1.7.5, December 2"). As in Splash 1.7.5, the output stream and parser read a tag only where the model wrote its token. Its memory is sized from free memory at each start, between 8 and 20 GiB, and it restarts smaller under memory pressure ([[records/plans/engine-memory-sliding-size]], which replaced the two sizes of [[records/plans/engine-memory-by-free-memory]]).
- **Outside agents** use the tools through `sevra tool` or `sevra mcp`, and learn them from `sevra agent`, which prints the guide built into the CLI with the live tool declarations ([[sources/notes/2026/11/agent-guide-in-the-cli]]). Over MCP a change that empties, removes or mostly rewrites a table waits for `confirmed: true`, and changes are recorded as an AI's. The skill in `skills/sevra` is an optional pointer to the guide.
- Earlier work still in place: Excel import and reconstruction, programmable mini apps, rich visuals and the Native UI Catalog. Their plans are in `db/records/plans/`.

## Open decisions for the owner

- Whether submitting a form from chat keeps its confirmation now that SQL writes directly. The plan keeps it.
- Whether to remove the lower-level CLI commands that the tools now cover. They are listed under `sevra help all`, and tests and scripts use them.

## Decided by the owner on November 30, 2026

From [[sources/notes/2026/11/review-limits-decided]]:

- sql changes up to 10,000 rows a call. He first chose to keep 5,000, then on December 2 asked for whatever was really an issue to be fixed ([[sources/notes/2026/12/fix-what-can-be-fixed]]), and the limit was doubled on measurements. Larger changes go in batches, each with its own undo. The saved-change format is not being redesigned.
- The smallest supported Mac is 16 GB. The README says so, with the note that it is slower and that no real 16 GB Mac has been used.
- The 0.6 GB prepared prompt stays in every build. On Splash 1.7.4 and 1.7.5 it is 0.19 GB.
- The slow Inkling calls are closed as not reproduced. No more runs are owed for them.

## Known limits

The limits the November 29 review left in place are listed with their reasons in [[records/reviews/whole-app-review-fixes-2026-11-29]] under "Limits that stay". The ones a next agent meets first:

- A release claims only the chips its header tests passed on, so far an Apple M5 Pro. The eight header tests passed 8 of 8 on Splash 1.7.4 on December 1, once (`integration/evidence/2026-12-01-splash-1-7-4/`), and 7 of 8 on 1.7.5 on December 2, once (`integration/evidence/2026-12-02-splash-1-7-5/`): `sameAnswers` failed when the run that computed the header worded its answer with an extra percentage and took one more decision; the restored header answered as on 1.7.4.
- There are 36 model jobs: 11 in the light set, 4 failure evals and 21 others. Of the 21, all ran once on Inkling on November 29: the four `defaults.*` jobs passed, 16 of the other 17 passed, and the app job cannot finish through the CLI, where saving an app needs the app's isolated check. On November 30 `build.app` reached that save once the app guide said what the one save call holds, and stopped there as designed. App building end to end runs through `SEVRA_APP_CASES="Stock desk" python3 scripts/check_native_app_authoring.py --live MODELS GUIDANCE ENGINE NEW_DIR`, which now places the prompt header in its check app: Stock desk passed once on Inkling, saved after 6 synthetic checks and edited to version 2 after 9, in 23 minutes. On Splash 1.7.4 on December 1 all 36 ran once and 34 passed: `change.remove_document` asked whether the story or the table was meant instead of calling remove, and `build.app` repeated one script and asked to confirm instead of reaching that save. App building end to end (Stock desk) passed once in 20 min 22 s.
- In the app window on December 1, once each on Inkling with a test workbook. On the preview.3 build with Splash 1.7.3: a request missing values asked for them in the composer and saved the answered row; a choice question showed one button per supplier and the tapped one removed only that row; and chat made the Stock overview view and opened it. The `build.app` request failed there for memory, with the engine started on about 15 GB reclaimable, and showed the raw engine message (`capacity_exhausted`, the model's "refused this request" wording); the plain-words message landed with the Splash 1.7.4 upgrade (3d49b21e). Rerun on a build that also carried that in-progress upgrade, it built Stock counter in 3 min 47 s, saved disabled after 2 synthetic checks; enabled, its button added 1 to the selected part's stock and Undo took it back, while its own status line kept the old figure ("stock: 10"). The host had refreshed the table; the app had copied the value into its status, so the authoring guide now asks for a status that says what the action did (ec7751ae). On December 2, on a clean install of main with Splash 1.7.5 (a0719d3b), `build.app` in the window built Stock tally in 3 min 10 s, saved disabled after 3 synthetic checks; enabled, its button took Hex nuts from 9 to 10 with the status "Added 1 to Hex nuts", and Undo set the table back to 9 with no stale figure on screen. One run, English.
- The light set passed 11 of 11 in each of its two runs on the installed builds of November 30, in the all-jobs run on Splash 1.7.4 on December 1, and on Splash 1.7.5 on December 2. The evidence now keeps each call's timings.
- On Inkling 2 Mini the failure evals passed 3 of 4 on November 30 at commit `f271d8d5`. failure.pto had searched for a table the empty workbook could not hold until three empty searches ended the request, and failure.payroll had sent `min(sum(hours))` until the same error stopped it; both pass now. failure.contract_alert slipped once with a `{new_rows}` placeholder in an alert; the automation guide now says an alert is fixed text, and it then passed once. On Splash 1.7.4 on December 1 they passed 4 of 4, once.
- One call in a batch took 10 to 25 times longer on Inkling once in each of two light-set runs, and in none of the runs since, the December 2 light run on Splash 1.7.5 included. The owner closed it as not reproduced. An engine starting before the last one's memory was back was tested and ruled out: the memory is back before the process ends. The job evidence keeps each engine's size (`requestedMemoryBytes`), each call's timings and the Mac's paging counts during the job (`paging`), so read those when it happens again. A 20 GiB engine leaves about 6 GiB reclaimable on this Mac, so paging is the next thing to check.
- Making the prompt header follows the app's memory rule, so about 12 GiB free or reclaimable is the least it needs. No Mac under 48 GB was used, but this Mac acted as a 24 GB and a 16 GB one (`SEVRA_ACT_AS_MEMORY_GIB`, `SEVRA_ACT_AS_FREE_GIB`, which only lower the readings): the header was made and chat jobs passed at 32K of context on 9 and 10 GiB engines, three to five times slower.
- Undo reaches an earlier change while the rows it touched are unchanged. sql reads tables of up to 100,000 rows in all and changes at most 10,000 rows of a table in one call: one save holds at most 128 MB of captured cells, about 3 KB a changed narrow row, and saving 10,000 rows takes 1 to 1.8 GB of memory for a moment, which is what holds the limit there.
- In sql, `sum`, `total`, `avg`, `round` and arithmetic with `+ - * /` work on numbers as written, so `0.1 + 0.2 = 0.3` holds. SQLite's operators cannot be replaced, so a statement's arithmetic is rewritten into calls of four functions (`Sources/SevraCore/ExactArithmetic.swift`). The rewrite touches only expressions it can read whole and falls back to the statement as written; what it leaves alone, such as an expression on an unquoted column named by an SQL keyword, still gets SQLite's binary arithmetic. A table's computed columns are not rewritten: the workbook's own formula engine computes those.
- An automation whose tool was changed does not run until it is saved again; Home says why. Automations run only while Sevra is the frontmost app.
- A `sevra` installed before November 26, 2026 has no `sevra agent` or `sevra mcp`; install the app again to get them.
- UI and VoiceOver accessibility are not qualified.

## How to work here

- Build, run and the check commands: [[records/operations/build-and-run]]. Installing a build: `bash scripts/install.sh` ([[records/plans/macos-installer-and-updates]]).
- Test lightly, as `AGENTS.md` says: no-model checks for the change, then the light set `python3 scripts/check_chat_jobs.py --output DIR` when chat behavior changed. `scripts/check.sh` runs once on a candidate before a release.
- Interface changes also update the [[records/operations/native-ui-catalog]].
