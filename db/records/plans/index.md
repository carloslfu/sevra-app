---
type: index
scope: type-folder
folder: records/plans
updated: 2026-11-30T01:44:18.824655Z
---

# records/plans

- [[records/plans/general-chat-tools]] — Seven general chat tools (SQL on a scratch copy, sandboxed code, workbook tools) and a prompt header made at build time. Built, looked at, and updated in the app between two headers.
- [[records/plans/chat-response-time]] — Chat timing, one five-message run on Splash 1.6.1 at a fixed 12 GiB: 96% of reply time is the engine and model calls per message decide it. Per-call figures predate the 1.7 engines.
- [[records/plans/engine-reload-after-memory-pressure]] — After memory pressure releases the engine, Sevra starts it again smaller once pressure has stayed normal for 20 s, only while the owner is in the app, at most once until he uses it.
- [[records/plans/engine-memory-sliding-size]] — The engine takes free memory less 4 GiB, from 8 to 20 GiB, at each start, and restarts larger when the app comes forward with at least 4 GiB more room.
- [[records/plans/engine-memory-by-free-memory]] — The engine's memory is chosen at each start: 22 GiB, the whole model, when a 48 GiB Mac has room for it with 4 GiB to spare, else 12 GiB.
- [[records/plans/splash-1-7-1-upgrade]] — Move the pinned engine from Splash 1.6.1 to 1.7.1: wire protocol 15, tree grammar masks, the tool grammar fix and a new prompt header, within the light testing rules.
- [[records/plans/rich-native-visuals]] — Native chat inputs, images, charts and work views implemented in source. The document records focused evidence and remaining visual and release work.
- [[records/plans/simple-chats]] — Threads, chapters, bookmarks and the main conversation became one plain list of chats per workbook, in format 33 with no conversion. Built, reviewed twice and checked; light set 11 of 11.
- [[records/plans/first-request-latency]] — The first answer waited for the engine and read half the prompt again. Prewarm, one header for every chat turn, and reads by real IDs cut "hi" from 14 s to 3.7 s.
- [[records/plans/inference-context-upgrade]] — Context fixes and Splash 1.6.1 installed. The focused context comparison selects 64K on the 48 GiB test host.
- [[records/plans/excel-business-applications]] — Close realistic Excel business application reconstruction, reliable autonomous generation, and integrated chat/native qualification gaps.
- [[records/plans/single-excel-import]] — Single Excel import and native workflow reconstruction
- [[records/plans/macos-installer-and-updates]] — Plans a standalone Sevra DMG, Sparkle updates through GitHub Releases, the Developer ID transition, and release verification and recovery.
- [[records/plans/native-chat-prompt-routing]] — Superseded by the general chat tools plan. Keeps the description of the current request path and the measured inventory of the 59 chat tools.
- [[records/plans/conversation-follow-up-cache]] — Follow-ups recompute every earlier turn. Plan: append-only history and a replay state at its end, with real-model acceptance.
- [[records/plans/conversation-latency-fix]] — Bounded product conversation, stable prompt vocabulary and provisional answer delivery with measured replay and preserved authority.
- [[records/plans/native-storybook]] — Implemented native catalog: 176 entries across app, Home, mini apps, chat and visuals, isolated fixtures, ten compositions and scoped local acceptance.
- [[records/plans/programmable-native-engine]] — Reviewed architecture and implementation gates for sandboxed JavaScript, reactive native UI, scoped workbook data, packaging and end-to-end verification.
- [[records/plans/home-working-overview]] — Chat-customizable Home with live app views, a useful default, attention and recovery.
- [[records/plans/chat-primary-operation]] — Implement chat as primary operator for workbook and mini-app actions, inputs, review and undo.
- [[records/plans/fresh-excel-batches]] — Two consecutive fresh 10/10 local-model Excel batches pass on frozen da3c472; all ten native interfaces checked, with no reused apps or manual source repairs.
- [[records/plans/automatic-excel-reliability]] — Automatic local-model Excel conversion qualified across 10 generated apps and 89 independent originals, including five held-out states; no manual generated-code repairs.
- [[records/plans/app-engine-adversarial-review]] — Multiple-pass review and fixes verified; explicit coverage and unresolved model-generation reliability
- [[records/plans/excel-application-reconstruction]] — Engine and native reconstruction flow verified; autonomous local-model reliability remains open
- [[records/plans/local-model-native-apps]] — Local model native-app authoring
- [[records/plans/known-limit-closure-2026-11-12]] — Accessibility code closures have passing headless coverage; AI evidence completeness, Excel expansion, background execution and external qualification remain proposed and paused.
