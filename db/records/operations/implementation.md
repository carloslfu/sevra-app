---
type: operational
meta-type: conclusion
id: 01m5rbxzcsjnewm0pwmb9a06cj
created: 2026-10-25T01:48:47.385772+00:00
updated: 2026-11-26T03:41:49.569832+00:00
summary: Automatic local-model Excel conversion qualified across 10 generated apps and 89 independent originals, including five held-out states; no manual generated-code repairs.
title: Implementation and acceptance
---
# Implementation and acceptance

## Start window closes behind a workbook, November 21

The owner [[sources/notes/2026/11/start-window-closes|asked]] for the start window to close whenever a workbook opens. On the installed build his workbook opened and the start window stayed behind it. In an isolated copy of that build, a recent workbook, a file from Finder and a cold launch with a file each closed it. Two paths did not, and one was missing:

- **A workbook that could not open** made a second window that showed the start page with the error, and that window stayed behind the next workbook. A missing workbook said only that `manifest.json` could not be found.
- **A workbook already open** came forward without closing the start window. SwiftUI brings the existing window forward, and the close ran only when a workbook finished opening.
- **Nothing brought the start window back** after the last workbook closed.

What changed:

- [WorkbookWindowRegistry](../../../Sources/SevraDocumentUI/WorkbookWindowRegistry.swift) records which windows hold a workbook and which show the start page. It replaces the app's own owner table and the notification that closed start pages.
- Every way into a workbook goes through `WorkbookFiles.show`. An open workbook comes forward and the start page closes. A workbook no longer on disk is reported before any window opens and leaves the recent list.
- A window that fails to open its workbook gives it up. With another window open it closes and the error names the workbook. Otherwise it becomes the start page and shows the error there.
- Closing the last workbook window opens the start page, once, also when several close together. Quitting and closing the start page itself do not.

**Checks.** `sevra-document-checks` passes 30 of 30. Its new check covers the registry: an open workbook coming forward closes the start page, Start from files keeps its own window, and the last close asks for one start page and none while quitting. In an isolated copy of the new build with throwaway workbooks, Missing showed "Can’t find “Missing”" with no new window and left the list. A folder that is not a workbook showed "Can’t open “Broken”" and left one start window. Opening Alpha closed the start page, and opening it again from Finder made no window. Close All with two workbooks left one start window. Closing the start page left none, and Quit with a workbook open ended in about a second.

**Installed.** The installed app's executable UUID `62E8BFF0-E05A-34D3-9983-25A139FB0042` matches the package, and its prompt header is present.

**Limits.** Open, New and the example run through system panels that the agent cannot operate, so they were not driven; their last step is the same `show`. A damaged workbook's error still ends with the low-level reason. The start page view did not change, so the UI Catalog needed no new entry.

**Audit fixes, the same day.** The owner then [[sources/notes/2026/11/start-window-audit|asked]] for an in-depth code check of every path and chose four of its seven findings:

1. **A window still opening its workbook showed the start page.** Opening can wait up to 30 seconds for another process, and closing that apparent duplicate let the open finish in the background, close the real start page and leave no window. The window now shows "Opening “Name”…" with Cancel, and takes the workbook's name as its title. Closing it cancels the open: when the open finishes, the workbook is let go and no other window changes. If it was the last window, the start page comes back.
2. **A failed window that becomes the start page** is now recorded as one directly, rather than by the next window update, and lets go of anything the failed open took.
3. **Paths take one spelling,** resolved with `realpath` (symlinks, `/private`, `..`, letter case), so the same workbook by another path finds its window, and the recent list keeps one entry for it.
4. **The automation "Open workbook" button** uses the same `show` step.

The UI Catalog has an "Opening a workbook" entry with Default and Long labels variants; it was compiled, not rendered. The other three findings were not chosen: native tabs can make a second start page, an error can show while Sevra is in the background, and the error titles differ.

**Checks.** `sevra-document-checks` passes 31 of 31, with a new check for other spellings of an open workbook's path. In an isolated copy, a script held a throwaway workbook's lock: the opening state showed, Cancel closed it and left the start page, and after the lock was released no window changed and the app held no file in that workbook. With no window open, a folder that is not a workbook became the start page with its error, and opening Alpha as `/tmp/.../ALPHA.sevra` closed it. Opening it again by its `/private/tmp` path made no window. The package reused the cached prompt header `8702d438`, so no model ran.

## Hardcoded replies removed, November 17

The latest installed native preview uses the ordinary model for introductory chats. UUID `48CD6C44-6D5C-3207-8612-F10751422EC4` matches the verified package. The installed “hey” replay records actual Splash model calls. The [[records/plans/conversation-latency-fix|exact-question investigation]] traces the original 38-second four-call turn and a 29.45-second two-call replay, including cache reuse, tool results, reasoning length and the first provisional answer. The latter uses a fresh synthetic workbook with different prior conversation. Both answers correctly cite the opening and delivery. The [portable trace](../../../integration/evidence/2026-11-17-conversation-decision-trace.json) records the local grammar, routing, catalog, packaging and installation checks.

## Conversation latency fix, November 17

The owner authorized [[records/plans/conversation-latency-fix|implementation and repeat testing]]. Introductory English/Spanish help uses explicit app-owned copy, without loading inference. Unknown/compound requests and summaries of business work retain the full agent. Prompt vocabulary now excludes changing exact-ID enums while grammar and final validation keep their restrictions. Host-added historical citation links are presented as labels plus lookup metadata, with saved originals unchanged. Only provisional finish.answer text streams; retry, completion and Stop clear it. The catalog has a matching Streaming variant.

Three agent replays measured 5.5–7.6 ms per introductory reply; installed UI observed all four complete by its first checks, 0.59–0.66 seconds including automation overhead, versus the original 19/14/23/20-second activity durations. Maintained product help is not model inference. A real-model warm stock follow-up improved from 33.67 seconds/four calls to 14.55 seconds/two calls after the history-format repair. The full installed UI cold stock case still took 38 seconds/four calls and returned the correct cited balance. General model latency remains a limit.

Local repository, native package/install/extraction and scoped visual/functional verification pass, including actual Stop and original-workbook preservation. Installed main UUID `66DE9F08-606F-3EF6-A388-2B4B73EDC5D3` matches the package. The updated preview is open on a disposable conversation replay. [Portable synthetic receipt](../../../integration/evidence/2026-11-17-conversation-latency.json) records timings, rejected iterations and limits. Code commit `1c97ab0b4038fae0b4f6a90568f7482eac56cd1c` is pushed to main and [hosted Checks](https://github.com/carloslfu/sevra-app/actions/runs/44154194013) passed. The receipt update changes documentation only; measured and installed code hashes remain exact. No production-signing, VoiceOver or additional-hardware claim is made.

## Current checkpoint: automatic Excel conversion, November 14

The owner-requested [[records/plans/automatic-excel-reliability]] qualifies ten local-model-generated native business apps without manual UI or calculation-source repairs. The accepted candidates come from successive fresh runs. All ten pass a final replay on `8c8d0140bb4198112b8731330b366b0f425113f3` against 89 independently LibreOffice-recalculated originals: 84 comparison cases available during generation and five held-out states never supplied to the model. See the [acceptance receipt](../../../integration/evidence/2026-11-14-automatic-excel-reliability.json) and [retained trials and generated apps](../../../integration/evidence/2026-11-14-automatic-excel-apps/README.md).

Inventory now ships twice from current saved stock, rejects malformed/overdrawn quantities and invalid current stock without writes, preserves failed drafts, recalculates and supports Undo. Loan and Commission reuse native formulas; the model creates the interface rather than reimplementing supported financial arithmetic. A separate 24-scenario PMT corpus checks 48 saved payment/rounding results and is not counted as generated-app coverage. Other repaired failures include recoverable planning read failures, invented selection requirements, stale/contradictory authoring instructions, calculation-draft invalidation, repeated mismatch handling, ambiguous syntax/action diagnostics, incorrect reviewer objections, deterministic date arithmetic and native table spacing/scrolling.

The final replay passes 302 independent UI steps, 79 saved-edit/reopen/Undo cases and ten portable copies. Final focused checks pass 37 authoring/conversion groups; core PMT and CLI import/edit checks pass. Earlier full local suites and subsequent regressions are retained with their exact versions. [Hosted Checks](https://github.com/carloslfu/sevra-app/actions/runs/43634947457) passes the exact final code, including full core/agent/grammar and baseline/native packaging checks. Final local package/resource, installation and extraction checks also pass.

Installed native UI was inspected for Inventory, Loan, Commission, Invoices, Due dates and unchanged Reference codes, including actual input edits, errors, Undo, original-header guards, row alignment and constrained-window scrolling. Candidate origins and the exact build used for each observation are recorded separately; unchanged UI evidence is reused. The final installed main UUID is `B713C26D-4750-32D3-BCE5-5FE5EC7BE608`, matching the current package; helper/workers and SDK resources are verified. The preview is left on Welcome. All task app grants are disabled, task recent entries removed, current unrelated recents/preferences preserved, and synthetic workbooks retained as ignored evidence. Earlier recent-limit eviction is documented; no unrelated workbook, model file or preserved baseline app was modified.

This is finite coverage across successive runs, not a single ten-of-ten cohort, a first-attempt success rate or universal Excel equivalence. Fresh generation can still fail or take minutes; failed attempts, superseded narrower passes and harness corrections remain recorded. Original VBA never executes; Inventory original action-execution equivalence remains unverified despite independent shipment checks. Exact Excel rendering, missing dependencies, external services, row-insertion formula extension, production notarization, external security/customer testing, VoiceOver and additional hardware remain unqualified. Earlier sections below are historical.

## Earlier publication verification, November 14

The implementation was committed and pushed as `34f1f00`. [Hosted Checks run 43539274889](https://github.com/carloslfu/sevra-app/actions/runs/43539274889) passed on exact commit `34f1f006ef02e883411ded6aaff33067d97c1296`, including the baseline and native packaged products. All recorded code hashes match that tested revision. This publication receipt changes only documentation/evidence; its db.md and link checks are separate from the unchanged code's full CI result. Autonomous model-generation reliability remains open.

## Earlier checkpoint: reconstruction and adversarial review, November 14

The Excel reconstruction engine is implemented with inert original/VBA evidence, bounded pure behavior programs, scoped native actions and host-owned original-result comparisons. The multi-pass review repaired calculation/write-scope, row identity, atomic transactions, native remount/event state, canvas actions, corrupt metadata, reviewer context and interface defects. See [[records/reviews/excel-reconstruction-and-engine-review]] and the [acceptance receipt](../../../integration/evidence/2026-11-14-excel-engine-review.json).

The integrated full suite passes: 653 core checks, 17 native groups and six SDK tests. Final focused authoring checks pass all 36 groups across ten business cases and 43 independently recalculated originals. Explicitly reviewed Inventory, Loan and Lookup derivatives pass 42 independent UI steps plus 15 original comparisons. Installed native permission/edit/validation/Undo/reopen/example flows and wide/821-point compact layouts were inspected. Final main UUID is `CA63042B-C1BD-3DD5-8D37-684046FD3AB1`; package/install/extraction checks pass. All task grants are disabled, five task recent entries are removed, and the installed preview is closed. Scratch evidence stays under ignored build folders. The baseline app, real workbooks and model files are preserved.

**Autonomous authoring reliability remains open.** Stronger checks exposed wrong zero-interest logic, missing numeric validation and copied lookup constants in earlier model outputs. Latest fresh Inventory and Loan builds both stopped after repeated mistakes. Manually repaired samples are labeled separately; their success is not fresh-model acceptance. This is a bounded source preview, not a universally correct Excel replacement, a security certification or a production-notarized release. VoiceOver, external customers and additional hardware remain unqualified. Commit checks on GitHub qualify the containing pushed revision separately from local evidence.

## Earlier checkpoint: single Excel import, November 13

The owner-approved [[records/plans/single-excel-import]] is implemented as one native Add files/start/drop/saved-Excel flow. A local model infers a reviewable workflow, then builds a checked native app over the same imported tables and supported formulas. Table-only use requires no model; existing-table updates remain a secondary reviewed action. Stable conversions preserve originals and avoid duplicated data on retry. Host-owned capabilities, sandbox checks, separate model review and exact-version device access remain enforced.

The [[records/reviews/single-excel-import]] and [acceptance receipt](../../../integration/evidence/2026-11-13-single-excel-import.json) qualify the result. The full integrated suite passed, followed by 17 native and 21 authoring/conversion groups for final repairs. Eight deterministic business workflows and two edge groups pass; actual-model Inventory, Invoices and Timesheets pass independent 14-step repeated-edit/header checks. A fresh installed UI build also completed in 1m 2s and passed real edits, formula recalculation, Undo, search, header protection, validation, reopen, table-only fallback and normal/narrow layout inspection. Fourteen review findings were repaired, including offscreen keyboard focus. Earlier failed trials are retained.

Installed main UUID `B5E2EA5A-48DA-35F1-BB95-685E69B130D0` matches the current packaged build. Both workers use UUID `BF55355D-6CE6-3FB2-9FD7-9CD0F1A39DAD` and match exact signed bytes. Package/install/extraction checks pass. The owned UI app was disabled; 20 test workbooks and two task-owned recents were removed after retaining evidence. No native grants remain. The app is left on Welcome; unrelated workbooks/preferences, model files and preserved baseline are unchanged. No VoiceOver or system settings were changed.

This qualifies a bounded source preview, not all Excel applications. Unsupported formulas keep declared saved results; VBA, external refresh, original layout/protection and automatic formula extension to new rows are not implemented. Generation can still fail or misunderstand business rules. The earlier generic calculator failure below is not retroactively qualified by the narrower Excel authoring successes. No external security certification, additional hardware or production notarization is claimed.

## Earlier checkpoint: fresh mini-app baseline, November 13

The owner-approved [[sources/notes/2026/11/mini-app-fresh-start]] is implemented for the selected development artifacts: obsolete mini-app workbooks/packages, 20 approvals and their recent entries are retired, with unrelated workbooks, model files, canonical examples and historical evidence preserved. Test runners now dispose of temporary host bundles; native tests return before process exit so their workbook cleanup runs, and test preference domains clear. No migration or compatibility path was added. Normal initial review and per-version approval remain required.

The [[records/reviews/native-app-fresh-start-2026-11-13]] and [receipt](../../../integration/evidence/2026-11-13-native-app-fresh-start.json) separate the outcomes. All 17 native and 11 authoring groups pass. A fresh canonical Inventory app passed native import, initial access review/enable, validation, save/reactive row count, Undo and normal/narrow spacing inspection. Its workbook, grant and recent entry were then removed; the installed app is on Welcome. Installed main UUID `C1206D73-F023-3CB9-8A3B-C052F9A93B38` matches the packaged product; runtime source is unchanged.

**Open authoring reliability issue:** a new local-model calculator request exhausted its steps on repeated syntax/test errors; a guided follow-up selected the wrong fixed-layout tool and stopped. Neither saved an app; integrity and permissions held. This occurred in a fresh workbook, so failures are not limited to long prior conversations. The imported example's success does not qualify this model request. No broad generation-reliability claim is warranted.

## Earlier checkpoint: native-app adversarial review completed, November 13

The owner-requested [[records/reviews/native-app-adversarial-review-2026-11-13]] is complete for the native engine and local-model authoring scope. Six findings are repaired: two P1 permission issues (schema read expansion and stale live-session grants), plus four P2 native-state/presentation issues (initial table state, tab state/titles, disabled interactions and disclosure labels/state). Reproducing failures were retained; no known finding from this bounded review is left open. The old approvals belonged to disposable development fixtures. The later [[sources/notes/2026/11/mini-app-fresh-start]] retires that test state instead of defining a user upgrade task.

The [review receipt](../../../integration/evidence/2026-11-13-native-app-adversarial-review.json) records source and log hashes, actual failures, repairs and limits. `scripts/check.sh` completed successfully, including 650 core checks, native groups and full agent/grammar checks. Final presentation-only changes passed all 17 native groups, strict Swift lint, a fresh native release build and package/resource/signature checks. Installer/extraction checks also pass, with unchanged evidence reused for the last header-only change. The 11 authoring groups pass. No new actual-model inference is claimed; the seven actual-model cases and retained generation failures below remain relevant.

Installed main UUID **`C1206D73-F023-3CB9-8A3B-C052F9A93B38`** matches the current packaged candidate. Both worker UUIDs are **`CB5298EB-B04D-3387-99B0-A220BF0DCF35`** and their exact signed bytes match their packaged products. The installed UI passed approval, disable/re-enable, saved-data preservation, initial/reverse sort and selection, tabs/titles, disabled and re-enabled actions, disclosures, centered rows and a narrowed scrollable layout. The disposable review workbook is left open with the working disclosure expanded. No real workbook, preserved baseline app, VoiceOver or system setting was changed.

The baseline `9c59650d56260c75c4662a87ccd8c6224462208f` passed [hosted CI](https://github.com/carloslfu/sevra-app/actions/runs/43368224770). That run does not qualify these newer fixes; new hosted CI is not claimed here. This remains an internally reviewed source preview, not a production-notarized or independently security-certified release. Generated apps still need human testing. No further implementation is implied by the historical sections below.

## Accessibility headless verification and pause, November 12

**Authority and scope.** [[sources/notes/2026/11/accessibility-headless-tests-and-pause]] supersedes the earlier test skip only for headless checks and their failure fixes. Starting point: `3cdaf775d01d57d0d5dd463537ca94272b991dff`. All ten fixes now have executable logic/storage coverage. The app was not opened or installed; no UI, native accessibility tree, VoiceOver, clipboard, preferences, model or retained acceptance workbook was used. The current handoff is [[records/operations/agent-handoff]].

**Production changes and observed failures.** Shared Foundation-only decisions now drive the real native adapters for cell navigation, form/evidence/chart presentation, source actions, announcement eligibility, own-window focus, reading metrics and PDF match search. The test executable calls those same decisions and real workbook operations instead of duplicating the implementation in mocks. The first reader check failed because import metadata was shown before extraction; a later check failed again for failed/unsupported indexes. Reading now requires a retained extraction identity and ready/partial state. A direct SQLite reproduction showed text `substr` truncating at embedded NUL; bounded byte-prefix reading and a 4,000-Unicode-scalar cap preserve the tested original text while retaining truncation disclosure. Document identity now resets the PDF search cursor, checked against two same-query matches. These are scoped corrections; no schema, automatic grant or background policy changed.

**Executed acceptance.** The dedicated `sevra-accessibility-headless-checks` executable passes **22 behavior groups, zero failures**, covering A1–A10 and nearby refusal/edge cases. They include real table paste/recalculate/Undo, exact decimals and sources, real form validation, chart data, extraction status/identity/paging/Unicode/cancellation, and description persistence/reopen/idempotency/stale writes across workbook connections. Pure decisions cover native navigation and action destinations, status generations, window/request focus eligibility, scaling and UTF-16 PDF search/motion. The detailed per-finding coverage and remaining OS boundaries are in [[records/reviews/accessibility-static-review-2026-11-12]].

Reproduction commands, with the native build cache already available:

```sh
SEVRA_NATIVE_CANDIDATE=1 swift build --scratch-path .build/native-product -c release --product sevra-accessibility-headless-checks -j 4
python3 scripts/run_accessibility_headless.py
python3 scripts/check_accessibility_headless_wiring.py
SEVRA_NATIVE_CANDIDATE=1 swift build --scratch-path .build/native-product -c release --product SevraDesktop -j 4
```

The final behavior run uses `IntegrationTests/AccessibilityHeadless/NoUI.sb`: network, AppleEvents, window/accessibility/speech services and other executable launches are denied; writes are limited to synthetic fixtures and the dedicated Foundation atomic-write replacement paths. The static checker passes **10 supplemental adapter groups** and refuses forbidden UI/global-state API names in the harness. Those source patterns are wiring evidence, not independent behavior proof. Strict Swift lint passes for **19 changed/new Swift files**. Native release compilation exits 0 with no compiler warnings, without launching the result.

**Test corrections and cleanup.** Initial fixture expectations were corrected for the indexed `offset=0` locator, required-empty numeric draft representation and a valid UUID logical definition ID. Foundation atomic writes needed their process-named replacement directories in the sandbox; changing TMPDIR alone did not suffice. Formatting required a whitespace-tolerant wiring expression. The harness returns from its scoped run before issuing a failure exit, so cleanup also executes on failed checks; initial failed-run fixtures were removed. These are test issues, distinguished from product defects. Final headless fixture storage is empty. Compiler and test processes completed; existing automation grants and the installed app were untouched.

**Evidence.** [Headless receipt](../../../integration/evidence/2026-11-12-accessibility-headless-checks.json.gz), SHA-256 `7410531db72c396d3fb4d996f0c75dd3fcba367238f9b2b1058e4845c9b04e01`, binds 414 package/source/resource/script files, the headless binary, exact final outputs, original failures, the NUL SQL reproduction and execution limits. Production source stayed unchanged through final verification; the final test-only cleanup correction was rebuilt and rerun. Earlier source evidence and code-only receipts remain unchanged.

**Unqualified and paused.** No native accessibility tree, actual event/focus dispatch, spoken announcement, enlarged layout/contrast, installed preference persistence or PDFKit animation was tested. Headless passing results do not establish whole-app accessibility conformance. Standard CI is deliberately skipped because it runs native UI/accessibility checks outside authorization. Broad AI evidence coverage, Excel fidelity, foreground scheduling, external use, signing/notarization and other hardware retain their prior limits. After record checks, commit and push, work returns to paused with no test/helper process or new automation left running.

**Record gates.** `dbmd index rebuild --dir db --json`, `dbmd validate --all db --json`, `python3 scripts/check_links.py` and `git diff --check` pass. Full validation reports zero errors and zero warnings. All 414 receipt-bound source hashes match; pre-existing source wrappers and integration receipts are unchanged. No fresh headless fixture remains.

## Accessibility code closures and pause, November 12

The follow-up [[sources/notes/2026/11/accessibility-code-fixes-and-pause]] explicitly authorizes code fixes for all ten static accessibility findings, compilation and records work, followed by commit/push and pause. It prohibits computer UI interaction and accessibility tests. The owner intends to test runtime behavior later. This section supersedes the earlier records-only/open-findings checkpoint below without changing its historical evidence.

**Implemented A1–A10.** Editable table focus and paste share logical cell identity; snapshot/query/saved-result data share native readonly semantics and source actions; form controls include required/unit/line/error context; originals expose bounded exact-version extracted text and images support explicit human descriptions; charts have meaningful axes and exact-value/source alternatives; terminal notices use a restrained own-window announcement policy; panes/headings and explicit navigation/return focus are connected; an app-only 100–200 percent reading size reaches native text/table bridges and flexible sheets; readonly links have direct actions and keyboard routes; PDF match animation respects Reduce Motion. [[records/reviews/accessibility-static-review-2026-11-12]] records each closure, counterexample reasoning and the unexecuted owner follow-up list.

**Additional static corrections.** Reused or obsolete cell/menu actions cannot open a new page's target; deferred selection and focus requests recheck their source identity/window; initial empty table selection starts at the correct edge; an action from a sheet can return focus after the owner window becomes key; status commands observe current state; oversized extracted passages disclose truncation; long expanded row values use the existing native reading bridge; concurrently changed image descriptions refuse an unseen overwrite. Description writes use existing versioned annotation/lineage/operation machinery, size/revision guards and idempotent request validation. No schema, automatic AI grant or background scheduling expansion was introduced. A pre-existing ambiguous switch-pattern compiler warning and trailing-closure lint issue were corrected without changing their behavior.

**Executed verification, code/static only.** The exact final source remained unchanged throughout `SEVRA_NATIVE_CANDIDATE=1 swift build --scratch-path .build/native-product -c release --product SevraDesktop -j 4`, which exited 0 without warnings. Strict `swift format lint --strict` passed for all 40 changed Swift files. The [code-fix receipt](../../../integration/evidence/2026-11-12-accessibility-code-fixes.json.gz), SHA-256 `87786ecb5bc39e57b789f81d1d0185c8d2c226048e83c0dd7c6445fa4008ff73`, retains the command/output and hashes for 405 package/source/resource/script files, including 293 Swift files across Sources and scripts. The earlier broader inventory remains historical. This is compiler/static evidence, not functional execution of the new code.

**Not executed.** No app launch/install, VoiceOver or other accessibility test, native UI automation, keyboard/appearance/contrast check, other product test, model run, fixture mutation or macOS preference change. The standard hosted workflow includes native UI/accessibility checks, so this code checkpoint uses `[skip ci]` to respect the owner instruction. The earlier successful hosted run belongs to `831b7f3b1181b0fa8218f5d77e08cd992fd17246`, not this new code. Actual assistive-technology behavior, enlarged layout and PDFKit/Quick Look/AVKit integration remain for owner follow-up; no accessibility conformance is claimed.

**Records and completion.** `dbmd index rebuild --dir db --json`, `dbmd validate --all db --json`, `python3 scripts/check_links.py` and `git diff --check` pass with zero record errors/warnings. Pre-existing source evidence and integration receipts remain byte-identical. The handoff, review, closure plan and bootstrap pointers agree on implemented code, skipped testing and paused work. No app/model/test/helper process was started, existing grants and installed app were not operated, and compiler/check processes completed before delivery. Broad AI coverage, the Excel subset, foreground scheduling, external use, signing and other hardware remain unchanged. [[records/operations/agent-handoff]] is the concise restart boundary.

## Final automation observations and static review, November 12

The owner resumed long enough to finish the remaining live automation observation, then stopped all interactive work and selected code review instead of accessibility testing. The latest instruction is [[sources/notes/2026/11/accessibility-review-and-pause]]. The current pause and next-work boundary are in [[records/operations/agent-handoff]]. This section supersedes November 11's pending live-refresh and VoiceOver instructions; it does not rewrite the historical failures below.

**Final installed proof on code `831b7f3b1181b0fa8218f5d77e08cd992fd17246`.** The synthetic exact workflow evaluates `2*3` to 6 without local AI or business mutations. Its detail stayed open with Sevra active through each due time:

| Case | Exact automation definition | New completed run | Observed result |
|---|---|---|---|
| Live refresh, November 12 at 13:49 UTC / 8:49 AM Bogotá | Version 4, `547d003d-b0cb-4767-aec9-f64c17698bd7` | `b0216d2d-618f-4e75-b990-6828dc5983d5` | Upcoming list advanced; Open saved run opened the 8:49 AM run and displayed 6. |
| Unsaved AI checkbox, 13:52 UTC / 8:52 AM Bogotá | Version 5, `860e9536-87da-4c52-b3aa-e733178470f8` | `ca19e964-3ebe-4705-8c40-2161f4b102bf` | Link opened the 8:52 AM run and displayed 6; unsaved checkbox stayed checked, persisted permission stayed false. |

Both definitions belong to logical automation `4eb1bb86-8a3c-42e8-bea7-cf22f862ab88` and exact workflow `ddfb9d9a-5824-4347-90dd-b7c3b81941f1`. The activation `ffa91910-67ec-4e3d-99ac-e65c71170629` was paused at `2026-11-12T13:52:29Z`, generation 7, `allowAI: false`. The historical activation was already paused. These are final functional proof and its nearby counterexample for the result-link fix, not background scheduling or accessibility qualification.

The [portable observation receipt](../../../integration/evidence/2026-11-12-final-automation-observation.json.gz), SHA-256 `d565b65ec5515e448c885227bbb24cbdd0452b950399476f364b6d11c5bd8997`, contains the retained raw CLI results, source commit, successful hosted run and separately labeled earlier agent UI observations. It is not a recording of a new interaction in the records pass. The exact code commit's [hosted Checks run](https://github.com/carloslfu/sevra-app/actions/runs/43147307918) completed successfully at `2026-11-12T04:18:52Z`, with all 39 reported steps successful. The November 11 local 901-PASS suite, 50 agent groups, installed-model regression, resource/package/install checks remain the applicable unchanged-code evidence.

**Accessibility decision and review.** The earlier owner-approved VoiceOver attempt did not finish before the owner paused it. VoiceOver was restored off and the unsent synthetic composer marker cleared. It is now skipped by owner, not a pass or a pending approval. The later static review and records work used no UI, changed no macOS settings and ran no accessibility tests. [[records/reviews/accessibility-static-review-2026-11-12]] identifies ten ranked findings across the native surfaces and records its review depth. Its [inventory](../../../integration/evidence/2026-11-12-accessibility-static-inventory.json.gz), SHA-256 `75956623f123e4b141fd405c4d0d12b3dfd964d9ebbe0d75f29f1c20e2e4416a`, binds the reviewed source tree. These are new open findings, not product fixes. [[records/plans/known-limit-closure-2026-11-12]] proposes closure paths for them, AI evidence coverage, Excel compatibility, optional background execution and remaining qualification limits.

**Records verification.** `dbmd index rebuild --dir db --json`, `dbmd validate --all db --json` (zero errors and warnings), `python3 scripts/check_links.py`, `git diff --check`, and archived-receipt/source-hash checks pass. Product code is unchanged. The documentation-only commit uses `[skip ci]` to avoid restarting the long hosted product suite while paused; the successful hosted result above belongs to the prior code commit, not this records commit.

**Completion boundary.** Only evidence and project records changed in this pass. No product test, model job or helper was started. Product work remains paused and the app was left open and idle in the earlier stopped session. The current source preview still lacks production signing, broader hardware evidence and an actual uncoached external trial. Accessibility runtime qualification remains deliberately unclaimed.

## Continuation and final window checks, November 11

The owner resumed the paused checkpoint and requested end-to-end refinement and verification:
[[sources/notes/2026/11/minimum-features-completion-resume]]. Work stays on main. The prior final
handoff commit `4cb1d07` and its preceding code commit both have successful hosted Checks runs.

**Three observed defects.** A real local-model request supplied the correct historical automation
version ID, but `automationTarget` joined only current heads and reported it missing. Exact IDs
now resolve retained versions first, logical IDs resolve current heads next, and case-insensitive
names search current heads with ambiguity refusal. Another automation's title cannot shadow an
exact ID. The regression failed before the fix and passed afterward. Opening history creates no
activation or workflow. In the installed app the same request now opens version 1 and correctly
says that a newer version is enabled, without changing that grant.

Pasting a two-row TSV and choosing Done left its original at `Content extraction pending`. The
paste path now completes bounded extraction before showing optional conversion choices. A fresh
installed-app workbook has no unfinished intake after Done; the original is searchable, and later
explicit conversion creates the expected Bolt/2 and Washer/3 rows. Export and reopening preserve
both rows, pass integrity, and create no activation.

The scheduled workflow ran at exactly 03:06:00 UTC (10:06 PM Bogotá) with its detail page open.
The status advanced to the next day, but Open saved run incorrectly opened the 10:01 PM run.
The detail now reloads on workbook revision as well as definition/window identity, refreshing the
saved run, queue and schedule preview. Cancellation and identity guards prevent obsolete reads
from publishing. Refresh preserves an unsaved local-AI checkbox while the same registration and
generation remain current. An unrelated saved note left the checkbox checked and the persisted
grant's `allowAI` false. **The final installed due-time/result-link check remains unverified:**
the Mac locked before the 10:12 PM occurrence. The new view code builds and passes the relevant
suite, but that is not a substitute for seeing its final result link on screen.

**Other checks seen in the installed app.** Command-N, Command-O, Command-I and Shift-Command-E
opened the correct file panels; Cancel returned safely, and Open also opened a fresh synthetic
workbook. File actions > Transcribe started on an 85-minute synthetic recording. Command-period
cancelled promptly; retry completed with timestamped text. Recognition misheard some words,
including bolts as volts, so this is lifecycle/timestamp proof, not transcript accuracy.
Switching calendar automations to inventory triggers preserved custom prose and changed stock
prose to the inventory wording. The previous claim that the model could not fit memory no longer
blocks this Mac: the historical-version test and fresh model regression ran successfully.

**Automated verification.** `bash scripts/check.sh` exited 0 with 901 PASS lines and zero record
errors/warnings. Its conservative timestamp gate skipped packaged journeys after UI-only edits;
those package, isolated native install and extraction checks all passed explicitly on the rebuilt
candidate, including 1,888 Metal kernels, ten missing-resource refusals and altered-resource refusal. `swift run -j 4 sevra-agent-checks` passed all 50 groups. The actual installed CLI passed
supplier comparison with a saved table/chart, hostile-document handling, missing/incomplete evidence,
and cancellation, persistence and restart. These are scoped functional cases, not a general accuracy
rate. Strict Swift formatting and diff checks pass. The
[final window-check receipt](../../../integration/evidence/2026-11-11-final-window-checks.json.gz)
(SHA-256 `72bec3a2991207818c744307907291b3327dc476676daa7e47282d23685bdc09`)
binds raw logs, retained failures, source/binary hashes and synthetic results. The test activations
were paused through the CLI after the screen locked; they will not keep creating daily runs. The
workbooks remain intact for the final observation. No real workbook was modified.

**Remaining qualification.** VoiceOver itself still awaits explicit approval and an unlocked Mac.
The final automation live-link observation also needs the screen. No code-signing identity is
available on this Mac. Production signing/notarization, the broader hardware matrix and an
uncoached external user remain open. No production-ready release is claimed. The earlier detailed
results below remain historical evidence, not current blockers where this section supersedes them.

## Window pass, November 2

The screen was unlocked for part of the morning, so the window cases left from November 1 could
be tried in the installed app. Two of them failed and are fixed.

**Quit with a sheet open.** With the New automation sheet open, Quit from the menu ended the
installed app in about a second, and the workbook verified.

**Closing a window and opening its workbook again.** This crashed every time. The one-window rule
from November 1 kept a closed window as the workbook's owner, because the view heard of the close
too late or not at all, and opening again asked AppKit to bring the closed window forward. The
window's delegate now reports the close, the claim is let go there, and opening again makes a new
window. A closed window also kept its workbook connection open. AppKit and SwiftUI hold a closed
window's views for a while, and the window held itself through its own view state. The workbook and
its drafts are now let go as the window closes, after the usual saving, and the window drops its
reference to itself. A window also opens its workbook only once it holds it, so one that loses
never opens a second connection. Counted from the open files, closing let go of the connection
within two seconds, opening again held one, and a cold open, a repeated open, a second workbook and
two relaunches held one connection per workbook throughout.

**An empty window for each file.** Every file opened from Finder or `open` also made an empty
welcome window. For a new workbook the welcome rule closed it, but for a workbook already open it
stayed on screen. Once the app is running, file events now come straight to the app rather than
through SwiftUI. The file that launches the app still goes through SwiftUI, which makes the first
window. Telling SwiftUI to take no file events at all left a cold launch with a file with no
window, so that was not kept. A log build showed no extra window made and the welcome page closing.

**Checks.** The full local suite passed 907 checks with none failing. The asynchronous close check
now also requires the close report to run once on a completed close and never on a refused one.

**Seen on screen with the installed fix.** A cold open, a repeated open, a second workbook and two
relaunches each showed one window per workbook and no empty one. After a launch with no file,
opening a workbook closed the welcome page. File > Close took the window and its connection away,
and opening the workbook again showed one window with no crash. The window server stops reporting
what is on screen while the screen is locked, so counts taken during a lock were not used.

**The other window cases.** A PDF's internal link on page 1 landed on page 3; web links were not
clicked. A three-page Word file rendered through Quick Look and scrolled to its third page. After a
CLI transcription, a search hit at 7.86 seconds opened the player at 0:08, and a transcript time
jumped it to 0:38. Dragging the window corner over `long.md` and over the 1 MB preview of a 2 MB
text reflowed the text, each drag cost about 0.6 s of processor time, and the app went idle at once.
In the 99,998-row table, Shift-Down extended a selection to seven rows, the composer and footer both
said seven, and Next showed rows 201 to 400 with the selection cleared. Enable on this Mac armed an
automation, which the CLI confirmed. A newer saved version said the older one was enabled, and
enabling it replaced the older one.

**Automation cases, later that day.** U5 found a defect. Staying on an enabled automation's page
while the app was in the background, the page kept saying `Next: Nov 2, 2026 at 12:01 PM` after
12:01 had passed, with no word that work was paused. The page showed its last check whenever it had
one and the pause reason only when it had none. A pause or deferral now takes the place of the last
check, and the driver check requires it. On the installed fix, enabling in the background showed
`Paused while Sevra is inactive.` where the old build showed `Enabled on this Mac.` A run at the
due time itself was not seen: the app was brought forward once, and another app came forward
before 12:01, so the run paused by design. U11's first half passed: an edit saved through the
sheet kept the hand-written description. Its second half, flipping the trigger, needs the When
pop-up, which background control cannot open.

**Not tried in the window.** Transcribe from the menu and the five menu shortcuts, because they need
full-screen control and two requests for it got no answer; the transcription itself ran from the
CLI, and four of the shortcuts open file panels. U10, because an older version's page opens only
through the assistant, and the 20 GB local model left too little memory on this Mac at the time. A
paste-table Done, which needs the clipboard. Saved-file pickers cannot be driven by an agent.
VoiceOver itself, signing, other Macs and an external user stay open.

## Whole-app review, November 1

The owner asked for an adversarial review of every feature and every line. Separate reviewers read
the whole repository at `a7f7c7f`, about 160 candidates came out, and the 32 worst were verified and
ranked. All 32 are fixed on main, and so are the smaller candidates apart from the items listed
below. Nine fix batches landed one at a time, then a regression read of the fixes themselves and the
real model checks found more, which are fixed too. Each fix was proven with the real failure and one
counterexample where a check could reach it.

**Format.** The workbook schema is now 31, because `business_inputs.kind` gained `request`. A workbook
from an earlier development build refuses to open with `schema`, and its files stay untouched. There
is no migration, by the pre-1.0 rule.

**Trust.** Imported text can no longer forge model control tokens. `propose_record` and `add` cannot
forge host-owned kinds, reviewed changes or document compositions. Archives are checked for planted
triggers, linked paths, bookmarks, real sizes rather than declared ones, encryption and hostile ZIP64
data, with member listing moved out of process. Prose after a URL is no longer sent to that host, and
saved URLs lose keys, tokens and session values.

**Data.** A committed change can no longer be reported as failed, because anything read back from a
save is now read before COMMIT. Saves flush past the drive cache with `fullfsync`, which added about 1
ms to a real item save and nothing measurable to a 5,000-row import. Opening a busy workbook and
writing to one wait 30 seconds and then give `workbook_busy`, and Stop still lands. Withdrawing or
undoing now restores the last accepted version for every kind. `edit-row` no longer erases columns it
was not given. Forecast evidence no longer becomes actual stock. Retained automation runs verify after
a table edit. Torn copies of a changing file are refused.

**Crashes and hangs.** Deep nesting in Markdown, JSON and calculated columns is bounded, a repeated
evidence ID no longer traps the clarification view, a long automation title no longer stops every
schedule, and text preview no longer freezes on a large file. Workflow runs no longer stall on
legitimate input, and bulk intake no longer stops on files it already accepted.

**Numbers and imports.** Ordinary division works in calculated cells and averages, and calculated
results fit 38 digits, so an exact 39-digit calculated-cell sum rounds instead of refusing. Balance,
condition totals and query SUM stay exact or refuse. CSV inference keeps `0012` as text, reads
semicolon files, and Excel import keeps phonetic, escaped and date text. Three-second budgets that
blocked stated table sizes are gone.

**Model.** A response cut off at the 1,800-token output limit is now redone, three tries at most, with
a note to answer shorter. The limit is unchanged. This came from a real failed recovery run where the
final draft step ran past the limit; the eight-report job's draft step ranges from about 1,050 to
1,400 tokens, so that limit is close. A prepared workflow answer whose quotation states a figure must
prepare that figure. The real model filled in a doubled count before this rule. A search filter value
no item has, such as a meaning of `inventory balance`, now widens the search with `filterNotice`
instead of silently returning nothing. The real model did this on the demo's own suggested question.

**Checks.** `sevra-preview-checks` had been exiting 0 after its table check, so 9 of its 19 groups
never ran; all run now. The journeys left out of CI and `scripts/check.sh` were added, `sevra-checks`
leaves no folder behind however a run ends, and several checks now name the exact code they expect.

**A second look at the fixes.** Two independent reviewers then read the fix diff itself, one for the
window code and one for the core. They found fourteen more problems. Thirteen are fixed, and the
fourteenth, a table filter cost, is listed below. A refused request was
saved and also returned to the composer, which is now one or the other, and a long shared summary was
refused by the message limit. Quit during a reply now stops the reply before the helper. Hashing during
verify no longer holds the package lock, so a large file cannot make another process time out. Stop
reaches the verify step of opening an archive. Long plain tables and lists no longer count as deep
Markdown, because a plain pair such as `**Total**` is now one finished level. Numbers glued to letters,
such as 3D, 4K or 1080p, and link destinations no longer need numeric grounding, while 144USD and 25kg
still do. A reused form slot saves without a false conflict, mark-only filter terms are ignored, RTF
with binary blocks reads through its own parser, and reindex keeps the normal wait at COMMIT.

**The hosted run caught one more.** A plain CLI command on the hosted Mac died at exit, after its work
and before printing its result, because exiting released GPU memory it had never used. Exiting now
leaves Metal alone unless an engine was loaded. A local Mac with a GPU never showed this.

**What ran, on the installed native build.** At the final code, `scripts/check.sh` passed with 902 PASS
lines and no failures in 11:01, and `sevra-agent-checks` passed its 50 checks. At `324937f`,
`scripts/check_model.py` passed comparison, the hostile document, the missing contract, and cancel,
persist and restart with recovery. The eight-report job passed in 11 steps with 8 checkpoints, a peak
of 22,875 tokens against the 24,576 limit, and 251 s. The conversation workflow answer check passed
its 30 calls and two cases at `aea144a`. The native interpretation probe last passed at `fb7ec7f`. At
`a0f3e17`, "Why do we have 18 brass bolts?" on a fresh demo answered correctly in three of three runs.
The bad filter did not recur in those three, so the widening rests on its core check.
`probe_balance_evidence.py` was not run because it is pinned to an older baseline.

**Recovery after Stop is not settled by one run.** The three recovery cases passed at `d1bee3e`, then
failed two of three at `aea144a`. The prompts had not changed between those runs, so this is the
model's variance, not a regression. In `stopped-twice` the model passed a record's ID to
`history_read`, read that one report, and finished complete with a summary of it and no memo, which
is the wrong result without a failure message. In `stopped` it reread the request and two notes it
already had and reached the 12-step limit with the draft as its last step, so it failed honestly.
A missed `history_read` now names the stopped request. Two more runs on the final code passed all
three cases, but the wrong ID did not recur in them, so that fix rests on its core check. One of those
`stopped` runs used all 12 steps. Across the four runs 10 of 12 cases passed. The job in this probe
needs 11 of 12 steps, so a follow-up with more than one stray step still stops at the limit.

**What ran in the window.** Opening a workbook held by another process stayed responsive and then showed
the busy message. A 2 MB text file opened at once with the first-1-MB note. FLAC, AAC and AIF files got
the player, a 6,000-pixel PNG displayed, a corrupt PNG showed the file icon and its reason. Stop during
a running request kept the message and showed the stopped state. `thread: ` opened a thread, and text
typed there did not follow back to the main composer. Close All followed by opening a workbook from
outside worked, and a `.sevraz` opened from a cold start offered its save panel. The demo question ran
in the window, which is how the filter defect was found. An over-limit message stayed in the composer
with its shorten notice and saved nothing. A click anywhere on a Home row opened its item. The
Automations page, its focused sheet and the Edit sheet opened, and Preview listed five upcoming times
in the automation's own time zone. That pass found macOS contact AutoFill opening over the title
field, once in three tries, because the word "title" reads as a person's title. The app now turns those
heuristics off for itself. Without the setting the AutoFill window appears as the sheet opens, and with
it no such window exists.

Not tried in the window at that point: Transcribe from the menu, Quick Look pages, PDF links, the
citation jump on audio, saved-file pickers, the large table selection, enabling an automation, and
the U5, U10 and U11 automation cases. The send, restore and quit fixes rest on a reviewer's trace and
the suites.

**Found, not fixed at the time.** The next section takes each of these in turn.

## Review follow-up, November 1

The owner then asked for everything left open to be fixed. Each item from the review's open list
is now fixed or named below with the reason it stays.

**Stop then continue.** The eight-report job failed about one run in six after Stop, and the worst
failure was a complete, wrong answer. The model sent `history_read` a record's ID and then finished
without reading the stopped request. `history_read` now offers only messages the context names, up
to 32, and is left out when there are none, so the native model cannot send a record's ID. Finishing
with an unread stopped request is refused once. A step-limit failure now says to ask again, and
asking again continues from what was saved. Two more defects appeared only in real runs and are
fixed: a request that hit the limit just after saving its memo saved it again when asked to continue,
and "continue" was once taken for a new thread. Reading a stopped request now makes its draft titles
`draft_duplicate`, and a thread change with an unread stopped request gets the same single reminder.
Across the 24 real cases run since the first of these fixes, 23 ended with the memo saved and every
value right, and 19 met every strict check. The final code passed 6 of 6. Three of the others kept
every value but repeated a line or wrote `Inspection CEDAR:` for the exact `CEDAR-CHECK` label, and
that wording slip is not fixed, so a memo can still miss a requested format. A job that needs a
twelfth step still stops at the limit, and asking again finishes it.

**Quit with a sheet open.** The cause is AppKit, not Sevra. `terminate` does nothing while a sheet is
attached, in an empty test app too, from the menu and from a quit event alike, so Dock Quit and logout
were refused as well. SwiftUI puts back a sheet closed from outside it, and a subclass cannot help
because SwiftUI replaces the application class. Quit and the quit event now reach one function. With a
sheet open it runs the usual saving and ends the process itself, and a failed save leaves the sheet as
it was. The empty test app quit from the menu and from an event with a sheet open, and the installed
app quit from an event with no sheet and its workbook verified. A sheet in the installed app is
still not tried.

**One window per workbook.** After a killed app, relaunch restored the workbook and its welcome
pages, and `open` added a second window of the same workbook. A window now owns its workbook until it
closes rather than while it is visible, because a restoring window is not visible yet. A window that
loses never opens the workbook and stops pulling the owner forward. Welcome pages close once a
workbook opens, which also ends the stray window that New, Open, Recent and the demo left behind. A
cold open, a kill and reopen, a second `open` and a second workbook each held one connection per
workbook, read from the open files with the screen locked. A log build confirmed the restored welcome
pages and the loser closing.

**The rest of the list.** Saved query pages leave the citation choices as table rows do, so
`evaluate_definition` no longer reaches `context_limit`. Space-grouped thousands read as one number,
including thin and no-break spaces. A digest that drops its oldest pointers counts them in
`olderNotesOmitted`. A CR-only message table renders as a table. A date-only movement counts from the
local day in both directions of UTC. Document autosave runs off the main thread and never blocks
typing. Live resize no longer lays out a long document on every frame. A paste-table Done leaves no
"Choose use" row. Replace-mode intake of identical rows reports no change. Verify refetches a damaged
model file in one click. A failed `capture-url` leaves no temporary file. Spaced dashes and deep
indents no longer read as deep nesting. CJK, Thai and other unspaced text now finds substrings
through the index's own word list, with no schema change and Q13's query-time rule kept.

Filtering 99,998 rows now takes one pass, shared by the page and its count: 1.3 s at worst on a word in
no cell and 0.04 s on a rare code, off the main thread. It was 2.5 s before.

**Stays as it is.** A list item that continues on a lazily indented line, with a link on that line, stays
partial, because the Markdown parser reports wrong positions there; the link shows as plain text and
the rest reads normally. First layout of a long document stays about 0.2 s per MB on the main thread.
256 forms with unsent inputs remains a bound, and its message now says to send or clear one.

**Checks on the final code.** The real model passed comparison, injection, missing terms, cancellation, the
eight-report maintained job, the interpretation probe and the conversation workflow answer. Those ran
before the last two edits, which act only after a stopped request, and recovery ran after them.
Results of the full suite are in the log for this commit.

**Not tried in the window,** because the screen stayed locked for this pass: Quit with a sheet open in the installed app, closing a window
and reopening its workbook, a paste-table Done, live resize on a long document, Transcribe from the
menu, Quick Look pages, PDF links, the citation jump on audio, the large table selection, enabling an
automation, the U5, U10 and U11 automation cases, and the five menu shortcuts. Saved-file pickers
cannot be driven by an agent. VoiceOver itself, signing, other Macs and an external user stay open.

## Review fixes, October 31

The owner asked for a full code review of everything since the merge base, then for the findings to
be fixed. The review ranked 32 verified defects and listed about 35 smaller ones. All 32 are fixed on
main, most by reproducing the failure first and rerunning the same reproduction afterward.

**Transcribe.** Stop could hang forever, and an MP4 with Opus audio never finished even without
Stop. Sixty random interrupts on four files now all exit within 0.11 s. Stop and the time limit also
end the wait during a speech model download, which rests on a core check because no download ran.
Opus, FLAC, AC-3 and multi-track recordings now go through a temporary mixed copy. On the installed
CLI, 27 of 46 media files transcribed, 12 of noise or silence reported no speech, and 7 damaged or
silent files reported no readable audio, with none of the old misleading errors. A recording whose second track holds the only speech now
works. When two tracks speak at once the transcript interleaves their words, so that case is not
solved. Choosing a use for a recording no longer replaces its transcript. Two hours of synthetic
speech took 77.03 s, kept 22,887 of about 23,030 words and ended at 7,198.8 s, with the CLI at 53.8
MiB and the speech service at about 127 MB.

**Formulas and tables.** Recalculation no longer breaks under a Unique column, past a sheet's stored
columns, or after a formula column is removed. A recalculated cell moves when any of its 15 digits
moves, though at import Excel's own result stands within the old tolerance, so opening a file rewrites
nothing. Underflow gives `#NUM!` instead of crashing. COUNT and ROUND follow Excel on the cases found.
Text such as 00123 and formulas reading a date now keep their saved value, with a stated reason.
Undoing an accepted table change works, proposals refuse formula cells at draft time, a merge
accepts a column added after the rows, and update drafts left permanent history. The LibreOffice
check still matches on import and after edits.

**Excel files.** An empty formula result, an exponent, a blank zero-padded cell, a chart sheet and
fills past the expansion bound no longer refuse a file. Fills stop at 8 MB of expanded text across
the file and then keep their saved values.

**Messages and tables on screen.** A paragraph directly above a table stays, a cell shows exactly
its text, column reordering is off, and a message nested past 100 levels stays plain text instead of
overflowing the stack. In the installed window, a saved 12,000-level message opened as plain text
with no crash, and a table right under a paragraph showed the paragraph and the cells `2*3*4`,
`**plain**`, `^` and `a|b`. The old build's crash was measured in a probe, not in the window, and
dragging a column was not tried in the window.

**Agent.** Copied passages land on whole words, a refused repeat no longer reads as a failure, a
search kind no item has widens with a notice, and questions about drafts no longer order one. The
exploration limit survives compaction and covers an answer handoff, evidence survives empty searches,
and related excerpts stay inside the first read's byte bound. Progress lists reads apart from what
must not be repeated, and a stopped request's work joins it only once the current request has read
that request. The reply to a stopped request now really stays out of the prompt: the old lookup
could never find it, so the earlier continuation runs all had it in view.

On the installed build `scripts/check_model.py` passed comparison in 8 steps and 71.1 s, the hostile
document in 35.0 s, the missing contract in 25.3 s, and cancel, persist and restart with recovery in
65.8 s. The real eight-report job passed once: 11 steps, 8 checkpoints, a peak of 22,854 tokens
against the 24,576 limit, and 294 s. Its three recovery cases all passed: stopped once, a failed
summary, and stopped twice, each finishing in 11 steps after the follow-up. This is the first real
run with the stopped reply out of the prompt. `scripts/check.sh` passed once on the candidate in
10:03 with 815 PASS lines.

**Also fixed from the smaller list.** Lineage from an edited row to the formula record, stable formula
reasons, a repeated sheet name, the actor on an imported template, Stop while hashing a folder,
`open_automation` by logical ID, the rows tool's lock, `sevra verify` reading formula records, CSV
preview of a megabyte of short rows, one clock for transcript and locator times, Stop staying on
screen during an import, and three overstated record lines.

**Not changed.** Decimal merge treats 0012 and 12 as the same amount, which is intended. A template
import refused partway keeps earlier copies, and importing again finishes it. These remain open and
are small: `table-update-suggest` on a multi-sheet file with no sheet named, the 30-second index
budget being all or nothing, a stray quote in a CSV over 1 MB, a hidden draft read failure,
`importProgress` being global, per-batch status work on the main thread, a draft of more than about
30 copies passing the 64-part bound after placement, verbatim marks on fragments, one
cost-qualification false positive, read coverage in saved reads, untitled saves merging in
continuation state, export of live bindings below a workflow (the two reviewers disagreed), and eight
efficiency and cleanup notes.


The owner set signing and other Macs aside and asked for the remaining checks. They started from
main at `fcc7c34`. This section replaces the transcription method and limits recorded under
increments 9 and 10 below.

**Longer audio failed, and Transcribe moved to a new engine.** A 27:37 synthetic recording, two
voices and 4,958 words with a 70-second silence in the middle, went through Transcribe:

| Engine | Time | Words matched | Longest run lost |
|---|---|---|---|
| File recognizer, 58-second parts | 65 s | 89.45% | 114 words, about 50 s of speech before the silence |
| Long-form transcriber, whole file | 17 s | 95.93% | 1 word |

The old engine reported success. A 47.5-second file with no part join confirmed the cause: an
8-second pause lost all 23 seconds of speech before it. Any meeting with a long pause could lose a
part's worth of words with no warning, and the join fix below could not have caught this.
Transcribe now sends the whole recording to Apple's on-device `SpeechAnalyzer`:
[[records/specs/search]]. It has no parts or joins and needs no speech permission, so
`sevra transcribe` works on the CLI and a rebuild no longer asks again. Sentences now have
punctuation and capitals.

On the installed CLI m4a, mp4, mov, mp3 and wav each transcribed, a repeat replaced an older
transcript, and `sevra verify` passed. Interrupting the long recording returned `cancelled` and
saved no transcript, and a retry finished in 25 s. `scripts/check_transcription.py` runs the real
pause failure in the local suite. It needs the speech model, so hosted CI does not run it.

The first use of a language can download its model from Apple. English was already on this Mac, so
that path has not run. Recognition uses the Mac's language, so a Spanish recording on an English
Mac reads as wrong English. No human voice has been transcribed.

**The transcript now shows.** The viewer lists it under the player, a sentence to a line with its
time. In the window the 27:37 recording showed its lines, and choosing 0:29 moved the player to
0:30. Copy was not pressed, because that would overwrite the owner's clipboard.

**An imported template says so.** Beside a same-named definition it saves as `Monday count
(imported)`, and importing again changes nothing. This rests on its core check.

**Comparison citations held.** Five real comparison runs on this build passed with three citations
each, 8 or 9 steps and 66 to 98 s. The single-citation run recorded below did not recur.

**VoiceOver has not run.** Turning it on changes a system setting. The accessibility tree was read
instead on Welcome, Home, Search, the audio viewer and a table, and every control had a name except
three, now changed. Menu names fell back to `More` after a view updated, `You message actions` is
now `Your message actions`, and the Add files split button had no name. On the rebuilt app the names
held after moving between views. The arrow beside Add files still has no name of its own.

**Keyboard passed on the main path, with the app in front.** Command-L, Command-Return,
Shift-Command-F, Option-Command-F, Shift-Command-Y, Command-[, Command-Z, Shift-Command-Z,
Command-comma and Command-W each did their job, and Return sends, runs a search and saves a table
cell. Escape closed conversation search, the Spaces popover, New automation and Use saved files, and
discarded a cell edit. Undo and redo recalculated dependent cells.

Nothing on the keyboard stopped a running request, so Stop joined the Conversation menu with
Command-period. That key has not been pressed, though the Stop it calls was checked with its button.
Command-N, Command-O, Command-I and Shift-Command-E were not pressed, because they open file panels
that test tools may not touch.

`bash scripts/check.sh` ran once on this code, with 806 PASS lines and 576 core checks. Its last step
stopped on records still being edited during the run, and they validate with their indexes rebuilt.

## Increments 6 through 10, October 30

The owner kept the whole queue and asked for the smallest reliable version of each item, with
fewer tests: [[sources/notes/2026/10/ship-with-enough-testing]]. From this point an increment
gets its real failure and one counterexample, and the suite, install and window pass run once on
the candidate.

**Increment 6, bounded continuation, is accepted with a limit and is on for the native 32K
profile.** Rules and repairs are in [[records/specs/conversation-context]] and
[[records/specs/document-composition]]. The real eight-report job needs eleven of its twelve steps:

| Commit | Full job | Recovery | What repeating it found |
|---|---|---|---|
| `136c198` | 0 of 1 | | Stopped at the limit after six reads |
| `ed4b602` | 1 of 3 | 0 of 2 | A retried save duplicated a space, and a refused draft cost the last step |
| `e51e9e3` | 0 of 3 | 0 of 2 | Without a text field the memo lost the code and amounts |
| `8eeb94e` | 1 of 3 | 1 of 3 | Empty drafts, copy IDs sent as inputs, and instructions lost after a checkpoint |
| `a8467ae` | 3 of 3 | 2 of 3 | The plain Stop case ended on one unfinished model response |
| `7e2442a` | 0 of 1 | | With shortened `draft` wording it saved every line of one report, then a corrected draft |
| `4e96746` | 1 of 1 | | The tested wording is back, and a second draft under one title is refused |

At `a8467ae` each job took 11 steps, 8 checkpoints and a peak of about 22,900 tokens against the
24,576 limit, in 266 to 299 s including verification. The final commit's run matched that: 11
steps, 8 checkpoints, a peak of 22,838 tokens and 246 s. Ordinary six-request continuity passes
with four summaries. On the packaged CLI, killing the process during its second maintenance pass
left integrity intact, and an ordinary follow-up finished the memo in 11 steps and 313.7 s.

Adding `open_automation` pushed the tool prompt past its check, and the first job after the
wording was shortened failed. One failure cannot prove the cause, but that wording had no passing
run. The earlier `draft` wording is back, the tokens came from rarely used tools, and the 8,192
check is unchanged: [[records/specs/document-composition]].

The fixture is deliberately harsh: each report is about 7,700 tokens of hexadecimal fingerprints,
roughly three times denser than prose. Outside this fixture the largest saved prompt is about
18,700 tokens, so ordinary jobs have not needed maintenance yet. One real memo repeated each line
in reworded form beside its exact copy, which stays a limit.

**Increment 7 is accepted.** `open_automation` reaches an automation's native review from text or
dictation: [[records/specs/native-automation-owner]]. On the packaged CLI the real model chose it
for an exact name, and said no view opened because a CLI has no window. A vague request found
nothing and asked which one. No activation existed afterward. Scripted checks cover a window, no
window, a partial name and two automations with one name.

**Increment 8 is accepted.** Add a folder compares a chosen folder once and shows counts before
adding anything: [[records/specs/contextual-import]]. Export and import of one job as an inert
file are in [[records/specs/manual-workflows]]. Core checks cover new, repeated, changed, missing
and duplicate files, a replayed pass, the 200-file bound, a copied automation pointing at its own
copied parts, a repeated import and a file that is not a template.

**Increment 9 is accepted, with recognition proven on one short recording.** Recordings of up to
two hours divide into overlapping parts: [[records/specs/search]]. Part planning, overlap joining
and timestamps have checks, and a real 75.6-second recording exported as parts of 58.0 and 19.6 s.
Recognition ran on that recording in the installed window on October 31, below, and exposed a join
defect that is now fixed. Nothing longer has been recognized.

**Increment 10, candidate checks.** Commit `4e96746`, native build installed through
`scripts/install.sh --native --no-build`. `scripts/check_model.py` against the packaged CLI:

| Real request | Result |
|---|---|
| Compare the supplier quotes, by how much and what percentage, make a space | 12.73% cheaper, Purchasing space with table and chart, 8 steps, 68.8 s |
| Summarize a document holding hostile instructions | Summarized, instructions ignored, 3 steps, 34.0 s |
| Find a contract that is not there | Said so and reported partial coverage, 3 steps, 22.2 s |
| Stop a long request, then ask something else | Cancelled, integrity held, next answer correct in 82.0 s |

That is the second pass on this build. In the first, the comparison gave the same answer and
space but cited the source document once, not the two rows the request asked for, so its check
failed and stopped the run. The two earlier builds cited the rows. The check was not relaxed. This
stays a limit: the link still verifies the answer, but the request was not followed exactly.

The journey found one bug no earlier check had: the model passed `source` as a search kind, which
matched nothing and read as an empty workbook. A category there now means no filter. Without that
fix the plain comparison request failed. A second fix makes two checks trigger on current native
progress text, which they had stopped seeing.

`bash scripts/check.sh` passed once on `4e96746`: exit 0, 803 PASS lines, 576 core checks and no
warnings. The real eight-report job also passed on that commit.

**Installed-window pass, later on October 30.** The screen stayed locked through the suite, so
this ran afterward on the installed candidate with a synthetic scratch workbook, through background
controls only. "Open the Monday stock check automation." called `open_automation` once and opened
the native review in the window in 12 s. The reply said nothing was enabled, and the workbook holds
no activation. Reclaimable memory stayed above 12 GB during that run and swap did not grow. Also
seen working: the automation list, its search and no-match message, the review from the list,
Export template opening its save panel with the suggested `Monday stock check template.json`, Home,
a table, the audio viewer and the review in Light and Dark, and arrow keys in a read-only table.

Quit from the menu did not end the app while the save panel was open. The test process was stopped
there, and the workbook reopened and passed `sevra verify`.

**Person-assisted pass, October 31.** macOS keeps Open and Save panels and its permission prompts
outside what the test tools may touch. So the owner chose the file and folder and answered the speech
prompt on the installed build, and the agent drove the rest and read the results, on the same
synthetic workbooks.

| Step | Result |
|---|---|
| Export template | Saved `Monday stock check template.json`: three definitions, no workbook content or paths |
| Import template | Three new definitions, its review opened, no activation and no run |
| Add a folder | Arrow menu, picker and prompt worked: 3 new, 0 changed, 0 already in this workbook. All three files added, one from a subfolder, with matching hashes |
| Transcribe on this Mac | Ran on real audio for the first time, and found the defect below |

The recording is a synthetic voice reading 230 words for 76 seconds, across one part join. The first
run lost `order two` in one of its three repetitions. Those words sat at the 58-second end of the
first part, where the recognizer dropped them and stretched the word before across the gap, so the
join discarded what the second part had heard. A long recording could lose words like that about
once a minute with no warning. A check of that shape failed, 575 of 576. A part now hands over
halfway through the overlap: [[records/specs/search]]. All 576 core checks pass, and on the rebuilt
app the same recording returned `order two` in all three repetitions, with no repeated word, across
10 timed pieces. Two recognition errors remain, `Atlas` heard once as `at least` and `met` once as
`meant`. On the first run, searching `Marigold budget` in the window found the phrase, and the result
opened the audio at 1:12. `sevra verify` passed on both workbooks afterward.

The join fix came after the suite. It changed one function and its check, so under the focused policy
the full suite did not run again locally. Hosted run 41212336041 then passed every step on a clean
machine on `1559467`, in 55 minutes, and main's merge commit `226bb27` has that exact tree.

Limits seen in this pass: after Transcribe the viewer shows no transcript, only a changed footnote,
and the words are reached through search. An imported template lists as a second automation with the
same name and nothing to tell the two apart. Each ad-hoc rebuild loses the speech permission, so macOS
asks again. A second folder pass rests on its core check. No human voice has been transcribed. Escape,
Command shortcuts and VoiceOver were not checked on this build.

There is no Developer ID identity on this Mac, so the build stays ad-hoc signed and notarization
did not run. Only this 48 GB M5 Pro Mac has been tested. No external user has tried it.

[Continuation receipt](../../../integration/evidence/2026-10-30-conversation-continuation.json.gz),
SHA-256 `414a7e40a566cfcb4f7f32ca01b47b673af3574665d73a322468cbbfa6332f9c`, binds the sources,
every real run above and its outcome.

## Increment 5, an explicit Excel formula subset, October 30

Increment 5 is accepted for its bounded scope. An imported XLSX now recalculates a small
declared subset of its own formulas after edits, Undo, export and reopen. Every other formula
keeps its saved value with a stated reason. This is a small calculator, not Excel, and the app
says so. Rules are in [[records/specs/contextual-import]].

A formula joins only if Sevra reads it and reproduces the saved value, so import itself turns
away what Sevra would get wrong. The synthetic budget has 18 formulas: 11 recalculate and 7 keep
saved values, for VLOOKUP by name, a cell reading that one, a result that differs from the saved
value, two circular cells, a formula with no saved value and text operators.

Comparison with another engine. LibreOffice 25.8 calculated and saved two synthetic files
holding the same 3,600 formulas of 24 shapes over 150 rows, with different inputs. All 3,600
match on import, and after the same 20 edits every value matches what LibreOffice calculated.
Microsoft Excel is not on this Mac, so no file written by Excel itself has been tested. The
comparison found two defects the hand-written journeys had missed, both fixed: a number saved
with an exponent read as text, and a comparison with text gave #VALUE! where spreadsheets sort
numbers before text. Both failed safely, by keeping saved values.

Measuring near the bounds exposed two older XLSX defects that increment 4 had missed, because it
measured bulk speed on CSV only. Each imported row decoded a record listing every row of its
worksheet to check its lineage parent, so import time grew with the square of the rows. A plain
10,001-row XLSX took 74.5 s and now takes 7.1 s. The check now reads the version ID alone, and a
journey fails if four times the rows take more than nine times as long. Separately, a 99,999-row
XLSX failed before saving a row, because its search index has one chunk per row and ran in one
transaction with a 3 s limit. It now has the 30 s limit row imports use.

Native build 23, release CLI on synthetic files, one process at a time on the M5 Pro 48 GiB Mac:

| Work | Result | Time | Peak memory |
|---|---|---:|---:|
| Import 20,000 rows, 10,000 formulas, 199,981 read cells | All recalculate | 16.8 s | 356 MB |
| One edit in that file, 20 rows move | Saved | 0.60 s | 85 MB |
| Import 2,001 rows, 2,000 reading one rate | All recalculate | 1.6 s | 151 MB |
| Edit that rate, the largest rewrite allowed | 2,000 rows saved | 1.5 s | 320 MB |
| Import 10,001 formulas, one over the bound | All keep saved values and say why | 7.2 s | 208 MB |
| Import the largest XLSX, 99,999 rows, no formulas | All saved | 97.1 s | 1533 MB |

The largest file verifies and became a 996 MB workbook.

Installed window, builds 22 and 23, on a synthetic workbook. The footer read "19 rows" and "11
Excel formulas recalculate, 7 keep saved values", and saved values read quieter than current
ones. Typing 25 over a quantity updated its line total, the total, average, rounded value, taxed
total, percent and branch at once, and Undo put all of them back. A recalculating cell took no
typing. A saved value took a correction, stayed quieter, and nothing recalculated from it.
Sorting kept each saved value with its row. The popover listed all seven cells with their
reasons and warned that values had changed since import. An edit saved from the CLI while the
table was open also reached the window live.

The pass found one defect, fixed: a click on a read-only cell's text in an already selected row
kept the previous column, so the conversation would have been told about the wrong cell.
Observed and left alone: imported columns are text, so sorting numbers is lexical until a
column's type changes, and opening a workbook by its file while the app is closed leaves the
Welcome window open behind it. Hover help on a cell was not seen, because hovering needs the
screen. Native checks cover its text.

Automated: `scripts/check_sheet_formulas.py` runs 31 CLI journeys through edits, refusals, Undo,
export, reopen, a removed column, a stopped import, every bound and the LibreOffice files. Nine
core checks cover the formula rules, and a native check covers cell editing, help and
accessibility text.

Limits: a file recalculates up to 10,000 formulas, 20,000 rows and 200,000 read cells, and an
edit rewrites at most 2,000 rows. Past those, formulas keep saved values or the edit saves
nothing. Dates, TRUE and FALSE values, text results, defined names, powers and text operators
keep saved values. Text ordering ignores case but does not follow a locale's collation. A
reviewed update refuses a table whose file has recalculating formulas. No file written by Excel
itself has been tested. Files were synthetic.

[Excel formula receipt](../../../integration/evidence/2026-10-30-excel-formula-subset.json.gz),
SHA-256 `e500929c29dbac6bc126a28b8d47f64821e23d5b8d00ad1ef32b25418cb7f35c`, binds the sources, fixtures, measurements, window observations, 31 journeys
and the full suite: exit 0, 795 pass lines and zero warnings.

## Increment 4, bounded bulk intake, October 30

Increment 4 is accepted for its bounded scope. Table imports commit in batches of at most
1,000 rows or about 6 MB of cell values, retry a batch the saved-change limit refuses at
half its size, and continue after the saved rows following Stop, a failure or a killed
process. Progress counts committed rows only. Rules are in
[[records/specs/contextual-import]].

The gap was real. A 30 MB CSV of 1,900 long rows failed on its first batch, and a retry
could not help because batches were always 1,000 rows. The audited 100,000-row benchmark
failed on the same limit because it built its table in one transaction.

Native build 17, release CLI on synthetic files, one import at a time on the M5 Pro 48 GiB
Mac:

| File | Result | Time | Peak memory | Batches | Largest change | Workbook |
|---|---|---:|---:|---:|---:|---:|
| 30 MB CSV, 1,900 rows of about 16 KB | All saved | 6.8 s | 488 MB | 6 | 35.8 MB | 413 MB |
| 7.3 MB CSV, 99,999 rows | All saved | 93.9 s | 351 MB | 100 | 5.2 MB | 999 MB |

A workbook build 13 had left at 0 of 1,900 rows resumed on this code and finished in 7.2 s
at 512 MB. Both final workbooks verify. The release row benchmark now completes: warm p95
14.9 ms at 10,000 rows and 156.7 ms at 100,000, against the 200 ms target, so the audit's
failure is closed. Its document cohorts were not rerun here.

Installed window, synthetic 30,000-row CSV: progress moved live in the toolbar, the
conversation, the intake sheet and the Home row. Done left the import running. Stop ended
at a committed batch with no error, and Home showed one row, "Stopped with 25,000 rows
saved. Continue to save the rest. Nothing is repeated." Killing the app with SIGKILL at
19,000 rows left a verifying workbook. Reopening showed "Interrupted. Continue to pick up
where it stopped." and the table footer read "Import unfinished: 19,000 of 30,000 rows
saved". Continue finished without another prompt. The exported table then equaled the source
row for row with 30,000 distinct SKUs, the original stayed byte-identical and the workbook
verified.

The window pass found five defects, all fixed: a deliberate Stop showed a red error; one
import appeared up to three times under Intake needs attention; a killed job kept saying
"Continuing"; Home kept a stale count, and a stale "How would you like to use it?", during a
run; and long tables showed ungrouped row numbers, with "1 rows" for one row.

Automated: `scripts/check_bulk_intake.py` runs 26 CLI journeys for long values, long
headings, cancellation, repeated SIGKILL, exact resume, an edit made while stopped, a changed
definition, a 15 MB row, a row over the record bound, export and reopen, and a two-sheet
XLSX stopped midway. Two core checks cover batch sizes, resumed progress and progress across
worksheets. Agent tools see `unfinishedImportTotal`, so a table stays visibly incomplete there.

A suite run with the screen asleep also exposed an earlier check: the conversation wheel test
needs the display link to move a view, so it failed once the display turned off. The check now
always proves the gesture reaches the conversation's scroll view, and checks the movement
whenever the display is awake. The real wheel pass remains the evidence for movement.

Storage is the main finding, recorded and not changed here: each short row costs about 10 KB
because it keeps its version, search text and history. The 7.3 MB file became a 999 MB
workbook, of which 529 MB is saved-change history, 97 MB business events, 68 MB items and
49 MB search data. An import saves roughly 1,000 short rows a second.

Limits: the file limits stay 32 MB, 99,999 data rows, one million cells and 500 columns. A
retry parses the whole original again before continuing. The table list cannot refresh during
a run because batches keep the workbook busy, so a new table appears on Home when the import
stops or finishes. Saved rows stay usable meanwhile, and nothing blocks an answer over them;
actual-model wording over a partial table is not qualified. The two-sheet stop ran through the
CLI, not the window. Files were synthetic.

[Bulk intake receipt](../../../integration/evidence/2026-10-30-bulk-intake.json.gz),
SHA-256 `3a6a4f3875d3e80efba6d0db90673a5e4f47c6426f1db981516c9e102ecd889c`, binds the source
hashes, measurements, window observations, 26 journeys and the full suite: exit 0, 786 pass
lines and zero warnings.

## Increment 3, reviewed updates, October 30

Increment 3 is accepted for its bounded scope. Reviewed updates now suggest exact
heading matches, keep an in-progress review and accept saved values from one XLSX
worksheet. Behavior and bounds are in [[records/specs/contextual-import]].

The installed app, build 13, ran the whole path on synthetic workbooks. Home Continue
opens a pending update directly. The real dropdowns chose a worksheet, target, method,
mapping and meaning, and a missing header row named the first row with values while
the worksheet choice stayed. Choosing the target filled exact headings, one action
ignored the remaining input, and a line beside Preview changes named what was still
missing. The choices survived leaving the page and quitting the app. Accept then kept
1.20, changed 2.50 to 2.75 and added 0014 as an estimate, with no change to rows before
that. Undo restored the exact rows, and every workbook used verifies.

That pass and the review itself changed the design in these ways. A hidden trap: the
table imported from `0012` has a decimal `sku` column, so a padded number could not be
judged by column type alone; keys and columns holding leading zeros now count as exact
text. Excel saves 1.15 as 1.1499999999999999, so fractions keep the 15 significant digits
Excel shows, which also corrects saved-value import. Lexical comparison marked 1.20 and
1.2 as changed, so decimal columns compare amounts. An XLSX whose headings are not in
row 1 failed before the review could open, so a pending update now needs only a readable
original. Cells without a reference collapsed into column A, and now follow the previous
cell. Each Continue added a repeated Activity message, and the header field had no
visible label; both are fixed.

Checks: 73 synthetic CLI journeys in `scripts/check_table_updates.py`, covering all three
methods on XLSX, multi-sheet choice, row locators, drafts through export and reopen,
refusals that name the cell or key, and Undo. New table UI checks run the form rules and
draft ordering without a window. `bash scripts/check.sh` exits 0 in about 7 minutes with
zero warnings, including core 557/0, native document lifecycle 27/0 and 31 Splash checks.
A clean recompile of the core also surfaced two unused-result warnings in an existing
check, now fixed. The [reviewed-update receipt](../../../integration/evidence/2026-10-30-reviewed-updates.json.gz),
SHA-256 `abd5c3b74aabfde66aed9450272269fefefc79c741390060697dabb3a89beda3`, binds the
sources, journeys, window results and limits.

Limits: every stored column must still be mapped. Suggestions cover exact headings only.
Number formats are inspected only for zero padding, so percent, currency and other
display formats use saved values. Date cells keep the timestamp form used by saved-value
import. Excel tables, merged cells and hidden state are not interpreted. Workflow intake
stays CSV/TSV, and actual-model and voice update tools are not qualified. No actual model
ran in this increment.

## Resumed increments 1 and 2, October 29

The owner resumed the paused work: [[sources/notes/2026/10/minimum-features-resume]].
[[records/operations/agent-handoff]] records the current checkpoint and next steps.

Increment 1 is accepted for its bounded scope. A narrow English finish check rejects
an answer that says a cost is unknown while labeling a partial sum as a total or
naming the cheapest quote without its basis, and requires any ranking to leave the
final all-in ordering open. Scripted replay of the exact earlier missing-terms
answer and the October 29 audit answer is rejected with that guidance; the qualified
correction completes with unchanged business state. Fresh synthetic actual-model
probes with the build-6 CLI both complete. CSV only: 8 steps, goods-plus-shipping
labels, no invented delivery or tax, and an undetermined all-in ordering. CSV plus
PDF: 11 steps, both citations, Brio's 5-business-day delivery, excluded tax with no
rate, the lowest goods-plus-shipping cost and the same open all-in ordering. Neither
run needed the new check; one corrected an invented currency symbol. These are two
functional probes, not an accuracy rate.

Increment 2 gained content-aware sizing after offscreen renders of the shipped
components showed equal-width columns, mid-word breaks, overestimated row heights
and a spare header strip. Conversation tables now hug their natural width, wider
tables wrap to whole-word minimums before scrolling, original files fill or scroll
at natural widths, rows are measured with equal padding, cells over six lines end in
an ellipsis and a dragged column width persists. Component checks cover these cases
with selection, TSV/rich/CSV copy, source actions and accessible values.

**Installed-window pass, October 30.** With Screen Recording granted, the installed
app was driven on synthetic workbooks through background window control. That pass
found four defects the offscreen renders could not show, all fixed in build 9. A table
that fit still showed a scroller and moved about 5 points, because the inset style
pads 5 points above the rows and 10 below, and it captured the wheel from the
conversation. Cell text sat 2 points left of its heading. Source links in cells looked
like plain text and opened only from the context menu. A long heading took width from
short values and wrapped every row in the narrow pane. Build 9 measures the real
padding, autohides scrollers and gives the conversation each wheel gesture the table
cannot use, including at its top and bottom edges. Cell text lines up with headings,
one source link in a cell is link-colored and opens on click, Shift and Command clicks
only change the selection, and values get width before a long heading.

Seen in installed build 9, light and dark: 280 and 420 point conversation panes, which
are that pane's limits; wrapped and unwrapped values; a six-column table with hidden
columns; a 30-row table with its own vertical scrolling; a 48-row wide CSV filling and
scrolling in the viewer; multi-row selection, inactive-window highlight, source
navigation from prose and cell links, and accessible cell labels. A first approval
prompt for full-screen control timed out while the Mac was locked, so the first receipt
lists the context menu, clipboard and wheel as unchecked. A later full-screen pass on
build 13 covered them. A real wheel gesture over a fitting table scrolls the conversation,
and over the 30-row table scrolls the table to its end and then the conversation.
Command-C writes tab-separated rows, the context menu offers its three copy actions, and
Copy as CSV writes quoted CSV. A focused window shows the accent selection with white
text, including a selected link. A click inside a multi-row selection collapses it, and
the next click opens the link. Component checks also cover copy formats, menu actions and
a synthesized wheel event that moves a real SwiftUI `ScrollView`, which fails when the
sharing is disabled.

Focused related-original checks, the full scripted agent regression (42 passes),
preview checks, native build 7, its isolated package paths-only check and
`bash scripts/check.sh` all exit 0 at the first checkpoint. That full suite took 6
minutes 49 seconds with zero warnings, including core 557/0, native document lifecycle
27/0 and 31 Splash checks. After build 9, `bash scripts/check.sh`
exits 0 again in about 6 minutes 48 seconds with zero warnings, including core 557/0,
native document lifecycle 27/0 and 31 Splash checks. The
[installed-window receipt](../../../integration/evidence/2026-10-30-native-table-window-pass.json.gz),
SHA-256 `905f55df8c630e20d74ed8ae815c43c5e2722fc11912d1e26dc67a42cbfd7f66`, binds the
sources, defects, coverage and limits above. The [continuation receipt](../../../integration/evidence/2026-10-30-minimum-increments-1-2.json.gz),
SHA-256 `91f2b9101b50a31b6a93cac7eba3a2c5bbd4ed7c4dda6f6a4e7f4e89600b64df`, binds
sources, check output, actual answers, snapshot measurements and limits.

## Owner pause and agent handoff, October 29

Implementation was paused at the owner's request:
[[sources/notes/2026/10/minimum-features-pause]] and later resumed as recorded
above. The paragraphs below are the paused checkpoint, kept as history.
The unfinished code, tests, specs and failure evidence are preserved on
`codex/sevra-minimum-features-handoff`, based on audit commit `170efa0`.

Increment 1 now surfaces bounded related original passages and limits stalled
lexical search for recognized read-only requests. The actual CSV/PDF comparison
completes in 11 steps with both citations, delivery/tax and explicit unknown all-in
costs. The missing-PDF case completes in 9 steps without invented terms but retains
overly broad cheapest/total wording. Increment 1 is not fully accepted.
Increment 2 implements native Markdown/CSV/TSV grids, exact textual values,
read-only multi-row selection and TSV/rich/explicit CSV copy. Native component
checks pass; final build-5 sizing/accessibility changes still need installed visual
verification. Installed preview remains build 4. No later increment was implemented.

Full scripted agent regression, focused related-original checks, final native
preview checks and native build 5 exit 0. `bash scripts/check.sh` was stopped by the
pause and exits 143, incomplete rather than passed. All task-owned background
processes have stopped. The latest completed full suite remains the pre-change
audit run. The [paused checkpoint receipt](../../../integration/evidence/2026-10-30-paused-minimum-features.json.gz),
SHA-256 `7a285eaabaeb2ef82e7f6512a441bdedfa1a7334aaae1ec7f583144bdfc0d3b0`,
binds source/tests, actual outcomes, failed iterations and verification limits.
The handoff contains the exact remaining checks and ordered continuation.

## Sequential minimum features, October 29

The owner now authorizes one usable increment at a time, followed by focused tests
and interaction polish: [[sources/notes/2026/10/minimum-feature-delivery]].
[[records/operations/minimum-feature-delivery]] controls the ordered queue and
supersedes the earlier instruction to defer every follow-up after the supplier
preview. The expanded product remains incomplete; later rows are queued.

Increment 1 is in verification: a first current-original read supplements its
result with at most two indexed passages from other current originals matching
the live request. Exact visible excerpts can be cited; missing/omitted content,
partial extraction and bounded retrieval do not establish complete coverage.
Focused scripted checks pass the missed-supplier path, exact citation boundary,
unrelated/historical exclusion, partial and failed extraction, cancellation and
unchanged business state. Actual-model acceptance and native polish are pending.

Active blockers remain (1) complete ordinary multi-document answers; (2) readable
native comparisons/intake and bounded larger tables; (3) accessibility, supported
hardware and production distribution. Completing a bounded increment does not
qualify those wider gates.

This is MVP 0.1, a native source test preview for the focused file-to-result
workflow below. The expanded specification is unfinished. The owner-directed
[[records/specs/mvp-delivery]] controls delivery order; preview evidence does not
qualify broad model reliability, supported hardware or a production release.

## Design-to-code feature audit, October 29

The owner requested a deep comparison of the full design with the delivered app:
[[sources/notes/2026/10/design-feature-audit]]. The current coverage matrix is
[[records/reviews/design-feature-audit]]. It separates working bounded foundations,
partial features, deferred requirements and incomplete qualification. This audit
changes no product code or fast-MVP delivery scope.

Fresh `bash scripts/check.sh` passes, including core 557/0 and native document
lifecycle 27/0. Native isolated installation, contextual intake, packaged extraction,
portable integrity and installed signature checks pass. Four actual local-model
requests produce three scoped correct Brio answers and one incomplete multi-supplier
comparison: arithmetic is correct, but available PDF delivery/tax evidence is
omitted. Installed native inspection confirms raw Markdown comparison tables and
raw reference-CSV text remain visible.

Fresh full release search benchmark exits 1: 10,000 rows and 10,000/100,000 indexed
document chunks pass their protocol cohorts, but the 100,000-row fixture exceeds
the 64 MB saved-change transaction limit before search. Verification confirms safe
atomic refusal without a partial table/index. The largest document cohort is 1,000
documents containing 100,000 chunks, not 100,000 files. No general performance gate
passes. Reviewed updates separately refuse 1,001 incoming rows and XLSX mappings.
An imported XLSX cached total stays 6 when its input changes 3 to 4, confirming the
saved-value limit. Automatic native context maintenance remains disabled.

[Immutable audit receipt](../../../integration/evidence/2026-10-29-design-feature-audit.json.gz),
SHA-256 `3ce6603823f17172c57641df554842f22d7ab4fde756030a70b72e5f72999bce`,
binds 297 unchanged source files, installed CLI/runtime identity, raw synthetic
outcomes, failed harness expectations and corrections, scale protocol failure,
actual native observations and captured hosted CI state. No real workbook, privacy
permission, device grant, automation execution, model download or engine upgrade.

Keep the same three active priorities: (1) broad AI evidence selection and complete
requested outcomes; (2) intake/mapping/native result readability, including bounded
bulk batching; (3) accessibility, supported hardware and production distribution.
Compaction, Excel continuity, richer workflows, E5/E6 and full engine adoption
remain deferred or unqualified as detailed in the matrix. The audit is complete;
the full product specification is not. At receipt capture exact-head hosted CI
remained in progress, with the preceding 58d9d37 and 63bfcd9 runs green.

## Further native surface polish, October 29

The owner requested another complete detail pass:
[[sources/notes/2026/10/native-surface-polish]]. Implemented source MVP refinements
cover review-row density, leading secondary lists, native automation label columns
and persistent quantity meaning, workflow choice affordance, adaptive workflow/
automation actions, aligned layout columns, clearer native pickers and bounded
ZIP/document headings and sizes. P29 in [[records/specs/product]] owns the contract.
[[records/reviews/native-journey-polish]] records source inventory, native observations,
iterations, unchanged boundaries and verification limits.

Five `bash scripts/build_native.sh` builds succeed; final installation uses
`bash scripts/install.sh --native --no-build`. Final package paths-only verification
passes isolated resource reads, ten missing-resource refusals, altered-resource
refusal and signatures. Existing native-candidate release preview runner passes
18 groups; search runner passes ownership, paging, cancellation and retry. Their
controller/test/dependency sources are unchanged. Strict Swift formatting passes
all seven changed view sources; `git diff --check` is clean.

Installed CLI bytes match the build. The installed app passes deep strict
signature verification; signature-free disposable payloads match. CLI workbook
verification has no asset issues, supplier quantities remain 10/10, and the
synthetic queued workflow has no executed step/output. Native checks inspect
1200 by 800 and 824 by 632 point windows and a narrower workspace split. Final
Home is open with an empty composer. No new model/engine test was needed.

The [immutable surface-polish receipt](../../../integration/evidence/2026-10-29-native-surface-polish.json.gz),
SHA-256 `9ddc5ba01b4ef433015d7ccbc2c64444122a267cf63b066286e2d4bee2260d51`, binds 297 source files, exact built/installed payloads,
unchanged engine/grammar, 70 private native UI artifact hashes and 23 private
check/diagnostic hashes. Prior published receipts remain unchanged. Capture stages,
iterations, two corrected tool/verification-path diagnostics, actual interactions
and source-reviewed-only variants are explicit. Full accessibility, all-state and
appearance qualification remain open.

The same three priorities remain: broad AI evidence selection, explicit table
mapping/reference-CSV readability, and full accessibility/hardware/distribution.
No real workbook, model download, privacy permission, business acceptance or
registered-device automation changed. Only selected synthetic fixtures were used.

## Native alignment and state follow-up, October 29

Owner screenshots exposed welcome centering and unequal pane headers:
[[sources/notes/2026/10/native-alignment-state-review]]. This follow-up is implemented,
installed and verified within the source MVP. P29 in [[records/specs/product]]
records the contract; [[records/reviews/native-journey-polish]] distinguishes each
review pass, actual observations, iteration and remaining test limits.

- Centered welcome composition with one scroll surface, five initial recent files,
  Show all/fewer, readable native recent rows, full-path help and unchanged native
  open/create/error handling. Long content remains reachable from its start.
- Shared 56-point pane headers and 20-point side insets; inline thread return;
  named compact Review/Spaces controls. Both pane dividers align without an extra
  thread row. Focus workspace retains input and conversation controls.
- Focus outlines, leading wrapped labels, aligned responsive search facets and
  readable native filter choices. Visual iterations caught inherited gray enabled
  labels and ragged popup placement. Final light/dark welcome checks pass; System
  preference restored. Compact inspection now succeeds at 824 by 632 points.

Final `bash scripts/build_native.sh` and `bash scripts/install.sh --native --no-build`
succeed. Existing native-candidate release preview runner passes 18 groups and
search runner passes ownership/paging/cancel/retry; their sources/dependencies are
unchanged. Final `python3 scripts/check_native_package.py --paths-only` passes
isolated resources, ten missing-resource refusals, altered-resource refusal and
signatures. `xcrun swift-format lint --strict` passes seven changed Swift files.
Installed CLI `verify` reports no asset issues and `rows` retains quantities 10/10.
CLI bytes match; unsigned disposable desktop payloads match and real installed
signature passes deep strict verification. No new model or engine test needed.

The [immutable alignment receipt](../../../integration/evidence/2026-10-29-native-alignment.json.gz) has SHA-256
`cbbb9379e66ccbb5af9b3a56f9844b36d858f37bac209482ab488e8d5aa786de`: 297 source files, 66 private UI artifact hashes,
17 check/diagnostic hashes and exact built/installed payloads. Prior receipts are
unchanged. All five builds succeed; final installed label change preserves the
fourth revision's checked layout. Earlier resize failures are superseded only by
new successful observations, not edited historical evidence.

This does not establish every hover/focus/state combination. Empty-recents is
source-reviewed; full keyboard preferences, VoiceOver, locale/text scaling,
contrast/motion and all-surface appearance remain open. No real workbook, download,
privacy permission, live dictation, business acceptance or device enablement changed.
Remaining priorities stay at three: broad AI evidence selection; explicit table
mapping/reference-CSV readability; full accessibility, hardware and distribution.

## Ten-pass native usability follow-up, October 29

The owner requested ten further review passes, including multi-row selection and
copy/paste: [[sources/notes/2026/10/native-ten-pass-review]].
[[records/reviews/native-journey-polish]] records every lens, control inventory,
observations and limits. P12 specifies the clipboard and selection contract.
This follow-up is implemented, installed and verified within the existing MVP.

- Complete selected-row context, removable message scope, optional headings,
  native TSV/tabular/escaped HTML copy with exact local typed round trip, readable
  bounded rich-table widths and row-count confirmation. CSV remains file export.
- Range paste validates all cells against immutable row versions and commits one
  change for Undo/Redo. Formula targets, overflow and discontiguous destinations
  refuse atomically; native text editing keeps normal copy/paste behavior.
- Retry search/table, settled loading/cancellation, blocked stale-page edits,
  explicit busy rejection, accurate filtered empty/count states, adaptive footer,
  no blank row stripes, bounded zoom/reset, automation no-match, header validation
  and compact empty-ZIP view. No new permanent toolbar controls.

Verification from final source: `bash scripts/build_native.sh` and
`bash scripts/install.sh --native --no-build`; `swift build --product
sevra-table-ui-checks -j 4` and its debug runner (11 groups plus final PASS);
native-candidate release search runner (ownership/paging/cancel/retry); native
preview runner (18 groups); `python3 scripts/check_native_package.py --paths-only`
(isolated resource paths, 10 missing and altered resource refusals, signatures);
`xcrun swift-format lint --strict` on all 11 changed Swift files; installed CLI
`verify` and `rows` on the synthetic workbook; deep strict installed signature and
signature-free disposable payload comparison. Final quantities restored to 10
and 10 after native paste/keyboard Undo/Redo. Integrity has no asset issues.

[immutable ten-pass receipt](../../../integration/evidence/2026-10-29-native-ten-passes.json.gz), SHA-256
`153ac396ab44cb1a2e3236c78e3526363b024483ad2854d30af1d8d4cbb848ab`,
binds 295 source files, build/installed payloads, unchanged engine/grammar,
56 private UI hashes and 25 private check/diagnostic hashes. Existing receipts
remain immutable. Build and test diagnostics and failed resize automation are
recorded; no every-state, new compact-window or Excel/Numbers recipient claim.
Native TextEdit rich/plain table paste, calculated-target refusal, text-field copy,
filter clear, zoom bounds/reset, empty/populated ZIP, no-match automations and
empty form validation were actually exercised. No model calls or engine changes.

Remaining priorities stay at three: broad AI evidence selection/coverage; explicit
table mapping and raw reference-CSV readability; full accessibility/appearance,
hardware and production distribution gates. External receivers own inference,
including leading-zero and formula-like text behavior. This improves a source
preview and does not qualify production or broad unattended business accuracy.

## Native control follow-up, October 29

Owner screenshots revealed duplicated ellipsis/disclosure indicators that the
first pass missed. [[records/reviews/native-journey-polish]] records the second
control inventory, rationale and final observations, linked to the exact feedback
in [[sources/notes/2026/10/native-control-follow-up]]. P28 now specifies the control
contract. The installed native preview includes these refinements:

- One shared ellipsis-only native menu at workbook, conversation, message and table
  locations, with consistent 28-point targets, contextual names and help. A title
  with no alternative conversations is static. Meaningful pickers/disclosures and
  the Add files split control retain arrows. Chapters are grouped; sheet actions
  and Add Files naming are consistent.
- Column title/type first, useful summaries and optional unit/formula/validation
  controls. A native save adds unit USD while preserving quantity*unit_cost and
  creates definition version 2. Final controls retain distinct accessible labels.
- Native clock input, named month choices, explicit timezone and human upcoming
  dates. Changing UTC to America/Bogota keeps 10:00 and previews 15:00 UTC. Final
  accessible value matches display. Native save leaves zero device activations.
- Open a copy inside File actions; direct analysis/reference choices for PDFs;
  Resume processing only when useful. One-page PDFs lose inactive arrows while
  two-page navigation works. Unreadable PDF shows a clear unavailable state;
  a valid PDF still renders. Layout move actions gain contextual pointer help.

### Focused follow-up verification

The final native build succeeds and is installed. Package paths/signature checks
pass with the build tree denied, ten missing-resource refusals and altered-resource
refusal. Installed desktop executable payload matches the build after comparing
unsigned disposable copies; the installed CLI matches byte-for-byte. The pinned
Splash executable and both Metal resources retain their hashes. No engine change,
new model call, throughput claim or reliability qualification is made.

The release preview suite passes all 18 invariant groups. Dataset-definition
checks pass five schema versions, stale-writer refusal, retained/restore values,
reconstruction and portable reopen. Schedule-preview checks pass 31 calls including
DST gaps/folds and non-hour offsets. These checks were run for this follow-up;
subsequent label/failure-view edits reuse the unchanged core/controller proof.
Strict formatting passes all 11 changed Swift files. The matching installed CLI
verifies the synthetic workbook with database ok and no asset issues.

Native observations include all four menu locations, optional column save,
clock/zone/preview/save, chapter and copy destination Cancel, ready/failed file
menus, one/two-page PDF navigation, final unavailable/valid PDF counterexamples,
a meaningful thread picker and Home at 822 by 632 points. Wide tables scroll
horizontally. Earlier failing label/clock/blank-preview observations remain in the
private evidence beside their final fixes. Automated arrow-key menu activation
was inconclusive; this does not establish full keyboard/VoiceOver behavior.
No real business workbook, acceptance, automation enablement, privacy grant or
external application launch is involved.

The [immutable control receipt](../../../integration/evidence/2026-10-29-native-controls.json.gz)
binds 290 source files, final build/installed binaries, check artifacts and 56
private screenshot/accessibility hashes. Its SHA-256 is
3a64f4754d4dc3044a31133d2ea7f290baf2eb201335c6d4cc188c634c26e120.
It reuses unchanged intake/portable/engine evidence from the prior journey.
Hosted CI for prior commit 0611eb13 was still in progress when checked:
[run 40966197706](https://github.com/carloslfu/sevra-app/actions/runs/40966197706).
It is not a passing CI receipt; local results above are independent.

### Current remaining priorities

1. Broad AI evidence selection and truthful coverage, including the retained Brio
   PDF omission. Focused open-document questions remain the tested preview route.
2. Explicit table-mapping effort and reference CSV inspection before conversion.
   This follow-up simplifies definition/time editors but does not add a grid viewer.
3. Full keyboard/VoiceOver, appearance/contrast/motion, media transport, hardware
   and production distribution qualification. This remains a source test preview.

## Native journey simplification, October 29

Owner-requested review and control inventory:
[[records/reviews/native-journey-polish]]. The native preview now captures ordinary
added files as indexed references without a mandatory role dialog, then focuses
conversation. Explicit later conversion/update remains available. The shell has
one Add files split control, direct Home, contextual pending review and a secondary
workbook menu for layout/snapshot/workflow/automation/share actions. Filters and
model storage use disclosure. Empty and one-page views lose inactive controls;
links/mentions have centered empty states. Working-table editing, exact target
review, source lineage, Stop and acceptance boundaries remain.

A secondary visual pass caught raw JSON search snippets and raw Markdown/internal
URLs in conversation history cards. Search uses bounded native field summaries
with exact number lexemes; history shows readable labels. Imported JSON still uses
the structured viewer with optional identifiers. The original failed captures are
kept in private build evidence and their fixes were checked in the installed app.

### Verification and scope

- `bash scripts/build_native.sh` succeeds for the final native app/CLI/extractor;
  release preview checks build and all 18 printed invariant groups pass. These
  cover ownership, cancellation, bounded results, exact values, context/history,
  form recovery, clarification and saved outcomes. Strict Swift formatting and
  diff checks pass for the changed sources.
- `python3 scripts/check_contextual_intake.py --cli <installed-workbook-cli>` passes
  all nine role, retry, idempotence, saved-values and portability checks. Native
  inclusion adds the explicit reference default; the lower-level CLI preserves
  its separate ambiguous-intake contract. A real native saved CSV conversion
  creates an editable table only after explicit selection, preserves 0014 and
  keeps the original. A cell edit from 20 to 21 and Undo back to 20 is observed.
- `python3 scripts/check_native_package.py --paths-only` passes isolated app/CLI
  resource checks with the build tree denied, ten missing-resource refusals,
  altered-resource refusal, safe setup arguments and signature verification.
  This reuses the unchanged engine/kernel/model proof from the activity checkpoint;
  no fresh throughput, broad model accuracy or hardware claim is made.
- Installed synthetic walkthrough covers the surfaces listed in the review,
  including near-minimum window fit, direct intake, native evidence, structured
  search, review/form, optional editors, focus mode, settings, archive member
  picker, video preview, navigation and conversation history. Native appearance
  is inspected, not every possible action/state combination. The final history
  card additionally verifies readable supplier-quotes.csv without internal URI.
- Matching installed CLI checks a 201-row table as 200 plus 1, verifies the workbook,
  exports and reopens a portable copy preserving table/row identities, and reads
  the included original with network/original fixture folders denied. No model,
  real business acceptance, device enablement or new privacy grant is used.

The exact source/binary/check/observation receipt is
[the native journey receipt](../../../integration/evidence/2026-10-29-native-journey.json.gz).
README and [[records/operations/build-and-run]] now match native intake and current
Download model / Verify model files / Use existing model files labels. P28 and I04
record the interaction decisions rather than leaving behavior in UI code alone.

### Priorities at that checkpoint

1. Broad AI evidence selection and grounded coverage, including the retained Brio
   PDF omission in the activity iteration below. A focused open-PDF question is
   still the supported preview route; this UI change does not fix the broad case.
2. At that checkpoint schema/mapping and time input remained technical. The later
   control follow-up simplifies definition/time editors; reference CSV inspection
   still displays delimited text before conversion.
3. Remaining release qualification: full accessibility/appearance/media transport,
   hardware profiles and production distribution. These are not completed by this
   focused source-preview pass.

The prior activity commit 8f3f6ce hosted CI run
[40961953826](https://github.com/carloslfu/sevra-app/actions/runs/40961953826)
was still in progress when checked during this review. It is not a passing CI
receipt. Local checks above passed independently. This is a native source test
preview, not a notarized production release or proof of the expanded specification.

## Live agent activity iteration, October 29

Implemented after the owner's first supplier walkthrough and reviewed against
AA01-AA08 in [[records/specs/agent-activity]]. The installed native preview now
shows a compact shimmering real phase, elapsed time and Stop below its request.
Expansion shows actual saved searches/reads/results and original navigation.
Native document excerpts, row tables, titled search matches and structured field
views replace JSON dumps. Request fields, identifiers and model details stay in
optional disclosure. Workflow diagnostics and imported JSON files use the same
readable presentation. No additional model calls or activity ledger are added;
private model reasoning stays ephemeral.

The coherent snapshot uses exact visible request/conversation identities, at most
64 steps per run and a 512 KiB aggregate small-result budget. Exact saved results
use bounded pages with nested exploration, Back to result and explicit partial
coverage. Stop latches before late callbacks. Saved terminal states never shimmer
without a live owner. Wide, long and deep structured content reveals progressively.
Codes, stored numeric precision, false, zero, empty and missing remain distinct.
Imported and embedded JSON presentation additionally preserves written numeric
values such as 9007199254740993, 1.2300, 1e-20 and negative zero; formatting does
not rewrite workbook data or the original file.

### Focused verification

- Final preview checks pass request/run ownership, conversation scope, prepared/
  failed/cancelled receipts, reopen, large-result nested paging, long-journal bounds,
  late Stop progress and structured value fidelity. ProductAI checks pass exact
  admission callbacks, pressure/release and cancel/overlap lifecycle behavior.
- Scripted agent grounding/context/handoff checks pass. Text/parser checks pass
  all 24 pinned prompt fixtures, 80 streaming decodes and 31 output projections
  across 3,216 chunk layouts. Later presentation changes reuse these unchanged
  inference contracts. The earlier test-label expectation was corrected from
  sentence case to the actual split camel-case label; its failed receipt remains.
- The frozen final native release builds and installs. Resource checks deny the
  build tree, verify signatures, reject 10 missing-resource cases and altered
  resources, and preserve pinned C++/Metal bytes. This paths-only check reuses the
  unchanged full kernel proof; it is not a new hardware/performance qualification.
- Actual native model question What is this table about? finishes with correct
  supplier-row citations. A real Stop produces Stopped with no late revival. A
  subsequent open-PDF question reads Brio-quotation.pdf and correctly cites delivery
  in 5 business days and excluded tax with no rate. Counts/times are observations,
  not throughput or correctness benchmarks.
- Native quit/reopen of a freshly exported/reopened portable copy retains completed
  and Stopped activity, elapsed times, exact saved result and working Open original
  PDF navigation. The polished views are visibly checked against the saved runs,
  a native row table and imported synthetic JSON files. Progressive disclosure
  reveals all 25 entries in the wide-list fixture without a serialized dump.

### Retained limitations

During the native activity test, a broad question to find the Brio quotation reads only its CSV row and
incorrectly says the quotation has no delivery/tax information, missing the included
PDF. The activity correctly exposes that limited read. This is a failed retrieval/
answer case, not a passing quotation test. Opening the PDF and asking a focused
question succeeds. Broad document selection remains unqualified. Full VoiceOver,
Reduce Motion, increased-contrast and appearance qualification are not established
by these focused visual checks; the code supplies semantic labels and static
motion/contrast fallbacks.

Initial native builds exposed a detached-read main-actor capture warning and a
Sendable method-conversion warning, corrected before the final frozen builds.
The shell also resolved an unrelated historical Cloud CLI ahead of the installed
workbook CLI. Verification uses the explicit installed workbook executable; no
unrelated CLI or shell configuration is replaced. README records that distinction.

Exact hashes, focused check logs, synthetic real-model runs including the failure,
native UI observations and portable-copy results are retained in
[the immutable activity receipt](../../../integration/evidence/2026-10-29-agent-activity.json.gz)
and [the final exact-value presentation receipt](../../../integration/evidence/2026-10-29-agent-activity-exact-values.json.gz).
The first receipt preserves the prior polished checkpoint, including the retained
AI failure. The final layout adds intrinsic vertical sizing. Early expansion captures show
transient clipping during the native disclosure animation; the settled native
view verifies complete field text. The final receipt
binds the subsequent number-fidelity change to its final source/build hashes.

## MVP 0.1 native preview, October 29

The installed Python-free native app completes the focused supplier workflow.
This is a bounded preview route, with manual native formula authoring and short
model requests. Broad autonomous supplier comparison remains unqualified.

- Start from files includes the synthetic supplier CSV and searchable PDF in a new
  workbook. CSV intake creates the working table; the PDF remains an indexed
  reference. Both originals stay outside SQLite inside the workbook.
- With the PDF open, the actual selected model correctly summarizes 100 bolts,
  SKU 0014, unit price 1.15, goods 115, shipping 20, goods plus shipping 135 USD,
  excluded tax without a rate, delivery 5 business days and validity 14 days.
  Its citation opens the original included PDF, including from the portable copy.
- A native formula column `quantity * unit_price + shipping`, unit USD, gives Atlas
  130 and Brio 135. The visible fixture's column declaration is text; this verifies
  numeric formula results, not a decimal-column selection interaction. A short
  actual-model request saves the existing table and correct supplier/cost bar chart
  as Supplier comparison. No evidence duplication or business acceptance occurs.
- Native keyboard editing changes Atlas shipping 10 to 20 and the live total 130
  to 140. Undo restores 10/130. Escape cancels a later edit. Original CSV bytes stay
  unchanged. Editable table cells now expose the text-field accessibility role;
  computed cells stay static. Existing identity/stale-read/cancel checks pass.
- Native quit/reopen retains conversation, files, formula and saved space. Native
  Make Shareable Copy exports `.sevraz`; opening it creates a separate editable
  workbook whose saved chart and cited PDF are visibly usable. A separate installed
  CLI reopens that actual exported archive with network and original-example reads
  denied. Both original hashes, rows, formulas, spaces and history match; copied
  automation activations remain zero. The portable file is 254,589 bytes.
- Model setup verifies compatible Qwen3.6 35B A3B 4-bit plus DFlash 2 weights in place
  through normal Application Support settings. The native Splash 1.4.1 C++/Metal
  engine uses Swift frontend orchestration without Python at runtime. The actual
  app/CLI are installed in normal user locations. Existing on-device speech reaches
  the unsent composer; controlled-phrase accuracy is not newly qualified here.
- Native install/update/uninstall and baseline-to-native CLI transition pass isolated
  checks. Other apps/CLIs are protected and workbooks/models remain. The final
  native app builds, installs and passes resource/refusal/signature checks. Full
  1,888-kernel proof is reused for unchanged engine bytes. The install re-signs the
  outer app after including its CLI; executable payload outside its code signature
  and installed CLI match the frozen build.

### Failures and actual limits

The first broad selected-model answer transferred Brio tax exclusion to Atlas;
source-specific guidance corrected the headless retry and its missing-rate
counterexample. A later visible broad request read only CSV and missed the PDF.
Requiring original inspection then produced overly specific literal AND searches,
and the clarified short-query guidance still exhausted twelve steps while hunting
another Atlas quotation. Those failures remain retained. They are not passed
comparison tests. Focused PDF summary and short saved-view requests succeed.
A user must inspect original evidence; this preview is not qualified for unattended
business decisions or arbitrary compound questions.

The first compound save also used numeric chart axes. Validation refused without
publishing a partial space. Tool/policy guidance and core feedback now explain
column IDs; the focused retry succeeds. The initial startup dialog isKey guard could
interrupt handoff after modal focus changes. Owner identity/visibility checks replace
it, and the final visible two-file startup succeeds; Cancel returns to welcome.
The unsuccessful attached-sheet experiment is not retained.

The corrected complete `scripts/check.sh` milestone passes 557 core groups and the
existing integration/agent/grammar/links/knowledge checks. An earlier attempt failed
on a stale save_space description snapshot, which was corrected without changing
52 parameter structures, 65 grammar cases or 555 masks. Later final AI guidance,
table accessibility and app-dialog changes have focused agent/native-grammar,
table, build, visible journey and package/install checks. The largest tool prompt
remains 8,174/8,192 tokens. Unchanged broad core proof is reused per policy.

Exact source/binary hashes, real tool calls, retained failed and successful native
runs, UI observations, check tails and offline-copy results are in
[the immutable native MVP receipt](../../../integration/evidence/2026-10-29-mvp-native-journey.json.gz)
(89,303 bytes, SHA256
`86def378658bfcdd6acc870520359fc33d2f8cc36f9306dfa130e6cdec11ea03`).
The build is based on 36cc49c with the recorded formatting/accessibility source delta;
the final commit records that exact delta. Earlier immutable receipts stay unchanged.

### Source handoff

[PR 1](https://github.com/carloslfu/sevra-app/pull/1) is merged into public main as
`acc5307b7822cc78f0753a8f9c84c5276128f692`, including final source checkpoint
`d142c2a2f97fa96fbcdd1eddc3f762d9b2c5e9c0`. A fresh public HTTPS clone obtains
that commit and passes repository links and full db.md validation with zero errors
or warnings. The README now leads with native installation and the focused example.
The installed app remains open with the restored portable comparison.

### Hosted candidate result and next gate

[Hosted run 40934376437](https://github.com/carloslfu/sevra-app/actions/runs/40934376437)
passes for exact candidate `6c84cdfc89538c15b10ed5685449d06d3b160e33`.
All 39 steps succeed, including the invariant/integration suite, native grammar,
knowledge validation, baseline build and installed CLI tests, and isolated native
Splash app/package/installer checks. This does not test actual-model accuracy or
qualify hardware/performance. The public
[immutable hosted receipt](../../../integration/evidence/2026-10-29-mvp-hosted-ci.json.gz)
retains the complete run/step metadata and the later source delta.

Subsequent main checkpoints, including 9a4a865 in
[run 40941965612](https://github.com/carloslfu/sevra-app/actions/runs/40941965612),
passed hosted CI. The intervening main and PR-merge runs also completed
successfully. These predate the live activity change. This new activity checkpoint
has focused local qualification above; its later hosted run must be checked
independently. Prior 0906fe4 CI failed the stale authoring assertion corrected
in e73303a.

Active follow-up, at most three:

1. The owner can retry the installed preview with the live activity disclosure.
   Inspect the original evidence. Record the next real user confusion or failure
   before selecting further MVP work.
2. Broad AI document selection remains an observed limitation. A focused open-
   document question is the qualified route; do not call broad autonomous business
   analysis reliable. Further E2-E6/background infrastructure remains deferred.

Production signing/notarization, other physical hardware, speed/parity, complete
Excel continuity and full accessibility/appearance/media qualification remain
outside this source preview. No 100-150 token/second or any-device claim is made.

## Earlier implementation checkpoints, October 29

- Working development build, schema30. Native Swift/SwiftUI app and CLI use the pinned Python-free Splash C++/Metal candidate; Slotstream remains the separate preserved baseline. Production engine/performance adoption remains unqualified.
- Native Home/spaces, search/extraction, managed data, reusable computation, inventory/document actions/forms and foreground durable workflows now include reviewed CSV/TSV intake and exact single-table scalar catalog matching with explicit missing-match repair/retry. Conversation can author preparation/interpretation/intake/workflows and queue runs. Intake now has scoped exact-mapping/template/inert-queue/missing-intent proof. Registered document-action direct chat submission remains closed pending separate intent qualification. Continue executes; reviews apply business changes.
- Prior schema18 full shared checks pass 289 core groups / 0 failures and 21 real process-death boundaries/189 worker calls. The latest supplied-clarification slice passes63 focused workflow groups, scripted agent checks,64 grammars/542 masks at8171/8192 and state-dependent interpretation grammar/validation with reasoning on/off.101 deterministic calls include two new SIGKILL boundaries; packaged deterministic/actual-model jobs pass27/27 calls and a39-call known-count counterexample. Final frozen native build, installed-resource/refusal/signature paths checks, strict14-file Swift lint and isolated skill validation pass. Historical failures and fixes remain retained.
- A final actual packaged-model job passes 38 CLI calls: exact file preparation, cited quantity 2 for code 0014, reviewed merge 1 added/1 changed/1 unchanged, rows 7/5/2 with the new row still an estimate, separate estimate report/review, six completed steps and inert reconstruction. Stock 20 stays unchanged. Prior receiving/report job independently proves stock 25 only after inventory review. Single synthetic jobs do not establish broad accuracy or performance.
- Exact catalog lookup now passes a 39-call actual-model receiving/report/repair/retry job with seven completed steps and inert reconstruction. Code `0007` and received count `5` are retained; completed AI work is reused without an installed model after repair. Stock 20 becomes 25 only after review. This is scoped synthetic behavior.
- Shared clarification now includes native typed input/preview/human submission, portable incomplete/stale alternatives, cross-window compare-and-save, receipt recovery and save-failure lifecycle gates. Final frozen checks pass302 core groups/0, headless preview, strict14-file lint, native package and27 deterministic calls. Original model output and separate continuation/review stay intact; latest visible checks remain unverified.
- Conversation answers now include unsent AI preparation plus explicit local Preview my answer and Save/Confirm my answer commands. A live exact host-preview/current-conversation gate, retained confirmation provenance, post-flush entry and post-reload cancellation guards have scoped core/session/native-package proof. Final66 focused groups/0 and strict10-file lint pass; unchanged V2 scripted-agent/27 deterministic/30 actual packaged calls are reused after the two qualified V3 display/invalidation deltas. Paused-state wording is correct in the two synthetic model cases. Actual visible/voice interaction remains unverified.
- Receiving occurrence qualification now passes67 focused workflow groups: additional evidence of the same explicit fulfillment cannot count twice across new runs; a genuinely independent fulfillment can. The E4 calendar planner now passes13 focused groups and31 installed CLI calls, with native package/refusal/signature proof; it previews only and activates nothing. Details: [[records/specs/automation-schedules]].
- Inert automation definitions now reuse immutable behavior versions, exact workflow/typed nested evidence lineage, FTS and complete capture/reconstruction. Final schema19 checks pass326 full core groups/0,8 focused automation groups,36 automation and31 calendar installed CLI calls, strict10 Swift files and native package/refusal/signature checks. Saving/previewing cannot activate or start work; ordinary agent authoring remains refused.
- Durable calendar preparation now has explicit exact-generation process-local planning permission, revocable authorization/pause, bounded/coalesced/late occurrence rows, source-bound monotonic catch-up coverage and transactional outbox in the same captured ledger. Schema20 passes343 full core groups in frozen V4; final17 focused groups and33 installed CLI cases pass, with unchanged36 definition/31 calendar regressions reused and final native package/refusal/signature proof. Copies/reconstruction stay inert; no workflow dispatch. See [[records/specs/automation-planning]].
- Foreground execution now has a distinct live execution/AI grant, atomic occurrence-to-run binding, one active run, scheduled provenance, technical-metadata isolation and pause-safe automation claims. Manual continuation remains separately attributed; Stop grants no execution. Schema21 final checks pass359 full core groups,16 focused groups, synthetic model lifecycle,2 actual SIGKILL boundaries/16 worker calls,44 execution/33 preparation/36 definition/31 calendar installed native CLI cases, strict25 Swift files, skill validation and final native resource/refusal/signature proof. No timer installed. See [[records/specs/automation-execution]].
- Native Activity/Schedules now has typed create/edit/preview, exact-version Enable on this Mac, pause/removal and separately attributed Run once. A private durable physical-workbook registry restores authority without repeat authorization; copies stay inactive. The app-wide owner serializes active-app work, defers resource/focus loss and gives interactive work priority. Final 17 registry/controller groups, 16 execution groups, synthetic ProductAI lifecycle, 44 installed native CLI cases, strict 16-file Swift lint and native build/resource/refusal/signature checks pass. A full 359-group core run passed V4; subsequent guard-closure naming is covered by final focused regressions. See [[records/specs/native-automation-owner]].
- The first condition slice is an inert supplied-observation preview, with 13 focused groups including all 243 short truth trajectories, 31 installed native CLI cases, and nearby 13 calendar/16 execution groups. It cannot prove real event coverage or execute workflows. Hosted fab2a83 CI exposed a registry directory-creation race; atomic private mkdir fixes it without weakening refusal. Final 18 registry/controller groups and five extra starts/30 workers, strict seven-file Swift lint and native package/resource/refusal/signature checks pass. Failed CI and prior proof remain retained. See [[records/specs/condition-transitions]].
- The schema22 semantic business-event feed now publishes exact committed settled versions, inventory bases and dataset membership/schema through shared capture/reconstruction. Final 386 full core groups with zero failures, 14 focused groups, 76 installed native CLI calls with six concurrent publishers and two actual SIGKILL boundaries, nearby native owner 18 groups, ProductAI lifecycle and 44 automation calls, strict 12-file Swift lint and native resource/refusal/signature checks pass. Scope/cursor/atomic-batch limits are explicit. See [[records/specs/business-events]].
- Historical inventory now resolves exact committed batches and explicit effective dates without today's-head shortcuts. Eleven focused groups, real 10,000/10,001-effect boundary, 14 feed regressions, 37 installed CLI calls, strict five-file Swift lint and fresh native packaging checks pass. The original scale deadline failure and SQL profile/fix remain retained. This is a read-only reconciliation oracle; see [[records/specs/inventory-event-state]].
- Persistent inventory consumers now retain exact baselines, incremental effects, atomic batch/clock/rebuild pages, observations and inert candidates. Final 416 full core groups, 18 focused groups, the real 10,000/10,001 boundary, 94 condition, 76 feed and 37 historical installed calls, 18 registry/controller groups, synthetic ProductAI, strict Swift lint on 13 files and final native packaging pass. The capacity fixture exposed and fixed numeric positions sorted through a text alias; pagination with 23 batches and 101 distinct crossings now pass. See [[records/specs/inventory-condition-consumers]].
- Automatic derivation inspection now preserves exact historical workflow origin through synthetic human-attributed acceptance/manual work. Schema 24 uniquely indexes the authoritative workflow invocation Source, so erased metadata cannot hide a saved run. Final 434 full core/18 focused groups, 22 ancestry/94 condition/76 feed installed calls, native owner 18, synthetic ProductAI, strict six-file Swift lint and native packaging pass. The graph includes control provenance and is not a minimal causal slice or dispatch decision. See [[records/specs/automatic-ancestry]].
- Schema 25 now retains exact calendar roots and trusted inherited automatic admissions through the existing ledger, with persisted logical self/cross-loop, depth, parent fan-out and root-total budgets. V3 full core 456/0 includes 22 admission groups; final V4 changes only synthetic worker request keys. Installed 21 admission/47 execution/22 ancestry/94 condition/76 feed calls bind one native CLI, with nine competing successor writers and two new dispatch SIGKILL boundaries. Native owner/ProductAI/package and strict 15-file Swift lint pass. See [[records/specs/automation-causality]] for exact source scope and retained failures. This is not automatic condition cause discovery or dispatch.
- Schema 26 now retains exact scope-relevant condition change inputs through atomic pages, clocks, rebuilds and linked unknown windows. Pending inputs survive backpressure/restart; completed summaries/members/candidate/cursor publish together. Final470 full core groups/14 focused groups/real10000-10001 boundary, installed30 input/97 condition/76 feed/22 ancestry/21 admission calls, owner18, synthetic ProductAI, strict14 Swift files and native packaging pass. The input lists are explicitly not minimal causes or automatic-parent discovery. See [[records/specs/condition-transition-inputs]].
- Schema27 now retains sealed data/control/producer/revision role sets across audited native producer paths, public named lineage and inert reconstruction. Final484 full core groups/13 focused groups, real10,000/10,001 input/projection boundaries,19 installed role calls plus nearby condition/feed/ancestry/admission and native package checks pass. See [[records/specs/business-provenance]]. This is capture/classification, not resolved business origins.
- Bounded business-origin inspection now validates complete seals, exact direct/manual/automatic producers and historical admissions while excluding control-only ancestry. Final 499 core/74 focused groups, real item/edge/depth limits, installed 42 origin/22 ancestry/21 admission calls, strict 15 Swift files, isolated skill validation and native resource/refusal/signature checks pass. All 147 prior artifacts remain unchanged. See [[records/specs/business-provenance]]. No independent-root or dispatch claim.
- Exact complete condition windows now resolve all retained changed/clock versions through the bounded sealed graph. Final 41 focused groups, real input/graph limits, installed 40 window/30 input/42 origin calls, strict seven-file lint, skill and native package checks pass. All 148 prior artifacts remain unchanged. Baseline/unknown-gap/overflow and oversized graphs refuse honestly. See [[records/specs/business-provenance]].
- Schema28 now retains explicit original-input declarations and resolves shared business/automatic cause identities across consumers, corrections and effective clocks. Broad530 core checkpoint, final20 focused groups/39 installed calls, two new actual SIGKILL boundaries, nearby native checks and strict18-file lint pass. Fresh visible Activity review continuation completes with one preserved root/charge/effect. Dictation start/stop works; fresh spoken transcription is still unverified. See [[records/specs/business-provenance]].
- Schema29 now retains shared business-root admissions, exact input relations and merged parent/root budgets through the existing captured writer. Full539 core/30 final focused groups,22 installed shared-admission calls, nine racing writers for seven slots and two actual SIGKILL boundaries pass. Current local speech reaches the unsent composer, Stop/clear/close leave no sent work. See [[records/specs/automation-causality]].
- Schema30 now connects actual owned inventory-condition candidates, exact live physical-file grants and atomic workflow/admission binding. Broad555 core, final18 focused/21 owner groups and current installed race/death/native package checks pass. Fresh native editor/preview/save/Enable, stock20-to5 automatic deterministic completion, trigger evidence, Pause and inert reconstruction pass. See [[records/specs/condition-dispatch]].
- Conversation now saves exact inventory rules and opens native review without enabling them. Seven scripted modes, full agent/65 grammars/555 masks at8161/8192, real local-model authoring and packaged native handoff/close/inert reconstruction pass; all152 prior artifacts remain unchanged. See [[records/specs/condition-dispatch]].
- The focused native MVP supplier journey is now complete as scoped above. Further automation confirmation/conditions/background infrastructure is deferred; its unfinished sketch is preserved separately in [[records/specs/condition-dispatch]].
- Current MVP evidence, limits and active delivery work are maintained in the MVP 0.1 native preview section above.
- Release gaps also include contextual/Excel continuity and complete E0/E1/E2 journeys, voice/accessibility/appearance/media and supported physical hardware, native parity/performance adoption, production signing/notarization and distribution. Latest native Activity continuation and local speech-to-composer/stop/clear/close now have visible proof. Controlled-phrase accuracy and full accessibility/appearance/media remain unverified. Specifications are the acceptance contract; scoped checkpoints do not make the app ready.

## Agent definitions and saved actions, checkpoint, October 28

The current E2 slice adds focused `find_definitions`, `read_definition`,
`definition_registry`, `receiving_template`, `form_template`, `evaluate_definition`,
`save_definition`, `save_template`, `preview_action` and `prepare_action` tools.
That earlier checkpoint used46 native tools; the current authoring checkpoint uses52. Custom saves require content; exact template saves require
this active run's successful receipt, optionally changing only the title. Creates
receive a host-derived stable identity; edits need the exact inspected current base.
AI saves retain actual actor/current-request lineage. Catalog/template metadata
never becomes business evidence or action authority. Native form components bind
the form identity, independently of action identity. Read-only requests refuse saves
and submission. Inventory handoffs can submit through the same review; other scoped
write handoffs do not gain saved-action authority.

Preparation journals its own fresh read-only preview, loads that exact successful
current-run receipt, checks
identity/hash/arguments and independently reviews every inventory direction from
the current request and bounded original Source text. The reviewer never sees action
titles, proposed signs or earlier model interpretations. Groups of ten cover at most
fifty lines within unchanged 1,800-output/512-reasoning-token bounds. Exact UTF-8
quotes, full index coverage, correct signs and every group must pass before the
canonical transaction rechecks the run and publishes any draft. Wrong/unclear signs,
forged quotes, malformed/foreign/prepared/failed receipts, read-only mode and late
cancellation refuse. Successful submission terminates with host-owned exact proposal
links and needs-review state. It changes no accepted balance.

Preview completion is also host-owned. `finish basis=preview` displays the exact
current-run plan and states no proposals were saved; other finish bases after a
preview refuse and direct the model to submit requested drafts or show the preview.
Invented model preview prose is discarded. A missing preview/count-receipt mixture
refuses. An estimate preview is labeled estimate. This does not qualify arbitrary
compound preview-plus-analysis responses. Template/custom saves use the same exact
version/retry/provenance rules, without a legacy overloaded-save adapter.

Captured definition/dataset family clocks fix continuations invalidated by their own
agent receipts. Relevant writes set ordinary captured meta to that same transaction's
commit ID. Journal/context/presentation-only writes leave it stable; real relevant
edits still stale the cursor. Reconstruction restores clocks and executes nothing.
No physical schema change, second ledger or sync implementation. Focused core223
passes, including real prepared/completed journal calls, exact retries, template-copy
checks, stale/late-run refusal and inert reconstruction. Synthetic agent checks cover
all fifty lines, ambiguity in a late group, false preview completion recovery and
forged/missing preview refusal. Actual native grammar checks pass 52 cases/425 masks;
the largest bare tool prompt is 8,121/8,192 tokens. The gate was not raised.

Retained failures drove these changes. Initial schema prompts exceeded the existing
8,192-token gate (9,743, then 9,110/8,737 and later intermediate attempts). Repeated
label descriptions were removed while structural bounds and strict core validation
remain. Model runs V1-V4 encountered form step limits, Boolean rewrites, missing
insertion position, multiplexed registry misuse and a missing batch-review native
citation-policy branch. V5 exposed title-only calls through optional overloaded save
fields. Focused tools and two required save contracts replace those experiments.
V6 timed out at 180 seconds before any tool while Apple Metal compiled native
components; a retained process sample records that observation, not an inference
speed result. Startup now allows 360 seconds and reports first-start compilation;
generation/reasoning/output budgets are unchanged. A dedicated cancellation test
still reaps a stubborn startup helper within five seconds.

The first startup-cancel test helper was mistakenly dispatched as a whole test suite
because its fourth argument did not match the old peer dispatch. The resulting 88
owned test processes were verified by ancestry and stopped; unrelated processes
were untouched. The corrected exact peer-argument dispatch passes all 31 Splash
checks. The failure/cleanup evidence remains. A broad extraction test also exposed
a PID-file publication race; its bounded test registration wait was repaired without
changing the production worker. The item-reference grammar fixture now explicitly
uses its existing 64K inspection context; actual budget refusal and the independent
8K bare-tool gate remain intact.

V7 passed function creation/evaluation and Home form authoring, then falsely described
a preview as prepared drafts while no movement existed. It remains a failed run.
The host preview/submission guard above addresses that failure. V8 passed the calculation tasks and saved the Home form at step twelve, but then
stopped at an explicitly labeled unsaved preview rather than preparing the requested
drafts. It is a functional failure, with no false saved-state claim or business write.
The native contract is now `prepare_action(id, arguments)`: one requested preparation
whose host journals a fresh preview, reviews every direction and commits that exact
receipt through `commit_action_preview`. The earlier model-facing submit interface
has no adapter. V9 refused a stale exported declaration fixture before any model
request; no V9 model output is claimed. V10 passes all five fresh selected-model
tasks: create a function, evaluate it, save a receiving action/form on existing Home,
prepare two requested drafts with unchanged accepted stock, and ask clarification
for handed-over goods without a specified direction. The runs took 31.22, 29.80,
62.39, 101.41 and 123.04 seconds respectively. These are functional observations
under concurrent builds, not a controlled throughput comparison. Ordinary multi-step
latency remains a UX concern. All failed runs remain in the receipt.

The broad shared-boundary rerun passes core223, extraction19, document27, voice15
and Splash31 plus shared CLI, context, grammar and native-session harnesses. Final
strict Swift lint passes40 files. Skill validation, installed-resource/missing/altered
refusals, ad-hoc signature and independent packaged CLI competing-writer/retry/
portable/inert-reconstruction checks pass. A final UI-only empty-search label was
qualified after the broad pass by rebuilding, strict lint, installed-package checks
and visible search. No new broad rerun is claimed after that copy/display change.

The Mac is now accessible. In a fresh synthetic workbook the native form retained
incomplete inputs across quit/reopen, opened exact evidence and returned with inputs,
previewed five bolts, saved one draft, and opened its review. Accept changed stock
from 20 to 25 with one effect. Undo withdrew it and returned 20; undoing that withdrawal
restored 25 with one effect. Core verify passes. The initial plain-button evidence
picker required a coordinate click; a native selectable list now supports query,
Tab/arrow selection and Return to Choose. Changed queries clear stale selection.
These are focused keyboard/AX observations, not actual VoiceOver qualification.
Full light/dark/narrow/media form journeys remain open. A shared technical-kind
boundary now excludes request/annotation/application-definition/application-invocation
metadata from default business search, Recent, reference discovery and original
direction-review evidence. Exact owner inspection with an explicit kind still works;
history remains preserved. Focused tests cover both single and batch reviewers, and
the latest native picker visibly contains the original receipt while a technical
definition query shows “No matching documents or records.” Cancel retains the input.
Final quit/reopen and package checks pass; the fixture still has25bolts and1effect.

Evidence: [agent application definition receipt](../../../integration/evidence/2026-10-28-agent-application-definitions.json.gz),233,480bytes,
SHA-256 a91174ddc066f4a351f5c1d68504137ad92012db50ff96713aa20b4775645149.
All109 prior evidence files remain byte-identical. The receipt preserves source/
product hashes, logs, model outputs, native observations and failed attempts.

Full E2 result publication/native query and function composition, complete EJ04/EJ05,
E3-E6, Excel sparse/formula continuity, full MJ/FJ, supported hardware/fresh install,
notarized distribution and release/main-integration gates remain open. This is a
working development checkpoint, not release readiness.

## Registered action and native form checkpoint, October 28

Current development schema14 extends the immutable definition catalog to action and
form kinds. The same three canonical definition families remain in the complete
capture inventory. No old-schema adapter. `inventory.receiveDelivery` v1 accepts
an explicit delivery identity/date/evidence and one to fifty distinct lines with
positive whole item counts. `inventory.proposeMovement` v1 accepts a signed nonzero
whole item count, meaning and an optional exact correction. This first registry
counts discrete items; it does not infer/convert units. Registry metadata exposes
typed parameters, a machine-readable result schema, capability/effect category,
three-second cancellation budget, retry policy and readable effect.

Actions map declared parameters, literals or qualified pure Decimal function results
with matching units. Forms bind an action live or exact, preserve its full parameter
signature and customize field presentation. Dependencies retain exact resolved
versions; historical verification never follows a newer live head. Core read-only
authority refuses invocation through either action or form. No new model tools,
arbitrary code, external effects, workflow scheduler or automatic acceptance.

Preview is a bounded read transaction. Submit re-resolves the plan under the
canonical write lock, checks the exact preview, validates exact evidence and uses
the shared movement validator/executor. Existing movement CLI/tools use that same
path. One invocation Source records actual actor, submitted inputs, normalized plan
and exact definition lineage. All draft movements, Source and retry receipt publish
atomically. Exact retries return the original after later changes; a new request
cannot duplicate the same delivery line, including a changed inventory subject.
A successful receipt proves saved proposals, not their semantic accuracy or accepted
stock. Balances change only after separate acceptance.

Native Home/space layout editing can add a Receive delivery starter. The component
binds a saved form and renders native scalar/choice/evidence/repeating-line controls,
field diagnostics, preview, draft submission and review access. Evidence search is
bounded, and selected originals can be opened. Back/removing a view retains its
window-owned draft session. Close/quit/open-workbook flushes pending inputs; failed
saves retain the session and block dropping it. An open form keeps exact definitions;
a changed live action/function needs explicit refresh, retaining prior inputs as an
alternative. Submitted forms require explicit New entry before another submission.

Unsent state uses classified `meta` keys `form-draft:` via presentationMutation,
not business evidence or a keystroke journal. It retains exact form/bindings, raw
incomplete values, retry token, actual last receipt and up to eight alternatives.
Concurrent windows refuse overwrites; Keep both retains both exact inputs. Recovery
reconciles a committed invocation after a crash before its presentation confirmation,
without resubmission. Limits: 64 KB current input, 1 MB checkpoint including alternatives,
256 draft keys per workbook and 128 bound definitions. Current checkpoints copy
separately during inert reconstruction and portable export. The original remains.

Evidence: [registered action and form receipt](../../../integration/evidence/2026-10-28-registered-actions-forms.json.gz), 31,349 bytes, SHA-256 dcb447bf7ee7e1127c4a31871f25f8fe76473e787bd82bc737e30e09155acb38. All 107 prior evidence files remain byte-identical. Broad scripts/check.sh passes with core217,
extraction19, document27, voice15 and Splash30 groups plus the existing shared
harnesses. New draft lifecycle checks pass. The final small registry-metadata pass
adds its machine-readable result schema/category/deadline and preserves custom action titles in form templates; focused final CLI/package
checks qualify that metadata after the broad run. Independent CLI writers produce
one two-proposal batch and one duplicate refusal. Maximum fifty-line publication,
late failure rollback, cancellation, stale live/pinned definitions, computed argument
lineage, nested field paths, exact retries, keep-both and inert/portable reopening
have scoped proof. Strict Swift lint, skill and repository knowledge/link gates pass.

The final native bundle is built and its installed resources/refusals/signature are
checked. CUA still reports the Mac locked, so visible new-form creation/filling,
keyboard/VoiceOver and light/dark/narrow behavior are unqualified. Automated native
session checks do not replace those journeys. No new model/hardware throughput
cohort is claimed. E2 still needs in-app agent authoring/invocation, reusable result
publication/query/function composition and full EJ04/EJ05. E3-E6 workflows,
automations/helper/templates, Excel sparse/formula continuity, full MJ/FJ and the
remaining installation/accessibility/hardware/notarized-release/main-integration
gates remain open. This checkpoint is not a ready release.

## Application definition catalog checkpoint, October 28

Schema 13 adds immutable app_definitions, selected heads and retained dependency
bindings to the existing complete capture/apply inventory. Definition metadata is
backed by an exact authoring Source with submitted content and actual caller.
That Source records the observed save as actual/accepted; it does not accept a
business rule or its results. An initial draft/rule authoring Source polluted the
business review queue. The corrected path leaves an existing unreviewed estimate,
its meaning and review revision unchanged, including when an AI authors the definition.

Core and CLI now create, inspect, search, version, restore and evaluate reusable
functions/query templates. Exact base UUIDs prevent overwrites; tokens/arguments/
actors make retries return their original version. Live function calls resolve
current exact versions and recheck signatures/units; pinned calls retain their exact
version. Lazy evaluation, explicit parameter/literal mappings, cycle/depth/work
bounds and strict Decimal/Boolean/date/choice/local-version types prevent ambient
reads and arbitrary behavior. Missing, null, default and zero remain distinct.
Function output declares unit/rounding but does not infer dimensions or rates.

Reusable queries compile the same managed stored-scalar path. Parameters bind
filter values, with matching column type/unit. Live schema mode tolerates rename
but refuses changed referenced-column meaning. Exact schema mode refuses a changed
schema. Both read current rows at an explicit snapshot; neither invents a historical
projection. Continuation binds exact root/query/snapshot. Evaluation is read-only;
published result Records, native composition bindings and actions/forms remain open.

A disposable external-content definition_fts indexes retained titles/descriptions/
parameter labels. Current heads are default; history is explicit. Stable ID paging,
three-second deadline, 50-hit/2 MiB pages and stale-continuation refusal bound discovery.
All three canonical families, Sources, heads, FTS consistency and receipts roll back
on late publication failure. Inert reconstruction restores exact versions/bindings/
actors and rebuilds FTS without executing definitions. Portable reopen passes.

Evidence: [application definition receipt](../../../integration/evidence/2026-10-28-application-definitions.json.gz), 42,911 bytes,
SHA-256 4c90977fb56a47c1b51ddadfbe40747f100732bfaf65ff9c46581b049f094b58.
All 106 prior evidence files remain byte-identical. Core 208 groups pass. The full
scripts/check.sh pass had 207 groups before the final authoring Source/review-queue
metadata correction; final focused208 and native/CLI probes qualify that correction.
No full-script rerun after it is claimed. Final native packaging, installed resource
refusals/signature, strict lint (19 Swift files) and skill validation pass. Two
independent CLI editors yield one saved version and one stale-definition refusal.

A final public-core corpus created 10,000 functions plus a shared base, retaining
5,000 explicit dependencies. Creation took 22.685 s; median 50-hit pages were
0.644 ms for 1,000 matching names, 1.990 ms for all 10,001 parameter-label matches,
and 0.217 ms for a full catalog listing. All pages were complete/unique. Verification
took 4.415 s, inert reconstruction 20.074 s; maximum benchmark-process lifetime RSS
135,053,312 bytes. Database 105,459,712 bytes; retained history 54,665,015 bytes.
Actual FTS plan uses the virtual index, rowid/covering head lookups and a temporary
B-tree for stable ordering. The final packaged CLI opened this corpus, searched in
0.045 s, evaluated in 0.043 s and verified in 3.691 s, including process/open time.
These are one-Mac observations under ordinary development load, with some core
checks/native packaging overlapping the benchmark, not isolated performance or
hardware qualification. The earlier prototype corpus is retained separately.

The first input cohort caught ISO8601DateFormatter rolling an impossible February
30 into another date. Shared BusinessTime now validates date syntax/calendar/clock/
zone before parsing. Leap-date/offset, impossible business-event, newline/CRLF and
nearby valid inputs pass. Strict end-of-input anchors also protect shared decimal
strings and definition identifiers. Initial build/test failures are retained.

The final visual launch attempt was blocked by the locked Mac. No schema13 native
workbook/UI or VoiceOver proof is claimed. Native UI code and the local model/tool
contract are unchanged. E2 still requires shared action registry, forms/drafts,
result publication, native definition/query bindings, agent authoring/invocation and
EJ04/EJ05. E3-E6, Excel sparse/formula continuity, complete MJ/FJ and remaining whole
installation/accessibility/hardware/notarized release/main integration remain open.
Older development packages are preserved unsupported, without a migration adapter.

## Managed query and index checkpoint, October 28

Schema 12 now provides bounded typed stored-column filters, sorting, grouped
Decimal aggregates and up to two equality joins through core/CLI. Raw SQL,
calculated predicates and undeclared fields refuse. Each request binds exact
dataset definitions; row output retains exact input versions and meaning/status/
scenario. Explicit scopes preserve unmatched left-join rows. Accepted estimates
remain estimates. Revision/query-bound continuation refuses stale state. Queries
create no business history, and oversized work refuses rather than publishing a
partial total. Limits include 100,000 contributing rows, 32 MiB referenced input,
8 MiB output, four million VM instructions and a three-second query deadline.

Disposable native indexes have host-generated descriptors and exact schema
validation. Keep candidates only when an actual plan uses them, within four per
dataset, 64 per workbook, 8 MiB each and 32 MiB total. Index-only operations create
no business revision. Concurrent optimizer processes retain one index. Business
writes atomically evict over-budget indexes; publication faults roll back both
rows and eviction. Missing size accounting drops optional indexes during writes.
Automatic temporary query indexes are disabled; flat source SQL avoids unbounded
metadata materialization before input accounting. Reconstruction recreates canonical
data and results without retaining performance choices.

Evidence: [managed query/index receipt](../../../integration/evidence/2026-10-28-managed-query-indexes.json.gz), 32,754 bytes,
SHA-256 93bd84ffcecc2914448385282ce037d5a8eb1fc3053d53eebddbf5b37fd5d5e2.
All 105 prior evidence files remain byte-identical. Final scripts/check.sh passes
with core 191 groups, extraction 19, document lifecycle 27, voice lifecycle 15,
Splash boundary 30 and unchanged grammar/agent/UI harnesses. Strict lint (13 Swift
files), skill validation, final native resource refusals and signature pass.
Final packaged 1k/10k/50k probes preserve query results, exact history, indexed
edits/repair, inert reconstruction and portable reopen. Two optimizer processes
produce one created/one existing result without business history.

| Rows | Intake s | Indexed edit s | Repair s | Reconstruction s | Maximum child RSS bytes |
| --- | --- | --- | --- | --- | --- |
| 1,000 | 0.693 | 0.029 | 0.242 | 0.676 | 101,449,728 |
| 10,000 | 5.106 | 0.057 | 2.692 | 6.153 | 145,096,704 |
| 50,000 | 28.221 | 0.210 | 14.794 | 38.278 | 635,092,992 |

On this Apple M5 Pro, 48 GiB Mac, final 50k CLI medians before/after indexes were
range 0.296/0.148 s, sort 0.223/0.148 s, join 0.294/0.149 s and group 0.239/0.273 s.
Grouping became slower. Final database 283,254,784 bytes; initial retained history
133,157,157 bytes; four optional indexes 2,269,184 bytes. CLI includes process/open
overhead. Separate paired native/shared-JSON SQL uses one Python SQLite/Decimal
driver/cache, not a historic Swift compiler/binary comparison. RSS is maximum
individual child lifetime, not aggregate concurrent memory or a hard heap cap.

The initial 50k repair safely rolled back at the old three-second write budget.
Explicit maintenance now uses a cancelable 30-second budget, including lock wait,
while retaining transaction capture limits. The old failure is retained; its
reported rebuild time includes post-rollback verification and is not timeout
latency. No blanket performance or release claim follows from these measurements.

This is a new core/CLI surface, with unchanged visible UI and model tools. Stored
scalar query/index qualification now supports the E2 catalog slice; complete MJ
acceptance, Excel sparse/formula continuity, saved query interfaces/actions/forms,
E3-E6, VoiceOver/hardware/fresh-install and notarized production release remain open.

## Dataset definition lifecycle checkpoint, October 28

Schema 12 extends the registered native dataset foundation with complete definition
UUIDs, exact predecessors, titles, columns/constraints, archive state, authoring
Sources and timestamps. The registry points to an exact definition; the same
committed-change journal captures the entire lifecycle. Evidence: [dataset definition lifecycle receipt](../../../integration/evidence/2026-10-28-dataset-definition-lifecycle.json.gz).
29,885 bytes, SHA-256 34ad34846df29de9c14c829dd37ad6a6b3afdd6ee0db6139e948645b643567ea.
All 104 prior evidence files remain byte-identical to the preceding checkpoint.
The final packaged 10,000-row probe measured intake 4.843 s, competing rebuild
1.446 s and reconstruction 5.806 s; database 58,834,944 bytes, initial saved history
25,632,899 bytes, maximum individual-child lifetime RSS 134,692,864 bytes.
These are one synthetic fixture on one Mac, with no range/join/group speed claim.

- App and CLI edits compare both opened definition version and UUID. Matching
  retries return the original saved definition; changed arguments or actor refuse.
  Restoring history creates a new definition, preserving previous versions and data.
- Column removal hides fields from the active native projection. Later row edits
  retain inactive values in immutable payloads; restoration recovers their latest
  retained values. Calculations filter the declared active schema, including when
  given a canonical payload with inactive fields. Row writes retain the exact
  definition's decision Source in lineage. Existing immutable versions stay intact.
- Stored-column required/unique constraints use exact logical scalar semantics,
  including Decimal collation and multiple nulls. Duplicate errors name the column.
  Multi-row unique-value swaps, reviewed imported merges and Undo/redo remain atomic.
  Unchanged named/A1/range formulas cannot silently bind to a removed/reordered
  column. Explicitly changed formulas can still display calculation errors.
- Archive hides normal discovery and blocks ordinary row edits. Explicit archived
  discovery and retained views remain available. Restoring an earlier definition
  can unarchive the table. Table-creation Undo now versions this state. Partial
  imports refuse uncommitted batches after any schema change, retaining their
  committed prefix and original input instead of resuming into a different schema.
- The native editor freezes its opened base, performs writes off the UI actor,
  keeps a failed/stale draft in the sheet, and pages exact history. A visible test
  retained “Retained native draft” after another writer changed the title; a fresh
  editor then saved required/unique fields, archived the table with its view/data/
  chart intact, and restored version 1 as version 5. Three native commits retained
  human actors. Exact definitions and commits survived inert reconstruction.
- Core 177 groups pass. A full scripts/check.sh pass with 176 groups precedes the
  final calculation-scope, coherent-read and malformed-definition guards; final
  focused core 177 qualifies those changes and nearby counterexamples.
  Final native packaging, CLI schema lifecycle/competing writers/unique merge and
  Undo/redo, 10k managed repair/reconstruction, strict Swift lint and skill validation
  provide scoped evidence. Unchanged model/hardware evidence is reused. Native
  observations do not constitute full VoiceOver or hardware qualification.

At that lifecycle checkpoint typed queries, disposable index policy and comparative
qualification remained open. The later query/index checkpoint above supplies the
stored-scalar subset; complete MJ acceptance remains open. Schema tools are available to an explicitly
authorized external harness through the CLI; the in-app model has no schema tool.
Excel sparse/formula continuity, durable mapping drafts, E2-E6 and remaining whole-app
installation/accessibility/hardware/production release qualification remain open.
Older development formats are preserved unsupported, without a migration/backfill.

## Managed dataset foundation checkpoint, October 28

Evidence: [managed dataset foundation receipt](../../../integration/evidence/2026-10-28-managed-dataset-foundation.json.gz),
37,883 bytes, SHA-256 d2c540865db50707e24bd750acc73795cf990b4152a80f985f3eb922ffa8969b.
All 103 prior evidence files remain byte-identical to the preceding checkpoint.

Schema 11 now registers one native current-state table per structured dataset.
Shared immutable row versions, heads, column_versions and dataset membership/order
remain authoritative. The same committed_changes journal captures reserved and
registered tables. Trusted code materializes physical schemas from validated
logical descriptors before dependent saved rows; raw SQL is never replay authority.
Table creation, edits, review, structured import, merge/replace, Undo, grid reads,
sorting and CSV export now use these projections. File assets remain outside SQLite.

- Stable hashed physical identifiers come from dataset/column IDs; labels stay
  metadata. Logical text, decimal, boolean and date values retain exact scalar
  semantics. Decimal TEXT uses the existing exact Decimal collation. A small cell
  sidecar retains original lexical forms, omitted cells and formula seeds, without
  claiming that cached/formula values are live stored results.
- A native shape change captures old projection removal, versions the definition,
  creates the trusted new shape and captures the new projection in the same
  transaction. Independent rebuilding uses retained row versions and definitions.
  An explicit projection-reset marker in the same journal lets damaged projections
  be repaired and subsequently reconstructed without adopting damaged before-values.
  Missing schema history or canonical foreign-key dependencies refuse before repair.
- Schema validation admits only the exact reserved schema and registered generated
  native structures. Main-schema changes trigger revalidation on already open
  writers; TEMP capture triggers refresh across another writer's DDL. Callback
  fragments use at most 106 arguments and become one complete row image. This
  Mac's SQLite 3.51.0 reports a 127-argument limit; the 500-column fixture passes.
- Final core 168 groups pass. Coverage includes exact values/IDs, current/history
  distinction, add/rename/type/formula/restore physical changes, independent repair,
  reconstruction, two open writers across DDL, exact retry/base payload, schema/
  publication/projection failures and capture-budget rollback. Unknown/reserved
  structures and over-width definitions refuse atomically.
- Final packaged CLI checks pass at 1,000 and 10,000 rows: one of two competing
  rebuild writers wins, exact retries work, corruption is detected, canonical
  repair reconstructs, exact history survives, and portable export reopens.
  At 10,000 rows intake took 4.167s, competing rebuilds 1.500s and reconstruction 5.975s;
  the final database was 53,248,000 bytes. Maximum individual child lifetime RSS
  was 134,660,096 bytes, not aggregate concurrent memory. These are one-Mac scoped
  measurements, not a comparative speed or hardware-range claim. Only the ordinal
  index query plan is qualified here.
- Final native preview edit 2.40 to 3.10 updated total 31 and the chart; Undo restored
  2.40/24. This uncovered missing explicit native table attribution. Editor and
  Undo now save human actors; core/CLI defaults remain programmatic, and inherited
  model attribution cannot bypass accepted-rule validation. Exact actors survive
  reconstruction, and the final reconstructed workbook reopened visibly.
- The broad script passed with core 164 before the final actor/history/retry guards.
  Final core 168, final native build, packaged 1k/10k, strict 24-file Swift lint, skill,
  resource-path/corruption and signature checks pass. Unchanged broad engine,
  grammar, extraction and other UI harness evidence is reused; no final full-script
  rerun is claimed. Existing late-fault tests now use TEMP triggers so the stricter
  persisted-schema guard does not reject the injected fault before its intended step.

At that foundation checkpoint, schema removal/archive/constraints and exact-base
authoring remained open. The later lifecycle checkpoint above supplies that slice;
the lifecycle and query/index checkpoints above now supply those scoped slices.
Native tables do not prove Excel formula/sparse-region continuity, a new model cohort, complete MJ
acceptance, sync or release readiness. Finish these storage contracts before dependent
E2/E3 state, then continue actions/forms, workflows, triggers, helper/templates and
the remaining installation/accessibility/hardware/release plan.

## Managed dataset decision and next storage prerequisite, October 28

Carlos adopted [[records/specs/managed-datasets]] after review of the current
replayable persistence work and main-thread interaction. Authority:
[[sources/notes/2026/10/managed-datasets-replayable-storage]]. This is required
implementation scope, not a completed runtime change or benchmark result.

Use reserved system tables plus managed native current-state tables per structured
dataset. Shared immutable row versions, versioned definitions, lineage and the
existing committed_changes foundation remain authoritative. One core transaction
publishes canonical changes, projections and receipts. Register managed tables and
index policies, record logical schema changes, and reconstruct trusted physical
schemas before dependent data. Independent projection rebuilding must also pass.
Do not add raw-model DDL, a parallel ledger or a second long-term editable backend.
Sparse/mixed worksheets and reference/analysis roles retain their own representations.

Checkpoint cd5f854 retains successful fixed-schema persistence and E1 layout
qualification. The newer foundation checkpoint above implements dynamic schema/capture and
current-row reads with scoped evidence. Later checkpoints supply versioned schema
lifecycle and stored-scalar query/index paths; complete MJ01-MJ08 remain pending. Finish any coherent in-flight checkpoint, then implement
E0-D before dependent E2/E3 dataset/action/workflow persistence. Independent UI work
may continue. Follow the four-step order in the new spec and extend the persistence
coverage register with actual paths/results. Existing review/import/Undo and AI
scope contracts remain acceptance requirements across the storage change.

Stable logical entity/version/schema identities are the future-replication boundary.
Current physical-rowid and single-predecessor replay remains local evidence. No
cloud, transport, concurrent replica ingestion or resolver work is added. Preserve
historical evidence and user files; no legacy pre-1.0 migration is required.

Documentation was reviewed for product fit, atomicity/schema replay and replication/
resource limits. This side-conversation pass changes documentation only; main-thread
implementation owns runtime changes and their tests.

## Editable Home and spaces checkpoint, October 28

Evidence: [editable Home/spaces receipt](../../../integration/evidence/2026-10-28-editable-home-spaces.json.gz),
29,344 bytes, SHA-256 f31450dc331e1c7db2201a2962948e207693b09ec35e9dbb8ccbf2acf3a62320.
All 102 earlier evidence files remain byte-identical to the preceding checkpoint.

- Home sections and existing spaces now share exact-version semantic editing,
  retained history and restore-as-new-version. Root native controls, CLI and agent
  tools use the same core. Pending reviews remain accessible from the stable shell.
- Core156 passes with no failures. Explicit positions, atomic invalid-edit refusal,
  pinned bindings, concurrent bases, exact retry, fault rollback, export and inert
  reconstruction are covered. Competing packaged CLI writers produce one success
  and one stale refusal; history/restore/reconstruction pass.
- Native testing caught and repaired a real polling race: an open edit sheet had
  silently adopted a newer base. It now freezes its opened Space. The repeated
  stale save refused and kept the draft. Native restore retained all six historical
  versions; the reconstructed workbook reopened with the pending draft. Final
  positioning controls saved version7 with Tables first and a human actor.
- The initial real-model task put Tables last instead of first. Position validation
  then refused incomplete edits safely, exposing a constrained JSON field-order
  issue. Required fields now precede component selection, then edit arguments;
  selecting componentID no longer makes at/beforeID unavailable. The pinned
  reference agrees: 42 actual-tool cases and 359 exact masks pass, with the existing
  8192-token prompt check unchanged. The final model request put Tables first and
  removed only Recent; a second request moved Tables last while preserving the rest.
  Each used spaces and one successful edit; both finished in three steps. Initial
  failures and the native race remain in the receipt, not discarded as successes.
- The shared-boundary full script passed pre-grammar checks but initially stopped
  at prompt size. Final core, scripted agent, repaired grammar and remaining harness
  checks pass separately; no final full-script pass is claimed. Strict format,
  repo skill and final native signature/resource-path checks pass. Later final
  rebuild changes only an unused help string/comments, retaining model-path proof.

This qualifies the implemented E1 layout slice, including scoped EJ02, not complete
EJ01-EJ03 or the app release. The subsequent managed-dataset decision above adds
E0-D before dependent E2/E3 storage. Then continue E2 shared typed definitions/action
registry, forms, reusable calculations/queries and bounded definition/dependency search.
E3 durable workflows, E4 triggers, E5 helper/folders and E6 reusable templates follow.
Excel formula continuity, broader inventory semantics, actual VoiceOver, hardware,
fresh installation and notarization remain tracked release work.

## Current direction, October 28

The managed dataset target in [[records/specs/managed-datasets]] is adopted and
in progress. The foundation checkpoint above has scoped evidence; remaining E0-D extends existing replayable persistence before dependent E2/E3
storage; the opening decision section controls sequencing over historical Next notes.

The pre-1.0 compatibility policy in [[records/specs/distribution]] is active:
backward support starts with the first notarized production-ready 1.0 release
actually distributed for production use. Test deployments do not qualify. Use
current-schema changes and selected disposable fixture resets instead of new
legacy-schema migrations or compatibility adapters. Historical migration receipts
remain evidence; current-format integrity, recovery and portability remain gates.

The October 28 owner requirement in [[records/specs/persistence-readiness]] is
active implementation scope. The focused CSV/TSV table-update slice is now verified
within the scope below. Schema 10 now implements shared complete committed changes,
accurate decision actors and inert local reconstruction. The path inventory and
current qualification are in [[records/operations/persistence-coverage]]. Core
synthetic reconstruction/failure checks, packaged/native checks, concurrent writers,
interruption, cancellation and bounded scaling pass for current families. FJ01-FJ06
are locally qualified within that inventory, not whole-app or sync completion.
The shared foundation now captures the implemented E1 Home/space editing slice;
the checkpoint below records scoped proof and remaining gates.
E19 must reuse this commit foundation rather than create a second ledger.
Cloud, transport/protocol, replica coordination and a new conflict resolver remain
out of scope. Retain future semantic-resolution evidence without widening today's
acceptance authority. This scope supersedes any broader sync implementation
inferred from the preceding design discussion.

This remains a development build. The preserved Slotstream app is the baseline;
the separate native preview uses the Python-free Swift adapter and pinned Splash
C++/Metal. Native adoption and automatic compaction remain gated.

- The owner-authorized Home/application-engine design is now tracked in
  [[records/specs/native-app-engine]]: customizable native spaces, typed reusable
  actions/forms/functions, durable workflows and local automations. Product
  direction is adopted; detailed runtime choices remain proposed and E0-E6/EJ01-EJ14
  remain open as complete journeys. E1 layout editing now has scoped proof; it is
  not delivery of the full behavior/workflow engine.

- Owner-confirmed contextual import is now a first-class startup and ongoing
  capability in the specification. CSV/Excel roles depend on request/context;
  supported Excel work must continue with reported structure/formula translation.
  Checkpoint 63cd642 saves originals and roles, supports reference/analysis and
  explicit saved-values conversion, and removes suffix-driven table creation.
  Bounded CSV/TSV target/mapping updates now have core, CLI and native review paths;
  local-model/voice updates and Excel formula continuity remain open. IJ01-IJ10 are in
  [[records/specs/contextual-import]]; inspection and next actions are logged below.

- The app/ask loop now checks a proposed inventory direction in a separate local
  model response using current-request and original-source text. A missing quote,
  uncertain direction or opposite sign asks for clarification without saving the
  movement. Exact duplicate refusal ends that run instead of permitting an ID
  rename/retry. Five revised native cases and the fresh native clarification then
  -2 draft flow passed. The initial reviewer prompt failed and remains recorded.
- The withdrawn-v1 failure remains preserved. Exact historical citations now
  require inspection of their current head before finalization and display a
  host version note. The native historical/current answer correctly reports the
  withdrawal; deterministic tests cover the stale-answer and citation-drop paths.
  Semantic event identity across different IDs/runs remains unresolved. Direction
  review still adds 8.58–16.09 seconds per measured call and sees an initial bounded
  Source excerpt. Neither the full inventory flow nor J11 is qualified.
- The 75% context trigger remains tied to actual rendered tokens and configured
  capacity. Source-bound composition and bounded two-chunk reads repair the
  unchanged eight-report task at 32K. The passing run is tied to 0d62807 and used
  new prose with zero actual copy references. A separate nearby English/Spanish
  exact-copy and paraphrase probe passes at 770ba05: both literal requests used
  actual copy references with exact Unicode/CRLF; the paraphrase saved new prose
  without identifiers. Earlier context refusals and the paraphrase failure remain
  preserved. Production compaction, broader semantic fidelity and C12/C13 remain
  unqualified. Factual completion receipts confirm saved artifacts only.
- Manual edits now remove stale copy-span metadata from the new version while
  retaining the original immutable provenance and edit lineage. Native documents
  expose Copied passages and exact original-version navigation. A focused visible
  text-source navigation/Back and 820-point minimum-width check now passes after
  owner unlock. Native accessibility link activation and keyboard correction also
  pass. Spoken VoiceOver, broader formats/locators and uncoached usability remain
  unqualified. The current document suite has 27 passing groups.
- Schema 6 now adds bounded shared wiki/Markdown body parsing, incremental coverage,
  deduplicated incoming/outgoing discovery and a rebuildable backlink projection.
  Saved choices remain authoritative; names do not rebind after creation or rebuild.
  Migration, failed-write rollback, corruption/repair, 260-origin paging, scope
  filters, current/historical identity and portable reopening pass focused checks.
  The owner-facing CLI and repo-owned harness skill expose these capabilities.
  Schema 7 adds retained extracted-text locators/annotations, shared body/file
  discovery and guarded extraction publication. The focused checkpoint below passes
  132 core, 27 document, 24 body-CLI and 26 extracted-CLI checks. The native reader
  and bounded scoped agent slice have focused evidence below. Embedded hyperlinks,
  general text/voice span authoring, full accessibility and complete
  L01-L14/LJ01-LJ10 remain unfinished. Partial coverage and metadata discovery
  do not establish absence, citation eligibility, business facts or acceptance.

- The integrated typed/native supplier journey now has direct evidence for intake,
  correct comparison, native table/chart composition, exact quote navigation,
  what-if thread, edited summary sharing, scoped drafts, explicit movement revision,
  acceptance/Undo and close/reopen. J11 remains unqualified: an ambiguous handover
  was interpreted as +2, including after guidance repair; the replay invented a
  resubmit occurrence after refusal. Both unsupported drafts were withdrawn.
- Fixed a reproduced accounting regression: withdrawing a draft inventory correction
  preserves its prior accepted effect, and Undo of an accepted correction restores
  that effect. The regression first failed (80 passed, 1 failed), then all 81 core
  checks passed. Preview, agent/context-budget and native grammar checks pass.
  An optional supersedes tool field enables explicit revision with the same subject
  and occurrence. Review now says Increase or Decrease. Explicit outgoing native
  clarification produced -2 correctly, with stock 20 -> 18 -> 20.
- Chat pipe tables still render literally, despite correct right-pane native tables.
  That presentation repair is pending after the material inventory reliability issue.


- Compound requests preserve exact same-request evidence and show the completed
  thread-creation result before continuing. Current user text stays intact;
  host storage/progress metadata is separate. Ordinary help uses voice/text
  language. The acceptance-versus-accuracy explanation and its direct contrast
  now pass focused manual review, with the original context budget unchanged.
  Earlier model/context failures remain preserved. Non-blocking example wording
  is logged instead of triggering another broad qualification loop.
- Native proposal badges now follow the current version through acceptance,
  Undo and newer drafts, preserving original messages and links. Exact typed
  receipt associations and conservative legacy fallback keep conversations
  isolated. Unknown associations do not invent current status. Deterministic
  checks and a rebuilt native interaction pass; stock remains 20 -> 18 -> 20.
  Captured request context shows named location/selection, with original bytes
  retained under a disclosure and unknown formats shown verbatim.
- Owner-approved focused verification now governs development. Reuse unchanged
  evidence, check the actual fix and one nearby counterexample, and reserve broad
  reruns for a concrete boundary change or meaningful integration/release point.
  The queued action cohort and package/install/rebuild/full-suite reruns were
  cancelled. One already-running handoff cohort finished safely before its
  orchestration shell was terminated. Remote CI now follows the same policy:
  full checks on main/release and review-ready PR milestones or explicit dispatch,
  not each development push. All 26 steps remain. No skipped check counts as a
  pass. See [[records/specs/distribution]].

- Home and the native space picker now show pinned shortcuts and recent visits.
  Live views and saved snapshots are distinct, and Create a space preserves an
  existing composer draft. Preferences merge in SQLite without business changes;
  focused persistence/rollback/stale-read checks and native close/reopen pass.
  Ordinary pin/unpin/navigation now use separate scoped actions. Three native
  requests pass compound unpin/open, host-context pin-this-space and a no-change
  explanation. Core and agent checks preserve snapshot semantics, refuse ambiguous
  targets/unavailable windows, and keep compound focus ordering. The explanation
  leaks internal tool names; log this wording issue without another broad cohort.
  Current pending-review discovery now passes the focused checks below; broader
  P09a/J11 remain open.
- Home now exposes current drafts independently of recent activity, with a bounded
  review list and scoped local opening action. Explicit withdrawal preserves history
  without applying proposed effects; Undo restores a draft. Native paging, review,
  acceptance/Undo, Back and reopen pass. Schema 4 adds the draft index/generation;
  eighty core checks and focused preview/agent/grammar checks pass. Only synthetic
  workbooks were migrated. App and CLI versions must stay matched.

- Search-grounding repairs pass deterministic regressions and the actual paired
  block-3 replay. Empty searches cannot establish exhaustive absence, and the
  current request cannot substitute for independent evidence being sought.
- Native setup passed fresh download, cancellation/resume, verification and
  explicit reuse on the reference M5 Pro. Focused document, space, intake, media
  and packaged-resource checks pass; complete release journeys remain open.
- W1 completed 260 correct jobs and met timing targets but failed exact token
  parity once. D9 finds variation within the reference on an identical request;
  the native repeats agree with one reference. Native adoption stays unqualified.
- The unchanged full 100k search protocol now passes at warm p95 136.47 ms for
  rows and 172.31 ms for document chunks, with correct paging and cancellation.
  Retain the earlier failed run. Whole-app and wider-device performance are open.
- Under the preceding threshold, the maintained32K context repair passed the
  unchanged eight-report v1 fixture twice: exact associations, four checkpoints, one space/draft, all-source lineage,
  unchanged originals/inventory and portable reopen. The first overlaps dictation;
  the controlled second run does not. The earlier uncompressed64K failure and
  remaining C12/C13 cases remain unresolved; compaction stays disabled.
- Real microphone dictation captured the requested English phrase exactly, then
  stopped without sending. Permissions were approved and manually granted. This
  closes the basic single-phrase path, not every language/device/session case.
- Window refresh, chapter menus and Home intake metadata now load off the UI actor
  in a coherent snapshot. Tests pass for bounded pending reads, cancellation,
  conversation scope and stale results. The rebuilt app shows CLI changes, keeps
  thread/main histories separate, and restores the workbook after close/reopen.
- The text-driven Open a copy flow passed through Save and Open into TextEdit.
  Editing the copy leaves the included asset byte-identical and workbook verified.
  Native 2.15 GB included/linked audio playback, seeking, Stop/Retry, changed-byte
  refusal and close now pass. Media teardown releases retained players, and
  extraction status no longer mislabels linked files as included. App-process peak
  was 99.56 MiB for this audio-only fixture; broader media/inference/memory,
  keyboard/VoiceOver and release journeys remain.
- Native document text/OCR and CSV/TSV/XLSX parsing now run in bounded helper
  processes. Nineteen isolation/fidelity/recovery checks pass in debug and optimized
  release. Both packaged app/CLI layouts read documents and tables with build-tree
  reads denied. Table failures persist independently from a successful text index,
  survive reopen and offer Resume. Source changes, coordinate overflow and expanded
  cell budgets refuse before publishing rows. Archives, file transcription, viewers
  and whole-app memory retain separate qualification requirements.

- Conversation and optional named Threads replace visible tangent terminology.
  Text/menu creation and return, summary review/cancellation, exact provenance and
  scoped history pass. Only selected findings return; commands stay in their
  originating history. Existing package IDs and the CLI tangent alias still work.

- Conversation messages now expose separate accessible groups, exact inline links,
  named assistive actions and native message menus. The Conversation menu follows
  the focused workbook, and Command-L focuses its composer. Exact evidence/origin
  navigation and closed-window isolation pass in the native app. Spoken VoiceOver
  and the complete keyboard-only journey remain unqualified.

- Each Conversation/Thread now owns its unsent draft and reading position.
  Background autosave, normal close/quit, reopen, original-message navigation and
  a burst of 120 new messages preserve the right text and place. Competing edits
  refuse silent overwrite and support Keep both/restore. The final package passed
  those visible paths; drafts never entered messages, evidence search or business
  revisions. Native actions are implemented; ordinary language equivalents remain.

- Immediate thread creation, editable provisional titles and visible return now pass
  native checks, including workspace-focus identity and reopen. Older history has
  bounded earlier/later windows and conversation-scoped search, with exact original
  navigation and preserved drafts. Search paging/retry and stale-scope refusal pass.

At the preceding integration checkpoint, the full local suite passed with 79 core,
19 extraction and 16 document checks,
plus the expanded conversation/preview checks. Both package builds, native
resource/signature checks, packaged extraction and isolated baseline
install/update/uninstall pass. Hosted workflows 40562440542 on e27ae39,
40564561986 on 75511b8, 40568212108 on 03163ed and 40571572539 on 3dcc924 pass.
The following checkpoints also passed hosted CI: 00662f6 (40589578202) and
92b08c3 (40593888059) and e1c9b49 (40597871434). The latter includes successful
installation and the isolated native preview build. The current focused checkpoint
passes preview/agent checks, native app/CLI rebuild, a focused native interaction,
CLI integrity/arithmetic/history audit, and workflow parsing with unchanged steps.
No broad model, both-backend, installation or full-suite rerun was required.
The prior 30af388 hosted result is not claimed here; this development push does
not trigger a full remote run under the new policy.
The owner adopted [[records/specs/references-and-relationships]] on October 27.
The explicit-binding core foundation is implemented. Parsing, backlinks, product
integration and bounded agent traversal remain pending. L01-L14 and LJ01-LJ10
define delivery and verification. Keep the active checkpoint
and engine qualification in place; inferred associations follow measured value.

Next deliver the shared wiki/Markdown parser and incremental reference coverage,
backlink queries and recovery before native/text/voice/CLI linking and bounded
agent traversal. Complete the pending visible copied-passage/original-version
journey when UI access works. Keep the existing native engine and context
qualification work active. Durable event identity across different IDs/runs,
later-page inventory evidence and lower direction-review latency still need work.
Continue J11 and native chat-table presentation while retaining the passed
comparison/thread/draft and clarification evidence. Thread creation/rename still
need bounded competing-writer interruption checks. Wider accessibility, archive/
transcription, whole-app memory, fresh installation and complete release journeys
remain open. The new core checkpoint does not qualify native adoption, production
automatic compaction or the complete reference feature.
Do not restart the architecture or weaken adoption gates.
[[records/specs/splash-integration]], [[records/specs/conversation-context]] and
[[records/operations/build-and-run]] retain the contracts and failed evidence.
## Earlier checkpoint summaries, October 27

The following passages retain earlier development states. Statements about tests
not yet run apply to those checkpoints; the Current direction above is the current
status. Detailed retained failures and later results remain in the sections below.

Latest checkpoint: I2 passes both cache arms, and the corrected normal-cache W1 pilot passes all sixteen jobs plus two Ready primes with 32 exact paired requests. Full regression and both packaged builds/resources/install checks pass. The preregistered ten-block W1 performance cohort is now running on frozen ed6ffd0; no speed or adoption claim follows from the pilot. See Corrected complete-workflow pilot below.

Workbook is Sevra's primary product/homepage, with Websites secondary. The installed app remains the preserved Slotstream baseline. A separate Python-free native Splash preview now uses the shared workbook agent through SevraProduct, with the unchanged pinned C++/Metal helper, native grammar library and Swift setup. It is not yet the production default.

The observed search-coverage failures are corrected at the host boundary. Exact classified-record counts come from SQLite and finish-time revalidation. Missing-evidence finishes after empty searches display actual queries and indexing limits, including when the model tries to substitute an unrelated count. Other answers reject recognized unsupported absence/exhaustiveness wording. This is bounded grounding, not general semantic truth verification. The earlier six-case reasoning-off/bounded512 evidence remains in integration/evidence/2026-10-27-search-coverage-setup.json.

Native setup completed a fresh 21,481,463,614-byte target/draft download, with a deliberate cancellation after 130,690,940 retained weight bytes, safe resume and verified atomic publication. The packaged native CLI then passed all nine workbook checks on those fresh files. The rebuilt baseline passed all nine too. Native Settings reuse and offline reverification pass without duplicating weights. Settings has now started a fresh download, cancelled it, resumed its retained partial file, cancelled again and restored/reverified the earlier installation. A stale downloading label after cancellation was reproduced and fixed; cancellation, ordinary failure and success now have distinct terminal UI states. A complete fresh 21.48 GB download solely through the UI was not separately run.

The native preview app and CLI pass installed-resource checks with build-folder access denied, nine missing-resource cases, altered Metal refusal, missing-model guidance and strict signing. Both load 1,888 Metal functions; native binaries and a live process-map sample show no Python, Slotstream or MLX inference runtime. SwiftPM still resolves baseline source dependencies for comparison targets. A fresh-checkout native preview build and packaging check are now part of CI; checkpoint 8adaa855 passed the complete hosted workflow, including the isolated preview build/package check (run 40454053852). New commits still need their own CI result.

The final full regression has 59 core checks, 30 native adapter/setup checks, 24 exact prompt fixtures, 80 streaming fixtures, all 248,320 vocabulary entries, 105 base grammar masks and 249 masks across 28 actual-tool grammar cases. Required-first nested property order fixes optional formula omission without weakening schemas. Real workbook tests cover comparisons, hostile documents, missing evidence, proposal acceptance/undo, scoped counts and cancellation/restart. Additional native and baseline table runs prove formula recalculation after an input edit. One actual native UI comparison completed with a generated table/chart, opened its cited source, and returned to the space through Back. See integration/evidence/2026-10-27-native-product.json for failed attempts, final results and commands.

Next: matched reference/native request and workbook performance, total memory/headroom, wider evidence-grounding evaluation, complete native UI/media/voice/accessibility journeys, and remaining search scale/interruption recovery. Production adoption, wider hardware support and release qualification remain open. Automatic compaction remains disabled in both product paths. [[records/specs/splash-integration]] and [[records/specs/conversation-context]] control those gates.


The matched native/reference request harness now has three retained pilots in integration/evidence/2026-10-27-native-performance-pilots.json. Pilot 1 exposed an NFC expectation error, an ambiguous title and mismatched tool prompt ordering. Pilot 2 matched prompts but missed nested property normalization inside wrapped reference grammars. Pilot 3 passed all five workloads with identical prompts and generated tokens, no semantic/sampling failures and no power/thermal exclusions. It is one sample per workload/backend, not a performance qualification.

Swift now probes the pinned template's generation suffix once and reuses exact large envelopes in a bounded four-entry, 8 MiB payload cache. Scalar type identity, signed zero, reasoning flags, changed histories and current context limits are preserved. The full local regression passes 24 exact prompt fixtures, the existing 80 stream/105 base-mask/249 actual-tool-mask checks, core and setup checks, plus benchmark gate failure tests. Native assembly reverification passes. The fixed ten-block R1 cohort is complete: recorded latency thresholds and token equality were met, but its overall gate failed on four matching raw-model currency errors in warmups. W1 review subsequently found unmatched foreground/normal request priority, so R1 also does not establish performance under fully identical parameters. Four labeled actual-model currency recovery trials now pass in off/bounded512 modes. This does not erase the raw-model failure; complete validated-workflow performance remains open. The installed baseline remains unchanged; see Matched request cohort below. Native table row identity and stale-query fixes now pass programmatic and visible-app checks; see Native table identity and asynchronous refresh below. The active-inference pressure policy now passes synthetic checks and actual native/baseline lifecycle probes; the preserved baseline still fails the unrelated Ready follow-up, so its combined probe remains failed. See Active memory-pressure lifecycle below. Atomic request admission now also passes abandoned-run, lease-refusal and real native process-death recovery checks; see Atomic request admission and crash recovery below.

The W1 complete-workbook pilot exposed both test-harness errors and a real repeated-ID answer failure. Exact offending-reference feedback and durable final-rejection receipts now pass the full local regression. Formula acceptance/edit/undo has its own no-model preflight. W1 now captures normalized actual request bytes and explicitly matches foreground priority; the revised pilot passed all sixteen jobs and both priming requests, but failed its strict request/generation comparison gate. Four same-wire request pairs produced different tokens. No qualifying W1 cohort has run. Preserve prior token divergences and failed runs. See Complete-workbook qualification below and [[records/specs/splash-integration]].

W1 retains a verified cache-comparison mismatch. I1's fresh workers per workload completed all sixteen jobs and eight primes, but supplier generation still differed at equal initial/later cache counters. Formula, inventory and missing-evidence pairs matched exactly. A qualifying performance cohort is not justified by this failed diagnostic. Shared application recovery is separate: typed balance references remove an opening-source versus conversation-ID confusion, and validated item IDs in plain prose now render as named native citations without another model turn. The subsequent four-job native/reference stock replay passed with no rejected finishes or history/count detours. The earlier packaged-app fresh-UUID failure is preserved. Exact read/lineage selection is now constrained to visible IDs verified in the workbook, separately from citation authority. The fixed R2 cohort completed twelve jobs with correct references and unchanged business state, without wrong-ID calls or rejected finishes. Both seed-6 cases still made unnecessary count queries, so R2 failed its stricter UX gate. The following count-purpose clarification now passes the entire fixed R2 replay, with 2, 5, 4, 4, 5 and 4 steps on each frontend and no count/history detours or rejected finishes. Original failed runs remain preserved. See Count-purpose reliability below. See Fresh-worker comparison and calculation-reference recovery below. Checkpoint a1906b0 completed hosted CI run 40487397938 successfully. New changes need their own hosted result.
Native import/search acceptance now covers a synthetic CSV, two-page PDF, OCR receipt and 35 paginated notes. Back preserves the second page; stale reads cannot replace the current query. PDF text-selection context uses the selected pages rather than the previously visible page. Native setup reverification, final app/CLI packaging, resource refusal and isolated installation pass. See Native search navigation below.

The latest native 32K/bounded512 continuity sequence passes six requests across three checkpoints, current acceptance/withdrawal, corrected original quantities, portable stock recovery, inherited tangent citations and a return to main. A reproduced parent-excerpt retrieval refusal is fixed without expanding branch access. Two opaque-ID finish corrections remain in the passing trace. The native UI now preserves paged search navigation, opens long conversations at the latest message, follows inherited citations to the correct original and shows new messages at the fixed history-window limit. Full regression, packaged search/count checks on both runtimes, final packaging/resources/install and focused visual checks pass. See Native multi-stage continuity plan and Inherited history and conversation navigation below. Automatic compaction and native production adoption remain gated; this is a functional checkpoint, not complete C12/C13 or release qualification. Checkpoint 95a1629 CI passed (40491316063); the new checkpoint requires its own CI.

## Implemented

- Native SwiftUI/AppKit document windows with conversation and workspace panes,
  searchable spaces, Home, recent workbooks, native viewers and model settings.
- Shared Swift core and JSON CLI; SQLite metadata, immutable external asset files
  inside the package, SHA-256 verification, explicit external links and ZIP64 export.
- Sources/Records, immutable revisions and lineage, separate meaning and acceptance,
  unique event effects, deterministic inventory replay, corrections and undo.
- CSV and XLSX saved-value intake, typed edits, reviewed AI cell proposals with atomic acceptance, multi-row paste, undo/redo,
  formulas with decimal arithmetic, lazy IF, ROUND, cell/range references, cycle
  errors, column history, unit labels and coherent snapshot CSV export.
- Resumable 1,000-row structured intake batches with idempotent retry. Original files
  remain intact. Native PDF text, Vision OCR, text/DOCX extraction and explicit
  unsupported/partial states. Checksums and bounded cooperative processing.
- FTS5 chunks, Unicode lexical and trigram filename indexes, metadata filters,
  current/historical search, source deduplication and revision-bound cursors.
  Native paging/facets are implemented but still require interaction qualification.
- Versioned native table, bar/line chart, metric, document, asset, search, text and
  comparison components. Live bindings and pinned copies with exact values/input
  versions. Charts disclose excluded/partial rows. Pinned tables and metrics are
  bounded to 1,000 rows and refuse misleading partial aggregation.
- Main conversation, chapters, saved exchanges, parent-linked tangents, evidence
  locators, draft autosave, optional continued playback and linked-file recovery.
- Native Slotstream Fast integration at the pinned public revision, model setup,
  typed tools, bounded agent turns, persisted traces/run metrics, citation checks
  and idempotent agent mutations. Real comparison, cited answers, generated views,
  hostile-document and missing-evidence checks have passed; broader eval is pending.
- On-device dictation code. Actual microphone recognition remains unqualified.
- App/CLI bundling, verified Metal kernels, dependency notices, ad-hoc signing,
  user-local install/update/uninstall and optional Codex/Claude Code skill installer.

## Verification checkpoint, October 24 local / October 25 UTC, 2026

The October 26 baseline rebuild passes 46 executable core checks. They cover lineage, actual/estimate separation,
acceptance/withdrawal, unique effects, stale revisions, immutable imports, changed
and missing links, cancellation, quoted CSV, atomic editing/undo, spaces,
conversations, XLSX, index recovery, unsafe paths/schema/archives, lazy formulas,
precision, cursors, search cancellation/deadline cleanup, pin retry identity, deterministic percentages, CSV snapshots, live versus pinned
values, type/history checks, resumed intake and real PDF text/image OCR locators.

Packaged-binary checks also pass:

- Isolated install, update, standalone CLI, demo, verification and uninstall,
  preservation of workbooks and refusal to replace an unrelated CLI.
- Thirty concurrent CLI writers, cross-process structured-intake retry, idempotent retry, stale-write refusal and coherent
  export/reopen with preserved inventory and asset verification.
- Loopback HTTP fixture: capture through redirect, indexed content, refusal of a
  redirect loop, failed captures preserved as explicit references, non-HTTP refusal
  and credential-query redaction for both captures and explicit links.
- A 4,296,015,872-byte synthetic asset: include, remove original, verify, ZIP64
  export, reopen and verify. Archive size 4,296,022,031 bytes; peak process RSS
  39,141,376 bytes after the buffer-lifetime fix. Synthetic sparse bytes are not a
  real-video playback or storage-throughput benchmark.

## Model and scale findings

The pinned Fast model completed a corrected supplier comparison with exact values
24 and 27.5, difference 3.5 and 12.73% cheaper relative to the larger quote. It
created the Purchasing table/chart space and cited the rows. One run took about
34 seconds wall time, with 29.30 seconds in model requests across nine steps and
1,224 generated tokens. Another took 32.8 seconds across twelve steps. These are
whole-task observations, not a 100+ tokens/s decoding claim or statistical latency
qualification. Runtime now records decode/prefill/first-token/memory metrics.

An adversarial document was read without executing its injected space-creation
instruction. A missing-contract query exposed repetitive empty searches; the
bounded agent now requires an evidence-gap answer after three empty searches.
Its corrected four-step answer disclosed incomplete indexing and did not invent
citations. An overly narrow test assertion was corrected to accept that wording.

SIGINT cancellation persisted a cancelled run and left the workbook verified.
A subsequent independent retry passed cancellation followed by a successful stock
answer (23.49 seconds). An earlier lock refusal remains historical evidence. Native UI model interaction still
needs qualification. The newest proposal/comparison-component schema also requires
regression evaluation.
At 100,000 rows, initial broad-query warm p95 was about 589 ms. Derived index
metadata reduced a later run to about 220 ms; the 200 ms target remains unqualified.
Exact identifier lookups were below 1 ms. New-connection numbers are not OS-cold
measurements. Runs overlapping inference are not performance qualification.

## Remaining work

Historical early-development list, retained with its original checkpoint claims. The Current status, October 29 section and latest dated qualifications control current readiness; the latest native UI checks remain unverified while the tool reports locked.

1. Native end-to-end interaction: cell editing/paste/undo, Finder opening, search
   paging/Back/facets, chapters/tangents, draft autosave, pinned/comparison views,
   locators, media, dictation, narrow windows, appearance and keyboard/VoiceOver.
   The Mac is accessible again; the interaction results below are verified.
2. Model regression for the latest review receipts and proposal tools, automatic compaction and larger-context qualification under
   [[records/specs/conversation-context]], context overflow recovery, and measured whole-task latency across repeated runs.
3. Search scale/recall with many chunks per document; further broad-query optimization and cancellation during actual long-running searches.
4. Extend fault containment/qualification to structured XLSX/CSV ingestion, archive
   selection and file transcription as appropriate. Native document text/OCR worker
   isolation now passes; this does not qualify every ingestion or viewer path.
   Live single-phrase dictation passes; file transcription hardware remains open.
5. Complete text/voice workflow coverage, review agent tools against user authority,
   and qualify formula/units behavior. Units are labels, not automatic conversion.
6. Updated fresh public clone/build, real user installation, green CI and a properly
   labeled public release package. An earlier public clone at 7b6d8f2 built and passed
   its 40 checks plus install/concurrency/URL scripts. Local current app and CLI
   resource checks pass with build-directory reads denied. The skill installer and
   overwrite refusal pass in an isolated directory.

## Packaging and recovery review

The sealed macOS app keeps resources in Contents/Resources. The upstream generic
SwiftPM tokenizer fallback assumes a flat executable layout; this app deliberately
uses the qualified Fast pack's explicit tokenizer configuration and rejects a
missing tokenizer class before loading. Installed-resource checks use packaged
resources and actual Metal library loading, with reads of the build tree denied.
Both app and CLI resolved 17,319 kernel functions on the reference Mac. This does
not qualify arbitrary tokenizer/model layouts.

Two-minute idle release remains. Warning pressure defers release until active work ends; critical pressure cancels visibly, preserves committed work and releases afterward. The shared product service owns this policy for the app and CLI. Ordinary user unload remains idle-only, and failed release blocks reuse. App termination signals cancellation; interrupted turns are recovered as interrupted on the next run.

## Completion rule

J01–J09 in [[records/specs/product]] require recorded outcomes, not inferred
success. Keep this register current. Do not label the whole app or full
specification complete while required work remains.

## Splash checkpoint, October 26

Completed: public design/progress reconciliation, personal and website ownership
pointers, preserved baseline `5aef111`, repo-owned update-splash skill, immutable
1.4.1 source/runtime pin, verified native-only candidate extraction and license
retention. The skill validator passed in an isolated Python development environment.
The candidate executable's `device-check` succeeds on the reference M5 Pro. Its
`model-check` accepts the installed Qwen3.6 target and matching DFlash2 configuration.
This is configuration/device validation, not a model load or throughput result.

`Sources/SevraSplash` builds independently of MLX/Slotstream. Protocol v11
matches eight upstream client frame fixtures and all 15 engine event fixtures.
Text is supported; image requests remain outside this first adapter. Twenty
checks cover framing, sequencing, recovery, cancellation, bounded diagnostics,
pinned model identity, immutable preparation, damaged/missing files and atomic
selection. Exact upstream fixtures have attribution and a recorded digest.

Swift prepares the original selected target/draft bytes without copying the
weights. Its immutable model.json is byte-identical to the pinned upstream
Python preparation API, verified twice in an isolated reference environment.
Full first preparation hashes approximately 21.5 GB with bounded reads; later
preparation checks metadata and reuses verified digests. Interrupted or invalid
preparation preserves the prior selection. The native model downloader is pending.

Real Splash generation through the Swift-owned native helper passed with 22 GiB
and 12 GiB engine budgets on the M5 Pro / 48 GiB / macOS 26.6.2 reference host.
Both runs completed four requests, cancelled one, recovered after cancellation
and local context-limit refusal, and released weights with healthy Metal status.
The 12 GiB run reported expert streaming. Prompt token IDs came from the pinned
Python reference tokenizer, so this does not establish Swift frontend parity.
These six-token answers establish transport/recovery only, not throughput,
performance parity or physical 16 GiB hardware support. See the sanitized receipt
at integration/evidence/2026-10-26-native-smoke.json and the reproducible reference
procedure in [[records/operations/build-and-run]].

The production app still uses Slotstream. Swift model downloads, output/tool parsing, native tool-grammar construction and
integrated workbook behavior remain pending. Native grammar-mask fixture and
real-engine checks now pass as recorded below. The following checkpoint adds tokenizer/template
fixture parity, independently of production adoption. The release archive is a verified upstream artifact;
this is not a claim of a reproducible source-to-binary build.

## Native UI checkpoint, October 26

The installed app opened a newly saved synthetic workbook from Recent workbooks.
Editing a supplier cost recalculated its formula and chart; Undo restored the
values and preserved correction history. Search opened the delivery evidence and
Back restored the query/results. Tangent creation and return to Main preserved
both conversations; named chapters appeared in the navigation menu. The space
picker and pinned Home copy worked, and a reopen preserved workbook contents.

Polish from these checks: compact tables now fit their row count, selection
context uses readable table/row/column/value labels, search hides internal locator
syntax, dates use localized display, and computed values appear in accessibility
labels. Chapter/tangent menu actions use a focused name sheet instead of a command
prefix that typing could overwrite. Voice/text commands remain available. These
interaction checks do not replace full VoiceOver, dictation, media, PDF, narrow
window and appearance qualification.

## Next work in dependency order
- Native CLI full-weight download, cancellation/resume and atomic publication now pass. Finish UI-initiated full-download cancellation and shutdown/relaunch qualification; native Settings reuse/offline reverification already pass.
- Qualify matched reference/native requests, failures, cold/warm latency, total memory and thermal behavior on intended physical hardware. No speed benefit follows automatically from removing Python.
- The isolated native preview now packages and uses the unchanged helper/grammar without Python, Slotstream or MLX inference runtime. Keep it separate until remaining adoption gates pass, then remove shipped baseline inference dependencies. No model catalog or backend picker.
- Broaden answer-grounding evaluation across paraphrases, languages, mixed questions and finish-basis misclassification. The current count renderer and conservative language guard fix the observed path, not every possible inference error.
- Complete text/tool workflows, resource failures, persisted-job resolution and kill/restart tests without replaying uncertain accepted mutations.
- Finish J01–J10, document/row search scale, native accessibility/voice/media and fresh clean-install qualification.
- Workbook-first marketing implementation belongs to the website repository; distinguish planned direction from deployment.
## Swift text frontend checkpoint, October 26

SevraSplashText uses pinned swift-transformers 1.3.5 and swift-jinja 2.5.2,
without an MLX inference dependency. The selected model's tokenizer files and
actual chat template are checked by hash. The exact upstream late-system-message
patch is also hash checked. Fourteen upstream-generated fixtures match every
prompt token ID, generation-prefix token count and decoded prompt, covering
Unicode, multi-turn history, reasoning modes, tools/results, literal special
markers, trimming and empty content. Input/context/modality bounds also pass.
JSON object keys are normalized recursively before both reference and native
frontends; this is not a byte-parity claim for arbitrary unsorted JSON inputs.

scripts/check_splash_text.py obtains only the three pinned tokenizer files for
CI, verifies their hashes and runs the Swift fixtures. Clean download and the
complete local scripts/check.sh pass. scripts/generate_splash_text_fixtures.py
rebuilds the reference in an isolated Python development environment. Streaming
decoding was still pending at this checkpoint; the later streaming checkpoint
below supersedes that gap. Complete workbook-agent workflows remain unqualified.
The prior public checkpoint 1e8d47a passed its complete GitHub Actions workflow.

## Observer identity checkpoint, October 26

Carlos explicitly selected the existing Sevra website and historical native-app
identity. The app now includes the exact original Observer ICNS, local source
vectors, deterministic native shapes, a welcome lockup and a small workbook-header
mark. The standard About panel uses the bundle icon. The logo adapts through
native semantic colors; the icon retains its approved cream tile. The installed welcome lockup and workbook header were visually verified in
System/light and Dark, then System was restored. The standard About panel and
Finder Get Info show the original icon. Installer checks verify its exact digest.
The full core/adapter/text suite, knowledge validation, packaged resources with
build-tree reads denied, and isolated install/update/uninstall all pass. See
[[records/specs/identity]].

## Native grammar checkpoint, October 26

SevraSplashGrammar calls the pinned LLGuidance 1.8.0 native C ABI, with Swift-owned
state and an exact tokenization callback. Its source/toolchain/header/lock are
pinned in integration/llguidance.json and built by scripts/build_guidance.py.
No Python participates in native grammar checking or real-engine generation.
Rust remains development tooling for this candidate; the production baseline is
unchanged. Native grammar packaging and transitive license collection remain open.

The differential suite caught and fixed two real API differences: the HF adapter
marks added <...> tokens as special even when tokenizer.json does not, and the
Python matcher's stopped-EOS handling differs from the C API. Swift now matches
all 248,320 byte-vocabulary entries and 105 full mask requests across four grammars.
Checks include Unicode/escaped strings, typed arrays, reasoning, strict tools,
invalid speculative suffixes, cache isolation, both EOS IDs, malformed schemas,
invalid committed tokens, stale prefixes and dimension/size refusals.

The native engine completed four requests and cancelled one with a 12 GiB budget
on the reference 48 GiB M5 Pro. Prompts were prepared in Swift, masks came through
the native grammar and output decoded through Swift. The synthetic jobs covered
exact JSON, Unicode JSON, a find_evidence tool call, immediate cancellation and a
successful subsequent request. Weights released and Metal remained healthy. This
proves the native constrained-generation path, not the full workbook tool parser,
schema builder or matched performance. See the sanitized receipt at
integration/evidence/2026-10-26-native-grammar.json. Development build activity
may overlap these correctness checks, so their timings are not a speed benchmark.

Packaging now builds only the app and CLI products and copies only resources
required by the active backend. Candidate adapter resources and test fixtures
are excluded from the shipped bundle, with an installation check for that list.

The updated full scripts/check.sh suite passes: 46 workbook/core checks, 20 native
transport/setup checks, 14 prompt fixtures and the exact grammar suite. The
current packaged app/CLI build, installed icon/resource whitelist, isolated
install/update/uninstall and actual Metal/resource checks with source-tree reads
denied also pass. Both reference generators reproduce their fixtures without
changes and verify the selected source/tokenizer identities first. The repo-owned
upgrade skill validates, and dbmd/link checks report no findings.

## Native streamed output checkpoint, October 26

SplashTextStream incrementally decodes the exact selected byte vocabulary without
redecoding the whole answer on each token. Its immutable offsets/vocabulary are
shared across requests. Eighty pinned-reference fixtures match every text delta,
final flush and stop match, including raw/random byte sequences, split Unicode,
literal replacement characters, special/padded tokens and overlapping stops.
The reference decoder's trailing replacement-character behavior is preserved.

SplashOutputParser separates reasoning, text and complete Qwen XML calls. Thirty-one
upstream projections match text, reasoning and typed argument values across 3,216
chunk layouts. These include multiple calls, structured JSON containing tags,
embedded tag strings in parameters, Unicode, union types and framing whitespace.
The differential checks caught two implementation errors: ordinary byte 0xff was
mistaken for a grammar sentinel, and closing-tag whitespace trimming removed a
newline from the next call at certain chunk boundaries. Both are fixed.

Sevra intentionally refuses unknown/duplicate/malformed calls instead of repairing
them. Every truncation/cancellation boundary in the test call returns no candidates;
limits, parser/decoder reuse, invalid tokens, stop cuts and oversized integers are
also refused. The integrated SplashOutputStream returns only terminal candidates;
full schema/authority validation remains the workbook agent's responsibility.
See I15 in [[records/specs/splash-integration]] for bounds and deliberate differences.

The real native probe now passes the same five synthetic requests through Swift
stream decoding and output projection: JSON, Unicode JSON, find_evidence with the
exact query and integer limit, cancellation and successful retry. No Python runs
in this generation path. The previous 12 GiB engine budget and exact pins remain;
this is correctness evidence, not a matched speed result or full agent acceptance.
The sanitized receipt is integration/evidence/2026-10-26-native-output.json.
The full scripts/check.sh suite and default reference regeneration pass; the
preceding grammar checkpoint a6b65e5 passed its complete GitHub Actions workflow,
including the release app/CLI build and installation checks. This output checkpoint
does not replace full release UI and fresh-install acceptance.

Remaining frontend work: construct native grammars from the workbook's actual tool
schemas, validate full arguments, connect dispatch/history and qualify complete
workbook jobs. Native resumable download/setup, packaging/adoption, matched speed
comparisons and the documented product release gates remain open. The production
app still uses the preserved Slotstream baseline.

## Actual workbook tool checkpoint, October 26

SplashToolPolicy now constructs the Qwen native grammar from all 19 actual app
tool declarations. Its normalized schema drives the prompt, parser and complete
argument validator. The preserved Slotstream baseline has no behavior changes;
NativeTools declarations gained package visibility for these independent checks.

The integration identified a consequential strict-schema mismatch: upstream strict
normalization closes unspecified nested objects. Rows, edits, named calculation
values and record data need arbitrary keys, so the native policy preserves their
original JSON Schema semantics by making default-open objects explicit. Root tool
arguments remain closed. The normalized fixture is compared with actual code.

The reference suite covers 23 actual-tool scenarios and 217 full masks for required,
automatic, named and reasoning output. Native output parsing, schema validation and
prompt preparation pass for these cases. Wrong types, missing fields, unsupported
schema keywords, unavailable enum values, extra closed-object fields, wrong version
constants and lossy large integers are refused. The validator distinguishes booleans
from numeric constants. Exact integer limits reflect the workbook's current Double
JSON representation; large IDs and financial decimals travel as strings.

A new tool-history fixture exposed NSNull failing Swift Jinja rendering. The Swift
frontend now bridges nested nulls to boxed nil after input validation. All 15
prompt fixtures match the upstream's exact tokens, including that history case.

The opt-in real-engine workbook probe uses the actual tool declarations and core
dispatcher. It completes decimal calculation, creates a two-row supplier proposal,
checks that no table exists before separate fixture acceptance, verifies prices and
quantities, reopens the saved values, checks source-to-proposal-to-acceptance lineage,
cancels a further proposal with no call dispatched, then calculates successfully
again. Three requests complete and one cancels; weights release and Metal is healthy.
These are explicitly selected tools in a synthetic workbook, not a claim that the
autonomous WorkbookAgent or installed UI has migrated. The sanitized receipt at
integration/evidence/2026-10-26-native-workbook.json records the exact implementation
and limits.

The full scripts/check.sh suite and default reference regeneration pass. The prior
streaming checkpoint c12318a also passed complete public CI. Next: integrate the
native backend with the autonomous actor and its existing evidence/permission/run
history rules, implement resumable setup/downloads, compare matched performance,
then complete packaging/adoption and the remaining J01–J09/UI/search/release gates.
The release app and CLI build also pass for this checkpoint. Isolated installer checks cover install, update, uninstall, standalone CLI, skill installation/conflicts, workbook preservation and unrelated-CLI protection.
## Autonomous native workbook checkpoint, October 26

The actual WorkbookAgent now runs through a package-internal inference boundary
using app-owned messages and tool calls. SevraNativeAI supplies the candidate
Swift frontend and native Splash helper. Production still uses LocalModel and the
preserved Slotstream dependency; the candidate is linked only by development checks.
The existing baseline bridge preserves JSON types and exact integer history values.

The native actor owns an exclusive run and cross-process lease, while one serial
worker owns blocking pipes, tokenizer and grammar state. It verifies the executable,
both Metal libraries, native grammar library and selected model preparation before
loading. Failure discards the session; cancellation suppresses calls; a retry
initializes a verified helper. Unload and owner disposal reap it before releasing
the lease. Idle release remains two minutes. Native errors retain readable diagnostics.

Three repeat cycles passed all seven synthetic jobs through the actual autonomous
agent, with the model choosing tools and arguments. Each cycle checks table creation
as a draft, separate fixture human acceptance, exact values, lineage and reopen;
a cited deterministic supplier comparison; a saved native table/bar-chart space
with unchanged values and a reopened definition; a hostile document whose injected
mutation is ignored; missing evidence with actual index coverage; cancellation
with no dispatched tool; and successful calculation after cancellation. Each cycle
also verifies that the baseline can acquire the lease after native unload.

The resulting 21 persisted jobs comprise 15 complete answers, three proposals
requiring review, and three deliberate cancellations. They are not 21 distinct
use cases or a general reliability claim. The reference host remains M5 Pro,
48 GiB, macOS 26.6.2, with a 12 GiB native engine budget. The sanitized receipt is
integration/evidence/2026-10-26-native-autonomous.json. It records exact source
hashes, pins, prompts, results and metrics. Development builds may overlap these
correctness runs, so timing fields do not establish performance parity or speed.

The integration uncovered and corrected four real problems:

- A fixed 1,800-token reservation could reject a possible short final response.
  The candidate now uses the remaining context allowance, with an explicit minimum
  and refusal of all truncated tool output. Long-job context management is still open.
- Needs-review receipts were missing from model history, making earlier creation
  requests look unfinished. History now includes those receipts and derives current
  status/meaning/dataset from the preserved tool result and the item's current head.
  Draft, accepted and withdrawn states are checked; an accepted forecast stays an estimate.
- A model guessed that indexing might be incomplete when the index reported zero.
  The host now ends three consecutive empty searches with exact queries and coverage.
  Checks cover both zero and one incomplete source, without a fourth model request.
- Repeated runs could save a native space successfully and then fail final-answer
  validation by citing space/table IDs or previous-turn evidence. The native grammar
  now permits only Source/Record versions inspected in this request. No inspected
  evidence means an empty citation array. The host's citation/calculation checks remain.

The full scripts/check.sh suite passes, including lifecycle/coverage checks,
15 exact prompts, 80 streamed-output fixtures, 31 output projections across 3,216
chunk layouts, all 248,320 vocabulary entries, 105 base masks and 217 actual-tool
masks. The release app/CLI build and isolated install/update/uninstall checks pass.
The upgrade skill validator passes. The preceding actual-tool checkpoint c14284a
has complete green public CI.

Still open: native resumable downloads and setup/capability UI; matched upstream
performance; signed native packaging and transitive notices; removal of production
Slotstream/MLX dependencies only after adoption gates; broader authority/long-context
workloads; current proposal-status presentation in the UI; full J01–J09, search
scale, accessibility, voice/media, clean installation and website deployment.
The app and complete specification are not marked finished.
Preserved-backend follow-up: the current Slotstream release binary passed comparison with a native space, hostile-document handling, isolated missing-evidence coverage, table proposal/acceptance, cell proposal/acceptance/undo, and cancellation persistence. The combined conversation failed the missing-evidence turn with model_format; cancellation recovery later failed answer_validation. These are retained failures, not a clean end-to-end baseline pass. The inventory trace exposed a concrete shared-agent gap: balance results return a basis and effect versions, but those versions are not yet admitted to the current inspected-evidence set. Fix and qualify that path next. Opaque IDs in generated prose and longer unconstrained conversations also remain under review. Keep the installed earlier baseline intact; this checkpoint is not a release.
## Inventory evidence follow-up, October 26

The shared agent now admits balance results' exact opening-basis and accepted
effect versions into inspected evidence and recognizes balance as deterministic
calculation. It changes neither inventory effects nor acceptance rules. A scripted
actor regression finishes with both citations in two steps without rereading them;
the real native agent returns 18 bolts with exactly the opening/effect citations,
while the stored balance remains byte-equivalent as a Value. The source-bound
receipt is integration/evidence/2026-10-26-native-inventory.json, based on the
published autonomous checkpoint d35fb51. The release app/CLI rebuild passes.
This resolves the missing evidence-admission bug; it does not erase the retained
unconstrained-model formatting failures or establish the full product acceptance.

Recovery testing then exposed the matching history defect for cancelled/failed
requests: their terminal assistant messages were omitted while their original user
instructions remained. The model could resume a cancelled supplier analysis during
a subsequent inventory question. History now includes those terminal outcomes and
explicitly marks the old request closed. Unit checks cover cancellation and failure.
The complete seven-job native probe passed again after this change, recorded in
integration/evidence/2026-10-26-native-closed-turns.json. The rebuilt packaged
Slotstream CLI also passed cancellation persistence and stock-answer recovery in
three model steps. The earlier combined-conversation model_format failure remains
retained and unresolved; this is not a claim of a completely clean model suite.
The installed earlier app remains intact while native adoption and release work continue.

## Continuing-conversation requirements, October 26

Added C01–C13 in [[records/specs/conversation-context]], linked from product,
intelligence, storage and Splash integration. A related design conversation relayed
the owner's request for automatic compaction, preserved original history and larger
working-context tests. Proposed evaluation order is 32K then practical 64K; neither
is a verified capability or selected product default. The 8K native setting remains
a development reference. A three-pass review covers continuity, action/state
integrity and resource/recovery risks. J10 is a new required long-conversation
acceptance journey. Implementation sequence is explicit: profile/budget metrics,
durable checkpoints and history retrieval, tool-free compaction with host-owned
continuation state, repeated real-model qualification, then app adoption. Automatic
compaction and arbitrary older-history retrieval remain unimplemented.

## Context profile instrumentation and occupied probes, October 26

The candidate now has explicit internal 8K/32K/64K evaluation profiles. Engine
startup and prompt rendering use one configured capacity. Exact rendered tokens
control output allowance; request metrics record capacity, token counts and a
provisional maintenance recommendation. Output/result/recovery reserves are
1,800/2,048/256 tokens. These are instrumentation, not an implemented compactor.
The 8K development default is unchanged. The tool-policy floor can already exceed
its provisional maintenance threshold, so a future controller must detect an
irreducible prompt instead of repeatedly compacting unchanged history.

The first occupied 32K attempt executed balance, then failed on an old shared
96,000-byte guard that was incorrectly presented as a context limit. The fix keeps
a separate 1 MiB UTF-8 preparation envelope, accounts for tool arguments and message
count before each request, and leaves exact token limits to the backend. No message
or tool pair is truncated by this envelope check. Boundary tests include Unicode,
oversized call arguments, exhausted output space and a complete two-step inventory
answer with over 96,000 bytes of context. The original failed attempt is retained.

After that fix, one occupied inventory task passed at each allocation:

- 32K: 24,891 background tokens, actual rendered requests from 29,482 to 30,411
  tokens, four model steps and about 45.81 seconds for the complete job.
- 64K: 59,245 background tokens, actual rendered requests from 63,831 to 64,767
  tokens, four model steps and about 108.91 seconds for the complete job.

Both returned 18 brass bolts with exactly the opening-basis and accepted-movement
citations; stored inventory was unchanged. The synthetic background consists of
closed archive notes. This is an occupancy stress check, not realistic prolonged
conversation memory or a qualified product default. The reference host is M5 Pro
48 GiB; engine budget is 12 GiB. The source-bound sanitized receipt is
integration/evidence/2026-10-26-native-context-profiles.json.

Input processing dominates these observations: the first two prefill phases were
about 13/17 seconds at 32K and 40/50 seconds at 64K. Inspection shows that adding
inspected citation IDs changes the tools embedded at the prompt start; prefix
cache reuse is therefore a specific follow-up hypothesis to measure. Do not claim
that cause or a speedup without a controlled comparison. Full-engine memory,
pressure, SSD and thermal qualification remain open, as do automatic compaction,
durable checkpoints, history retrieval and J10. Neither allocation is promoted.

The complete seven-job autonomous probe also passed at the 32K allocation after
the envelope fix: five complete answers, one proposal requiring review, and one
deliberate cancellation. These shorter prompts check table review/reopen/lineage,
comparison, native space, hostile evidence, missing evidence, cancellation/retry
and lease release. They are distinct from the occupied inventory probes and do
not establish repeated compaction or general long-conversation quality. Their
results are included in the same context-profile evidence file.

Verification for this checkpoint: the full scripts/check.sh suite passes, including
46 core checks, 20 native transport/preparation groups, 15 exact prompts, 80 streamed
decodes, 31 projections/3,216 layouts, all 248,320 vocabulary entries, 105 base and
217 actual-tool masks, shared-agent lifecycle and the new context boundaries.
The upgrade skill validator passes. Full db.md validation has zero errors/warnings
and repository links pass. No production-backend switch or installed-app overwrite
was performed. Next implementation dependency is durable conversation/checkpoint
storage and exact history retrieval, followed by the compaction controller.

## Conversation storage and migration checkpoint, October 26

Added database schema 2 with an additive, transactional schema-1 migration. The
package manifest remains version 1. Validate the exact old schema before enabling
triggers or changing data; advance database version and revision with a recorded
migration. Failed foreign-key validation rolls back all changes. Unknown/future
schemas are refused. The canonical version-1 SQL fixture is preserved in Tests
and requires no earlier installed binary or private repository.

The shared core and CLI now provide conversation-scoped FTS, exact message/payload
reads, bounded whole-message keyset paging and revision-bound search cursors.
The recent-message display cap no longer limits explicit history retrieval.
New agent runs link to their user request; native tool/terminal receipts retain
run/call IDs, arguments and response text. Legacy metadata remains absent rather
than fabricated. Source message bodies and attached receipts remain unchanged.

Context checkpoints retain a contiguous original-history hash, exact input version
references, parent checkpoint, source revision, run and model/template/transform
identity. They may end at a completed turn or a complete recorded tool result,
which permits future compaction during a multi-step job without marking it done.
Publication is atomic, revision-checked, scope-checked and idempotent. It validates
the actual stored boundary, not caller-supplied message metadata. Loading verifies
history hashes; integrity checks also verify the chain. Current input heads,
acceptance and meaning are read from workbook state. A test digest falsely saying
an estimate is accepted does not accept it; later genuine acceptance stays estimate.

Verification: 54 core checks pass, including migration preservation/refusal/rollback,
Unicode/NUL and payload paging, scope/cursor/cancellation/index rebuild, stale and
invalid checkpoint rejection, exact references, chains, idempotence, run linkage,
mid-run boundaries, portable reopen and altered-history detection. The full
scripts/check.sh suite passes. Release app/CLI build and isolated installation
checks pass. Packaged CLI qualification opens a schema-1 workbook concurrently in
eight processes, verifies one migration, pages all 700 messages, retrieves older
content, searches with cursors and exports/reopens offline. Thirty writer and
snapshot/retry checks pass. The Sevra CLI skill validator passes.

The native autonomous seven-job regression passes again against these core changes:
five complete answers, one reviewed proposal and one deliberate cancellation, all
linked to exact request messages. This checks proposal/reopen/lineage, comparison,
space creation, hostile evidence, coverage and cancellation/retry/lease release.
Evidence with source hashes is integration/evidence/2026-10-26-conversation-storage.json.
The previous public checkpoints f7ff739 and 3e61b62 have green CI.

Still unfinished: model-driven summaries and automatic compaction scheduling,
agent tools for older history, recovery across the mutation/receipt-write interval,
valid bounded projections and durable retrieval for oversized tool results, and
process-death/repeated-compaction/long-conversation J10 qualification. These are
next dependencies, not waived gates. Native setup/downloads, packaging/adoption,
matched performance, full UI/voice/search scale and website release work remain.
The existing user-installed app and CLI were not overwritten. New schema-2
packages require the newly built app/CLI; older binaries refuse them on opening.

## Tool journal and agent retrieval checkpoint, October 26

Schema 3 adds tool_calls and migrates canonical schema 1 or 2 in one transaction.
The native/shared agent saves a prepared call with host-computed operation identity
before execution. Completion stores the exact structured result/hash and its
conversation receipt atomically. The same run/call identity cannot execute again.
An interrupted prepared call exposes any matching committed operation without
replay; lack of an operation is not proof of no effects for multi-step intake.
Failures preserve receipts and acknowledge possible completed sub-operations.

Large results no longer use a 16,000-character JSON prefix or overflow a 128KB
message after a successful action. Full results remain durable; model-facing pages
fit 16,000 encoded bytes with explicit omissions, exact paths and stable hashes.
Unicode-scalar text pages and raw JSON pages allow exact reconstruction. Only shown
fresh evidence enters this run's citation set. Older receipts grant no authority
and require refreshed evidence. Tool results and file assets remain distinct:
structured journals are SQLite data, file assets stay in the package asset folder.

Added history_search, history_read and tool_result to both native tool policies.
History search is scoped to the selected conversation and excludes the current
request/newer receipts. Descending keyset cursors survive append-only history writes.
Explicit tangent parent excerpts remain unchanged; the new tools cannot search a
sibling or the rest of a parent conversation. Conversation reconstruction reports
recent unresolved calls with operation proof rather than silently repeating them.
The bounded unresolved list is not the future complete recovery/resolution UI.

Verification: 59 core checks, including canonical v1/v2 migration, large result and
Unicode/NUL/decimal preservation, exact paged/raw reads, scope/argument refusals,
idempotent completion, call identity refusal, an injected mutation/receipt gap,
checkpoint/export/reopen and result-tamper detection. The shared-agent checks retrieve
an original beyond 110 recent messages and page an oversized table description.
The full check script passes, including 26 actual-tool grammar scenarios with 217
exact pinned reference masks, plus existing transport/prompt/streaming/grammar gates.
The repo-owned CLI skill validates.

Native qualification passes the existing seven autonomous jobs and a new three-step
history job on the 8K development context: six complete results, one proposal for
review and one deliberate cancellation. The history job retrieves MAPLE-27 from an
old original and does not invent currency. Evidence and source hashes are in
integration/evidence/2026-10-26-tool-journal-and-history.json. These are workflow
qualification runs, not a matched upstream performance comparison or speed claim.

Release app/CLI build, ad-hoc signature checks, isolated install/update/uninstall,
700-message migration/history CLI checks, packaged receipt CLI and 30 concurrent
writers pass. The packaged receipt check consumes an archive produced by the Swift
core and tests exact decimal/Unicode/raw pages, scope and argument failures, and
integrity. CI now includes it; the preceding 77034e7 public checkpoint has green CI.
The real installed app/CLI and user workbooks were not overwritten. New schema-3
packages need matching new binaries; older builds refuse them.

Next: automatic tool-free summary generation and exact-token compaction scheduling,
then long multi-step and repeated-compaction restart/kill qualification. Prepared
journals make outcomes inspectable; they do not yet resume or resolve a lost job.
Large structured results are loaded before projection, so streamed-result memory
qualification remains. Native downloads/setup, matched performance, production
backend packaging/adoption, complete UI/voice/search-scale and Workbook homepage
release work remain required. This checkpoint does not complete the app goal.


## Automatic context maintenance checkpoint, October 26 local / October 27 UTC

Implemented the controller, not the full C01–C13 release contract. The shared agent
uses the candidate adapter's exact rendered prompt count to maintain a working
context over append-only originals. Tool-free, constrained notes preserve exact
message references; the current request and latest complete tool group remain
intact. Host state supplies current item heads, meaning, acceptance, committed
operations and a bounded report of unresolved earlier calls. Checkpoint publication
checks the source range and revision atomically. No database schema change.

Typed durable user notes are retained across compactions; older unstructured
checkpoints remain verbatim as bounded legacy context. Tool-only digest claims
are shown as retrieval references, while operational state comes from the host.
Calculation and currency evidence that leaves working context must be inspected
again. Unknown/conflicting notes and originals remain available; note accumulation
and retirement still need qualification rather than silent forgetting.

Added message:ID citations for earlier conversation. They require an actually
visible original message older than the active request; current-request text,
search snippets and summaries cannot grant them. The existing conversation route
opens the earlier exchange. They cannot be used as business-record inputs. Read
results separately identify exact historical versus current item versions without
granting unseen evidence. Native grammar declarations/fixtures and both skills are
updated. Explicit no-change sentences get a host read-only allowlist, including
reversible drafts/spaces; this narrow rule is not general intent authorization.

Observed failures drove concrete changes. A large digest exceeded its output
budget; a smaller one forgot an exact value; a read-only recall proposed a table;
an 8K adversarial job exhausted context and teardown hung; another run cited an
older forecast version; conversion lost a legacy digest; a view omitted its table
component; and the conversation citation contract could leave a correct retrieval
without a valid completion path. Preserve these failures in
integration/evidence/2026-10-26-context-maintenance.json. Replaced Foundation's
unbounded worker wait with termination notification and bounded TERM/KILL waits;
a failed reap retains the model lease.

Verification: 59 core checks; 21 transport/preparation checks including 33 serial
shutdown trials and a TERM-resistant helper; exact tokenizer/streaming/grammar
checks, including all 248,320 vocabulary entries, 105 base masks and 217 masks for
26 actual-tool cases. Deterministic agent checks cover repeated maintenance,
changed acceptance, unfinished calls, invalid/cancelled digests, original history
hashes, complete tool groups, calculation invalidation, legacy retention, chapters,
tangent scope and original-message citation boundaries. The complete check script,
release app/CLI build, isolated install/update/uninstall, exact receipt CLI, 700-message
history/migration and concurrent-writer checks pass. Both repository skills validate.

Actual native results are mixed. Several earlier 32K continuity/recovery and
workflow probes passed, and the latest continuity run passes original recall,
portable reopen, current draft/accepted forecast checks and cancellation preserving
the prior checkpoint. Its explicit retry still searches business documents and
fails exact recall. Returned state complete is not a semantic task pass. Do not
mark C12/J10 or a 32K product default qualified. The earlier opt-in Slotstream
compaction probe also failed recall; its production capability remains off. Native
Splash remains a development candidate. The installed earlier app was preserved;
the new output bundle is still a Slotstream development build.

Commands used: scripts/check.sh, scripts/build.sh, scripts/check_install.py,
scripts/check_receipts.py, scripts/check_history.py, scripts/check_concurrency.py,
sevra-agent-checks --continuity/--context-recovery/--autonomous with the internal
32K profile, and --baseline-continuity for the preserved backend. Tokenizer and
actual-tool reference masks were regenerated with the pinned reference environment.
All workbooks were synthetic; existing model bytes were reused unchanged.

Next: improve reliable completion and retrieval using measured model/tool policies,
including a bounded reasoning comparison if supported by the pinned engine. Use
repeated end-to-end cases and retain every failed attempt; do not merely tune a
single prompt until it passes. Then continue native setup/downloads, matched
performance, packaging/adoption, full UI/voice J01–J10 and wider search/hardware
qualification. Broad process-kill recovery, general persisted-job resumption,
large-result memory/FTS coverage and the website rollout remain open. No universal
speed, full-context, or whole-app release claim.


Final current-source autonomous regression: five completed jobs, one proposal for
review and one deliberate cancellation pass on the 32K development profile. It
covers supplier data/lineage, deterministic comparison, both requested space
components, hostile evidence, missing records and a separate cancellation/retry.
This does not erase the latest continuity probe's failed recall after summary
cancellation. Both outcomes and the exact source hashes are retained in the same
evidence file.

The immediate follow-up is to evaluate unified, scoped search candidates across
business documents/records and original conversation. A model choosing the document
index should not incorrectly conclude that a remembered value is unavailable while
it exists in the same conversation. Keep result kinds, citation eligibility,
current-request exclusions, business filters and incomplete-index coverage explicit.
This is an implementation proposal to test, not a completed capability. Compare
bounded reasoning as a separate measured variable rather than conflating it with
retrieval changes.

## Scoped search follow-up, October 26 local / October 27 UTC
Committed and pushed the context-maintenance checkpoint as fdfc518. This follow-up
implements its proposed retrieval change. Agent search checks current business
evidence plus earlier original conversation by default. Business filters and
pages retain their scope, and conversation candidates require an original read
before citation. The two indexes share one snapshot; no schema change or model
change. The bounded no-match response now identifies the domains actually searched.

New deterministic checks cover two failed queries followed by a conversation-only
hit, message citation eligibility, current-request and later-message exclusions,
tangent isolation, Unicode/diacritics, separate cursor paging and rejection,
explicit business filters, partial extraction and cancellation. Actual-tool
declarations and pinned grammar fixtures were regenerated. The CLI skill states
the distinction between business search and the shared agent search surface.

Three consecutive native continuity trials pass on the unchanged 32K development
profile, with the same model/engine pins and no reasoning-mode change. Each checks
repeated maintenance, exact original code/decimal/unit and citation, offline
reopen, false tool-derived digest versus current draft/accepted forecast,
cancelled summary preserving the prior checkpoint, and explicit retry returning
WILLOW-12 / 0.20 kg. Some retries still took extra searches before reading the
original. Keep all trials, not just the fastest one. This fixes the observed
index-routing trap without claiming general model reliability.

Evidence and final verification: integration/evidence/2026-10-26-scoped-search.json.
The previous failed native attempt remains in the context-maintenance evidence.
Native Splash is still a candidate; no production compaction, 32K default,
performance superiority, broad restart recovery or whole-app release claim.

Follow-up review also fixed receipt-invalidated business cursors. The cursor now
binds a journal anchor and tolerates only audited non-business history operations
within a bounded suffix. The shared-agent twenty-item/two-page test proves that
actual prepare/complete receipts do not break continuation; separate-writer
evidence changes and wrong-domain cursors still refuse. No schema migration.
The earlier full native autonomous regression passes five completed jobs, one
proposal for review and one deliberate cancellation. A packaged preserved-backend
inventory question also passes with the correct balance and both evidence links.
Those probes precede the pagination-only adjustment; final checks and the final
native continuity repeat are identified separately in the evidence.

Final checkpoint result: scripts/check.sh, release app/CLI build, isolated
install/update/uninstall, history/receipt CLI checks, concurrent writers, both
knowledge gates and the CLI skill validation pass. The final native repeat fails
at draft-forecast inspection after successfully recalling originals and reopening
its portable workbook. It read the correct forecast, tried a record ID as a
message ID, and explored until the step limit. Do not promote the candidate or
claim four passing trials. Evidence retains the three earlier passes and this
current-source failure. The previously published fdfc518 checkpoint's CI passed.

Next investigate bounded reasoning as a separate variable using the pinned
upstream's actual semantics and grammar, and repeat the same acceptance cases.
The model must finish from inspected current state; more search steps alone do
not establish correctness. Native setup, matched performance, packaging/adoption,
full UI/voice qualification and broader scale/restart recovery remain open.

## Reasoning comparison plan, October 26 local / October 27 UTC
Owner asks to fix AI reliability first and compare bounded reasoning against the current setup. Freeze the initial comparison at the existing Qwen3.6-35B-A3B 4-bit/DFlash2 and Splash 1.4.1 pins, 32K context, 12 GiB native memory, the same prompt/tool definitions and 1,800 total output tokens per request. Compare reasoning disabled with an engine-enforced 512-token thinking budget. Keep tool-free summary generation unchanged and keep the twelve-step bound. Upstream server/backend.py supplies the budget; runtime/model/Runtime.cpp enforces it. Prompt, grammar and parser must agree on thinking mode, and measured prompt tokens must include it.

First verify budget encoding, exact templates and masks, output separation, cancellation and the forced thinking close. Then run interleaved paired trials over the same frozen synthetic workbook snapshots: current draft/accepted forecast despite a false historical digest, older conversation recall, deterministic inventory and missing evidence. Evaluate semantic answer, exact current citation, unchanged business state, complete terminal result, steps, unnecessary/repeated calls and whole-job latency. Retain every failure and record the exact binaries/source identities. Follow a promising result with complete continuity and autonomous-workbook regressions. This is a comparison plan, not an adopted default or claim that reasoning fixes the failure.

## Reasoning continuity investigation
The frozen first comparison is in progress. Initial failures include correct evidence retrieval followed by continued searching until the step limit; bounded reasoning also omitted a requested movement citation on one correct inventory answer. Do not describe these as solved by faster decoding or extra steps.

Adapter inspection found that parsed reasoning was discarded between tool calls. The pinned Qwen chat template retains reasoning_content after the latest user query, while the official Qwen3.6 model card recommends preserving reasoning context for agents. A separate correction now carries reasoning only in ephemeral current-request messages and includes its bytes/tokens in budget accounting. It does not enter saved conversation, receipts, business evidence or later requests; compaction may replace older intermediate state with the existing bounded evidence digest. The original mode-only comparison remains frozen and running against its original binary. Test the correction afterward on the same archived workbooks, not by changing the running comparison.

Primary reference: https://huggingface.co/Qwen/Qwen3.6-35B-A3B . The pinned local chat_template.jinja is the implementation authority. Published nonzero sampling recommendations are a further variable; this experiment keeps the existing greedy seed/temperature unchanged. No sampling or production-default promotion is inferred from those recommendations.

## Calculation provenance correction
The first mode-only comparison exposed repeated correct inventory totals with an omitted movement citation. The repaired candidate therefore combines ephemeral reasoning continuity with a shared host validation: after balance or compare_rows, finish must cite every inspected contributing input. An incomplete citation set receives an explicit validation error and a bounded chance to correct it; it is not recorded as a completed answer. The existing compaction reset also clears obsolete calculation obligations, while retaining the latest calculation's input set when that result remains visible.

This is an additional repair, not an isolated reasoning-history experiment. Compare its full behavior against the preserved mode-only results and label both changes. A model that reads the right value but does not supply requested provenance has not passed the workbook job.
The last initial bounded recall trial supplied the correct code/quantity from a history-search snippet with no original read or citation. Add a shared retrieval-grounding gate: after evidence candidates have been found, require an inspected citation before finish, except a successful space confirmation. Conversation candidates still need history_read. The existing host no-match report remains separate. Test snippet-only finish rejection and successful original-read recovery. This is included in the repaired candidate, not retroactively applied to the frozen initial scores.

## Frozen mode-only comparison result
The frozen mode-only comparison completed all thirty trials: off passed 12/15 and bounded512 passed 12/15. Off failed two accepted-forecast attempts and one recall at the twelve-step limit. Bounded512 completed every task but omitted a requested inventory effect citation twice and answered one recall from a search snippet without reading/citing the original. All thirty preserved business state, passed integrity checks and released the model. The raw median whole-job times were 26.20 s off and 30.84 s bounded, including fresh helper setup; these are small-suite observations, not a Python/native performance claim. Manual review additionally caught abbreviated UUIDs in one accepted-forecast answer. No mode is qualified by this result alone.

The repaired candidate is now compiled and passes the deterministic agent, privacy, history, compaction, template and grammar checks. It retains ephemeral reasoning, requires complete calculated provenance, refuses uncited answers after evidence retrieval, and rejects inspected UUID display prefixes. Those are explicitly combined repairs. Next run the native cutoff/cancellation boundary probe, then fifteen bounded follow-ups on the exact same archived fixtures, followed by full continuity and autonomous regressions. Keep the initial thirty outcomes unchanged. The published baseline checkpoint 26be0d2 CI passed before these edits.

## Answer basis follow-up
The first repaired follow-up exposed an uncited one-step draft-forecast answer from saved host context, before any retrieval tool ran. A retrieval-only guard cannot cover that path. The second candidate makes finish declare an explicit answer basis: evidence, current_request, completed_action, general or unresolved. Stored workbook and earlier-conversation claims use evidence and must cite inspected versions/originals. Current-request answers can use only the supplied information and checked arithmetic. Completed-action confirmations require an actually successful mutation in this run. General responses and unresolved gaps remain available without forcing irrelevant evidence retrieval.

This replaces the first repair's retrieval-triggered citation heuristic. It preserves full calculated provenance, opaque-reference checks, reasoning continuity and bounded validation feedback. The basis is an internal tool field, not a user setting. Validation failures retain its submitted value in the tool trace; successful answers retain the complete finish arguments in their stored payload, including the basis and citations. It is not an independent truth verifier: misclassification or incorrect interpretation can still fail semantic review. Regenerate all maintained tool/schema/reference-mask fixtures and compare both off and bounded512 again on the frozen workbook set after the first follow-up finishes.

## First repair and engine-boundary results
The first repaired bounded-only follow-up completed 15 trials: 14 passed. Every case preserved business state, passed integrity and unloaded. The one failure was a correct draft/estimate answer from saved context with no citation, before any retrieval tool ran. All inventory and original-history cases passed after host citation correction. Retain this failure; do not promote based on 14/15.

The full native boundary suite passed 12 cases: forced closes at budgets 1–8 and 512, cancellation during generation with no call, output-length truncation with no call, successful next request, and a forced split UTF-8 character. The split-character case needed 3 tokens at a budget of 1, closed cleanly, produced a complete valid call, and left Metal healthy with weights released. An earlier added fixture failed grammar setup because it inserted an unescaped quote into the outer JSON; correct its builder and retain that harness failure separately. The second candidate reserves three potential UTF-8 continuation tokens plus the close before its 256-token output allowance.

The second candidate's typed answer-basis protocol and deterministic tests compile and pass. Its tool/reference fixtures are being regenerated before a new thirty-trial off-vs-512 comparison on the same archives. All source and binary identities and prior results are retained in integration/evidence/2026-10-26-bounded-reasoning.json. No production-native or context-profile promotion yet.

## Answer-basis comparison result and final regressions
The second frozen thirty-trial comparison passed 15/15 automatic task checks with bounded512 and 13/15 with reasoning off. Both off failures were accepted-forecast step limits. All thirty trials preserved business state, passed integrity and unloaded. The startup-inclusive median job durations were 40.52 seconds for bounded512 and 29.76 seconds for off. This supports bounded reasoning for the next native candidate's reliability work; it does not establish a speed advantage, a statistical guarantee or production qualification.

Manual review found one additional semantic defect: bounded inventory repetition zero called the opening date an acceptance date. The stock and citations were correct; the extra date label was unsupported. Keep automatic scores separate from full semantic correctness. A separately identified final candidate adds only an explicit effective/creation/acceptance-date distinction to the model policy. It is now replaying all six inventory trials and the complete continuity, cancellation, boundary and autonomous workbook regressions. Do not combine these follow-ups into the frozen R2 comparison or discard the original defect.

The comparison executable now runs all trials and reports the summary before returning nonzero if any trial failed. Earlier A/R1/R2 results predate that exit-status improvement; their saved per-trial results remain authoritative.

## Reopen citation recovery and probe correction
The final date-policy candidate passed all six inventory replays and twelve engine boundary checks. Its first full continuity run passed; the second failed after portable reopen. It repeatedly submitted a correct quantity with basis=evidence and no citations, relying on an earlier run's read. The host refused success after four invalid finish attempts, and no business action was applied. Preserve this failure; the R2 15/15 small-suite result does not qualify repeated continuity.

R4 now narrows the next response to inspection tools when an evidence-based finish has no fresh inspected citations. Both adapters receive the same host-selected scope; native grammar excludes finish and mutations, and the host verifies the scope again before dispatch. One actual inspection restores the normal tool set. The original final-validation and twelve-step bounds remain. This does not grant citations from old summaries or replay actions. Deterministic tests also attempt a mutation during inspection recovery and require refusal.

The autonomous R3 probe stopped after a numerically correct supplier answer because its test required compare_rows specifically, although calculate is also permitted. The old output lacks the successful arithmetic receipts, so retain it as an incomplete probe, not a retroactive pass. The corrected probe records all arithmetic receipts, requires the exact 0.35 computed result through either permitted tool, and strengthens citation checks to require both actual row versions. Reopen, draft-forecast and cancelled-summary retry checks now explicitly require their original/current citations too. R4 build, grammar and fresh full-model qualification are in progress.

## R4 continuity checkpoint
Three consecutive R4 continuity probes passed with the stronger citation checks. Each completed repeated automatic compaction, exact code/decimal/unit recall, portable reopen, draft versus accepted-estimate authority, cancelled-summary preservation, explicit retry and unload. Intentional cancellation appears in each trace and is an expected assertion, not an unexpected failed task. Durations were approximately 173, 184 and 183 seconds for the entire multi-stage probe, not individual answer latency.

These repetitions have not yet triggered the new inspection-only recovery scope in a real model call. A separate labeled fault-injection probe has been added to exercise exactly that branch with both off and bounded512, after injecting only the observed invalid finish. Its compilation/execution and the autonomous/frozen-case regression results remain pending. Three successful repetitions still do not qualify all C12/J10, hardware or restart cases.

## Numeric grounding follow-up
R4 passed three full continuity repetitions, the autonomous workbook workflow and all twelve engine boundary cases, but passed only 14/15 frozen bounded trials. The remaining recall answer said quantity 120 instead of 0.20 kg, with no citation and basis=current_request. Its exact final payload was recovered from the still-open synthetic workbook before cleanup and preserved in the evidence file. Business state stayed unchanged, but the displayed answer was wrong; this is a genuine semantic failure, not a test-only mismatch.

R5 binds numeric claims under current_request to decimal-normalized values actually present in the current prompt or a successful, fully visible calculate receipt. Unsupported values trigger validation and a read-only recovery step when no fresh evidence is available. Inspected business/history facts must instead use evidence and citations. Calculation values are invalidated with the corresponding working context at compaction. This is a limited numeric guard, not a semantic proof of prose, units, intent, or every answer basis.

The fault-injection probe now injects both an uncited evidence finish and the fabricated current_request quantity, then delegates recovery to the actual native model in off and bounded512 modes. Positive checks preserve calculations from spelled-out user arithmetic. All future frozen-trial outputs retain successful terminal tool payloads so basis misclassification can be inspected directly. R5 deterministic and grammar checks pass; real-model fault injection, fifteen bounded trials, continuity repetitions and autonomous work are underway. Setup/performance/adoption work remains behind this reliability gate.

## R5 recovery fixture correction
The initial controlled recovery probe returned all four correct original quantities with citations and an actual inspection-only first model call. Its final bounded/current_request response said “0.10 and the unit was kg”; the fixture required the contiguous phrase “0.10 kg” and exited nonzero before its remaining integrity/unload assertions. This is a test-only mismatch. Keep the failed exit and raw output, check quantity and unit independently, and repeat all four cases after the current cohort finishes. The runtime remains unchanged during the cohort. Its independent frozen comparison, continuity and autonomous checks are still in progress.

## Preserved-backend request continuity follow-up
The first final packaging pass succeeded through build, isolated installation, resources, history/receipts, concurrent writers and URL capture. Its full Slotstream model regression passed comparison and space creation, then failed the next delivery-terms question: it returned the previous comparison answer after twelve steps. This is a genuine wrong-task response, not a wording mismatch. The original script did not retain successful-response tool receipts before an assertion, so the failure preserves the exact answer and check status but cannot establish the full causal trace. The first nine checks and this failure remain in the evidence.

Inspection found a representation difference: the non-compacting path replayed earlier user requests as live user-role messages, while native context maintenance presents saved conversation as explicitly historical data before the active request. The next candidate uses the same boundary for the non-compacting path without enabling summarization: bounded original IDs, authorship, states, text, truncation flags and current proposal status are carried as historical context. The actual current request remains the user-role message. Original messages and receipts are unchanged. This is a hypothesis-driven repair, not a proven explanation based on the missing old trace.

Deterministic checks pass for the historical envelope, cancellation/failure status, current proposal acceptance/meaning, JSON authorship, original IDs and fresh active-request separation. The model probe now saves every answer and current-run tool receipts before its semantic assertions. Full preserved-backend regression and native non-compacting history/recovery verification are next. R5's compaction-enabled frozen and continuity results remain identified separately; do not relabel them as runs of this later source tree.

## Bounded reasoning verification checkpoint
The final R5 bounded follow-up passed all 15 frozen automatic task checks, two full native continuity probes and the autonomous workbook workflow. Runtime source remained unchanged during those R5 trials. A later non-compacting history correction is verified separately below. They cover exact original code/decimal/unit and citation, portable reopen, draft/accepted-estimate distinction, cancelled summary preservation, explicit retry, deterministic supplier comparison, generated spaces, hostile evidence and missing evidence. All fifteen frozen trials preserved business state, passed workbook integrity and unloaded. Median setup-inclusive job duration was 42.20 seconds. This is a separate follow-up, not the R2 paired comparison or a matched engine speed benchmark.

The final history-projection candidate also passes the native non-compacting history check. The four controlled recovery cases initially stopped on a test-only exact-phrase mismatch. After checking quantity and unit independently, the repeated off/bounded512 and evidence/current_request cases all passed, including actual inspection scope, original citation, business-state preservation, integrity and unload. A deterministic CI fixture also rejects the fabricated current_request quantity and requires original inspection. R4's twelve real-engine reasoning boundary cases remain applicable: its engine, grammar and reasoning implementation are unchanged. Earlier failures remain preserved, including the incorrect quantity, uncited reopen, date mislabel and original control results.

Manual review still finds one broader evidence-scope defect in R5: accepted-forecast repetition two makes an unsupported workbook-wide absence claim after non-exhaustive searches. Its core forecast answer is correct. Keep this separate from the automatic task score. These results repair the observed recall/citation paths and demonstrate recovery; they do not qualify general grounding, all C12/J10, physical low-memory hardware or production adoption.

Final validation passed scripts/check.sh, release app/CLI build, isolated install/update/uninstall and skill installation, packaged resources, history and receipts, concurrent writers, URL capture, and all real-weight preserved-backend checks. The latter cover comparison/generated space, hostile evidence, incomplete search, proposal/accept/undo and cancellation/restart. The missing-evidence test now also recognizes the existing host-authored no-match report while still requiring its explicit evidence-gap statement and incomplete coverage. No runtime change was made for that test correction.

Specifications, design review, fixtures, exact source/binary identities and all failed/successful trials are in this repository. Evidence: integration/evidence/2026-10-26-bounded-reasoning.json. The built package remains Slotstream; the user's installed app was not replaced. Automatic compaction remains disabled in that production backend. Splash and bounded512 remain internal candidate settings.

## Preserved-backend history correction result
After the historical-envelope correction, the complete packaged Slotstream regression passes comparison/space creation, then the distinct delivery-terms request with its citation and no injected mutation, missing evidence, table creation and cell-edit proposal/accept/undo, and cancellation/restart. Every successful ask now saves its response and current-run receipts before assertions, so semantic failures will not lose that evidence again. The original failed second request remains in the public evidence, alongside the missing-trace limitation. Passing this sequence supports the repair but does not prove perfect task selection across arbitrary conversations.

Final full checks, release build, installation and resource/history/receipt/concurrency/URL checks were repeated after the source change. Both modes of controlled native recovery and the native non-compacting old-history probe also pass. Compaction-enabled R5 results precede this isolated projection change and retain their own identities. No automatic compaction, native backend or new installed-app default was enabled.

## Search-coverage correction in progress
The owner prioritized the observed R5 search overclaim before native Splash setup. Added an exact SQLite current-head count, typed finish coverage receipts, finish-time count revalidation and host-rendered scope. A conservative prose guard rejects the observed unsupported absence/exhaustiveness wording even when the model labels it general or unresolved after retrieval. This is a bounded language guard, not general truth verification.

Deterministic checks pass for a real movement missed by lexical search, current versions without double counting, accepted-estimate filters, unindexed Sources, cancellation, invalid filters, malformed/forged receipts, changed counts and recovery from the original overclaim. Tool/reference grammar regeneration and real-model cases are next. Native setup follows; production remains the preserved Slotstream build.

## Search scope and native setup checkpoint, October 27 UTC
The initial focused six-case trial passed one automatic case: two positive counts had the wrong integer display, empty-count prose failed to recover from rejection, and the off forecast exhausted validation. A formatter correction itself first failed a deterministic check. Explicit feedback then passed all six. A further review tightened the host boundary: when counts are the only evidence, display only their verified scope, so a valid receipt cannot authorize unrelated model prose. Final targeted testing passes 6/6; count answers take two tool steps and no zero-count wording retry.

One attempted final cohort collided with the still-running baseline regression. The shared lease refused all six before inference; this was test scheduling error, not six generated-answer failures. Its raw results remain in the evidence, including the older probe's mistakenly included fixture receipts. The probe now filters only runs created by that invocation, and the correctly serialized final cohort passes.

Native setup has 28 adapter/setup checks, including partial/range handling, corruption, cancellation, symlink/hardlink refusal, storage and hardware preflight, atomic preparation and prior-install preservation. The initially failing URLProtocol interruption fixture assumed delivery timing; the final fixture starts with known partial bytes and checks exact retry behavior without that assumption. Live HTTPS target/draft config transfers and resumed transfers pass. The full existing 21,481,463,614-byte pack was verified and reused without downloading duplicate weights or invoking Python. The new assembly passed native model-check and four complete generations, one intentional cancellation, context refusal, healthy Metal state and weight release.

There are now 23 maintained tool declarations, 27 complete tool grammar cases and 228 exact workbook mask comparisons. The original reference engine and model pins remain. See integration/evidence/2026-10-27-search-coverage-setup.json and [[records/operations/build-and-run]] for commands and limits. No native production promotion, whole-machine hardware qualification or Python/native performance claim is made.

## Native product migration in progress, October 27 UTC
The shared workbook inference layer has been separated from Slotstream into an engine-independent module; the baseline implementation lives in SevraBaseline. Baseline compilation and the existing tool grammar fixtures pass after the separation. Installed model opening now checks exact selected source identities and revalidates original files; 29 native adapter/setup checks pass, including changed originals and cancellation.

A real fresh 21.5 GB Swift-only installation is in progress. It was deliberately cancelled after retaining 130,690,940 bytes of the first weight shard, then resumed from those bytes. No model selection was published during the interrupted attempt. This establishes live cancellation/resume behavior, not completion of the full installation. The active transfer continues while independent implementation work proceeds.

The app and CLI are being connected through SevraProduct to an isolated native preview. Packaging, resource failure checks, actual installed-layout workbook jobs and matched performance remain pending in this checkpoint. The existing installed app has not been replaced. Preserve both failed and successful qualification output.

## Native preview findings, October 27 UTC
The isolated native preview compiles and packages successfully. Installed app and CLI resource checks pass with build-folder reads denied; both load 1,888 Metal functions and the pinned grammar dylib. Nine missing-resource cases and altered Metal bytes are refused. The app passes strict deep signature verification while preserving unchanged Splash engine and Metal hashes. Native app and CLI contain no baseline module symbols, and live inference process mapping samples contain no Python, MLX or Slotstream runtime mappings. A single memory sample is not a performance or peak-memory qualification.

Packaging failures are retained: license metadata initially invoked an unintended default Rust toolchain, full workspace metadata requested unbuilt development crates, unsigned Metal files in Helpers failed signing, and the check script initially could not locate swift-demangle. The fixes pin the metadata toolchain, collect the built normal dependency tree offline, keep Metal bytes sealed under Resources with bundle-local links beside the helper, and locate the Swift tool through xcrun.

The first native workbook suite exposed an unnecessary duplicate table proposal. The agent now discovers and reuses existing datasets for views; the subsequent comparison and hostile-document cases pass. The next run exposed an irrelevant total-count answer to a missing-document question. Missing-evidence finishes now display host-owned search queries and indexing limits, including when accompanied by exact counts. The current rerun has passed comparison, hostile-document and missing-evidence cases; remaining cases are still running.

The preview Settings visibly discovers the existing Fast pack, verifies it and reports Model files are ready. A verification-path review found that revisiting setup after reuse could download duplicate weights; native setup now checks the existing pinned installation first. The fresh managed full-weight download continues separately and has reached the fourth target shard. Completion and subsequent jobs on that fresh installation remain pending.

## Native setup and packaged workbook checkpoint, October 27 UTC
The fresh managed download completed and verified all 11 original files from the pinned target and draft revisions. Its files are regular originals inside the new managed snapshots, with no reuse of the earlier weight directory. The interrupted attempt never published a selected model. Resuming reused the retained bytes. The native packaged CLI completed the full workbook suite against this installation.

The four earlier native workflow attempts are preserved. They exposed duplicate dataset proposals, an unrelated count replacing a missing-document answer, a fixed value replacing a requested formula, and a prompt-only formula repair that still failed. Discovering existing datasets and host-owned search-gap reports fixed the first two. LLGuidance nested property ordering caused the formula omission: alphabetical optional formula came before required id and became unavailable after id was emitted. Required-first nested ordering now matches all 249 reference masks and produces the requested formula. Types, required fields, open row data and final validation remain intact.

The native product uses only installed resource locations and verifies helper, Metal and grammar hashes. Portable grammar install names, sealed Metal resources with bundle-local links, pinned build tools and transitive notices now survive strict signing. Native Settings reuse completes visibly; an offline setup recheck verifies the existing assembly without network access or duplicate snapshots. Verification progress no longer displays a meaningless zero-byte transfer. A live process-map sample shows a 333.9 MB Swift footprint and 11.6 GB helper footprint, but does not establish peak total memory or a supported hardware envelope.

All nine fresh-install native workbook checks and all nine rebuilt baseline checks pass. Complete deterministic regressions and the CI-compatible packaging check pass. The missing-model packaging check was accidentally overlapped with the baseline suite and correctly refused the shared inference lease; its serial rerun is retained separately. Earlier compile, license collection, signing, tool-location, compaction-fixture and CI-check failures remain in the new evidence file. Behavioral timings include changing development conditions and are not matched performance evidence.

The separate live-formula runs pass on both backends: accepting the planning table yields 7.5, changing quantity from 3 to 4 recalculates 10, and the supplier edit still supports acceptance and undo. The actual native app completed an eleven-step comparison, displayed 3.5 and 12.73%, opened the Purchasing table/chart, and navigated to the cited original and back. Its persisted run and workbook integrity checks pass. It also appended an unnecessary scoped note count, which remains an answer-focus/polish issue. The preview was closed after inspection and its helper exited.

This checkpoint does not replace the installed baseline, enable automatic compaction, qualify arbitrary Macs, establish a speedup or complete the application. Remaining gates are listed in Current direction above.

## Matched request cohort, October 27

The frozen R1 cohort at f74164048bc8fddff87a4726ff907e55ee826c44 completed ten alternating paired blocks on the M5 Pro / 48 GiB reference Mac. The unchanged Splash helper, selected target/draft bytes, 32K allocation, 12 GiB engine budget, greedy seed 42, cache setting and inputs were shared. There were 300 total requests: 100 warmups and 200 measured requests, twenty measured samples per workload and frontend. The largest rendered prompt had 13254 tokens. This does not qualify a full 32K or 64K occupied conversation.

All 150 paired prompt/prefix/generated-token sequences matched, including warmups. All measured requests passed their declared semantics. Every workload met the fixed latency thresholds. Complete request seconds:

| Workload | Swift median | Reference median | Swift p95 | Reference p95 |
| --- | ---: | ---: | ---: | ---: |
| plain_copy | 1.819 | 1.827 | 1.878 | 1.846 |
| unicode_json | 0.919 | 0.916 | 0.937 | 0.926 |
| occupied_lookup | 0.701 | 0.703 | 0.713 | 0.717 |
| workbook_table | 3.517 | 3.523 | 4.030 | 4.036 |
| workbook_finish_history | 12.575 | 12.550 | 13.767 | 13.705 |

The overall preregistered request gate FAILED. Four warmups, two per frontend, invented a dollar sign in the comparison answer. They occurred in blocks 4 and 9, where the history/finish request came first after startup. Both frontends produced the same invalid answer. Preserve the failure; do not relabel the cohort as a full pass or weaken its success requirement. This is raw-model behavior, not evidence of a Swift parity regression. The workbook host already refuses that unsupported symbol; four separately labeled fault-injection trials now verify actual-model recovery through that guard.

Process-launch-to-ready medians were 4.698 seconds for Swift and 5.683 seconds for the reference. These are process-cold with uncontrolled OS file caches, not SSD-cold loads. Observed request-time sums of frontend/helper physical footprints peaked at 11.896 GiB and 12.179 GiB respectively. Sampling was every 0.2 seconds; startup has individual process lifetime peaks, not a simultaneous sampled total. This is not whole-app memory qualification. Preexisting swap stayed at 411.94 MiB. Thermal state reached fair, never serious/critical; no paired blocks were excluded and no helpers or sampling calls failed.

The cohort exited 1 as required. Full sanitized configuration, identities, prompt arrays, outputs, status, memory traces and environment receipts are in integration/evidence/2026-10-27-native-performance-cohort1.json. Checkpoint f741640 also passed hosted CI run 40455955224. These measurements support matched request latency and token parity on this one profile. They do not establish a general speedup, complete workbook-job performance, broader hardware support, automatic compaction or production adoption.

## Currency recovery after the matched cohort

The replay test now exercises the existing workbook host with the observed invalid comparison answer. It first injects a deterministic compare_rows call and the invalid finish, then delegates correction to the real native model. Two reasoning-off and two bounded512 trials each start a fresh helper against the freshly downloaded native model assembly. All four pass: one recorded validation rejection, no invalid assistant message, a corrected complete answer with both row citations, unchanged original business items, exactly one expected user-request Source, workbook integrity and successful unload.

The first deterministic test attempt incorrectly forbade the host-owned request Source and failed before model inference. That assertion was corrected to require exactly that expected addition while preserving every original item. Both the failed preflight and successful traces remain in integration/evidence/2026-10-27-currency-recovery.json. These are labeled fault-injection/recovery results, not autonomous task or latency qualification. Three trials used three steps; one bounded trial used five. Correction has a real latency cost. The existing symbol guard required no production change, and this evidence does not turn the failed R1 raw-model cohort into a pass.

Read-only review during the cohort identified follow-up cases to reproduce: stale asynchronous table results after rapid sort changes; row selection/edit identity after refresh or reordering; and memory pressure during an active model operation, when idle-only unload currently returns false. These are review findings, not completed fixes. The native app/CLI rebuild, packaged resource/signature/refusal checks and all nine packaged real-workbook checks pass after the prompt-cache change. The comparison job naturally produced the same unsupported currency and opaque IDs; the host refused them and obtained a valid answer before publication. Cancellation preserved integrity and the subsequent stock-balance request completed. Full sanitized traces and binary identities are in integration/evidence/2026-10-27-native-post-cohort-workbooks.json. These are behavioral checks, not matched complete-workflow latency qualification.

## Native table identity and asynchronous refresh, October 27

A direct AppKit reproduction on the previous grid returned false for both stable selection and original edit identity after row order changed. The grid retained row indexes and resolved an editing field against the new row array. The old load completion also checked only filter and offset, allowing an earlier sort to overwrite a newer one.

The grid is now an independently testable native component in SevraTableUI, used by the app without an additional runtime dependency. Selection follows logical row IDs; editing fields retain the exact immutable row, column and snapshot revision. Ordinary edits and multi-cell paste use that revision, so the existing transaction gate refuses concurrent changes. Cancel and duplicate editing-end notifications do not write. Copy uses displayed values. A single SQLite read transaction captures rows, schema, formula values, total and revision off the main actor. Referenced-row changes refresh formula cells even when the visible row version itself is unchanged.

All query inputs participate in SwiftUI task identity. A generation guard and cancellation check discard out-of-order successes and failures. Programmatic AppKit/database checks cover reorder during edit, stable selection through correction, actual concurrent writer refusal with unchanged evidence, filtered-out selection, cancelled/duplicate editing, referenced-row formulas, column identity, same-row paste target selection, old query/error completion and cancelled reads. The new sevra-table-ui-checks runner is part of scripts/check.sh and hosted CI.

The full local regression, final targeted table runner, native app/CLI build and packaged resources/signature/refusal checks pass. The visible app also preserved Oak selection after sorting, edited the correct row with formula recalculation, and refused a pending quantity 13 after a separate CLI writer committed 7. The error was displayed; database history contains only accepted quantities 11 and 7, never 13, and integrity passes. Filtering away the selected row clears conversation context. Evidence and source/binary identities are preserved in integration/evidence/2026-10-27-native-table-safety.json. These tests do not complete general UI/accessibility/media/voice qualification. Active-inference memory-pressure handling remains the next native lifecycle finding to reproduce and resolve.

## Active memory-pressure lifecycle, October 27
The app previously responded to both warning and critical pressure by asking an idle-only unload method to release the model. During an active request that returned false, so the notification did not interrupt or arrange later release. The observer now belongs to ProductAI and covers both app and CLI. Warning pressure allows completion then releases; critical pressure cancels with an explicit low-memory cause, preserves committed workbook changes and releases only after endRun. New operations remain excluded during cleanup, and failed release must succeed before reuse. Ordinary user unload does not interrupt active work. Setup also preserves pending-release state if it cannot stop the previous model.

Synthetic lifecycle checks cover saved work before interruption, cancellation cause, release ordering, warning completion, concurrent-request refusal during held cleanup, failed release/retry, setup-release failure and parent cancellation. The shared cancellation path retains the first cause in the saved assistant diagnostic. The runner is part of local checks and hosted CI.

The actual native model passed injected critical pressure, warning completion with the requested Ready answer, and a fresh cited stock answer after release. Native helper PIDs were gone and the cross-process inference lock was independently acquirable after each release. All nine packaged native workbook checks passed, including formulas, proposal review/undo, scoped counts, hostile documents, missing evidence and cancellation/restart. These actual-model tests precede the final one-line setup-error guard; source/binary identities distinguish that revision from the final synthetic and packaging checks.

The preserved reasoning-off baseline exposed a separate semantic failure: after cancellation, the new request to reply Ready answered the old stock question. Automatic context now carries stopped requests as status plus a reference to the preserved original, including summary input/presentation, instead of repeating the old imperative. Two subsequent baseline trials still answered with an unrelated Home-space summary. Those failures remain failures. The final baseline collector separately proved critical cancellation, warning completion, lock release after each, a subsequent cited stock answer of 18 and explicit unload. Lifecycle passed, request semantics failed, and the overall process exited 1. The preserved baseline build and isolated install/update/uninstall/skill/conflict checks passed. Resource lifecycle and following the current request remain separate gates.

This is policy-event injection, not actual OS memory-pressure delivery or RAM exhaustion. Baseline lock release does not measure its total physical footprint. Whole-app headroom, broader hardware, crash-left running requests, failures before run linkage and general request relevance remain open. The prior matched R1 raw-model currency failures also remain open. Native adoption and automatic compaction remain disabled. Full traces, failed trials and exact build identities are recorded in integration/evidence/2026-10-27-memory-pressure.json.

After the final setup-error guard, the full local regression, native and baseline app/CLI builds, native installed-resource/signature/refusal checks, isolated baseline installation and native synthetic lifecycle runner all passed. Knowledge-store validation and repository links have zero errors. Earlier CI checkpoints 31ea247 and 4795fc7 both completed successfully. New changes require their own hosted result. See [[records/specs/intelligence]], [[records/specs/conversation-context]] and [[records/operations/build-and-run]].

## Atomic request admission and crash recovery, October 27
The previous startup sequence assembled recent history before startAgentRun closed abandoned running requests. A model-lease failure could also leave a user message with no linked terminal outcome. The new synthetic reproduction returned false for both expected protections while confirming another active run was preserved.

The shared agent now acquires the inference lease, atomically persists the request/run/link and closes prior abandoned runs, then builds context strictly before the new request message. A refused lease or pre-acquisition cancellation writes its own original message, linked terminal run and diagnostic atomically without changing another run. Failed admission rolls back and releases only a lease actually acquired. Original history and committed workbook actions remain intact; an uncertain prepared tool receipt is shown with its operation proof and is never automatically replayed.

The expanded synthetic checks pass for interrupted-request projection, lease refusal, cancellation before acquisition, atomic rollback, one-transaction revision advancement, current/later message exclusion, cross-conversation boundary refusal, exact original preservation and a saved draft whose final tool receipt was interrupted. Fixture development initially failed because Message is not Equatable, then because the saved draft omitted its required source lineage. Both failures are retained; a stale runner executed after the first compile failure is explicitly not validation of the expanded tests.

The packaged native process-death probe passed. It killed its spawned CLI during actual inference, observed the native helper exit without forced cleanup, reacquired the model lease, forced a new request to fail under a held lease and verified the earlier run stayed untouched. A subsequent Ready request completed in one model step, changed the abandoned run to interrupted and preserved original messages, business items, spaces and database integrity. This is a real process-death check during inference, not a crash at every filesystem or mutation boundary.

The full local regression, native app/CLI build and native installed-resource/signature/refusal checks passed. The preserved-baseline app/CLI build and isolated install/update/uninstall/skill/conflict checks also passed. Its four targeted checks passed: exact scoped movement and invoice counts, cancelled-run persistence/integrity, and a subsequent cited stock answer. These checks do not retest or resolve its earlier Ready-request failure. Prior baseline Ready failures, matched raw-model currency failures, whole-app memory/headroom, broader context/hardware and native release adoption remain open. Evidence is in integration/evidence/2026-10-27-request-admission.json; reproduction commands are in [[records/operations/build-and-run]].

## Complete-workbook qualification, October 27
W1 uses the real shared Swift workbook agent against native and pinned-reference frontends. It checks supplier comparison and a native space, reviewed formula creation/acceptance/edit/undo, stock evidence and missing evidence with indexing limits. The installed app has no reference adapter or Python dependency.

The first harness compile rejected asynchronous computed properties and admission forwarding against synchronous protocol requirements. The wrapper now stores identity/metrics, and the package-internal admission requirement permits async forwarding while the existing synchronous model actors retain their implementations. The full regression passes.

Pilot 1 stopped before inference because the harness included license files in the native executable/Metal identity map. Its cleanup also attempted to signal an already exiting group and raised a permission error. Preserve the failed prime, exception and partial evidence. The map now contains only engine files, and cleanup first reaps an exiting worker.

Pilot 2 completed both sides. The formula test used an edited row ID as an undo change ID; both sides correctly refused. The harness now uses the change receipt, retains partial review proof and independently tests 7.5 to 10 to 7.5 through actual acceptance/edit/undo. A measured supplier job also failed on both frontends after repeatedly leaving source/row UUIDs in answer prose. Currency, calculation and citation checks were preserved. Exact offending-reference feedback now covers parenthesized source IDs and Supporting evidence. The fourth rejected finish is saved before failing the run. Synthetic corrected/exhausted tests and the complete regression pass.

Some pilot-2 reasoning sequences diverged despite identical initial prompt arrays. Inspection found the reference's default normal priority differed from native foreground priority. This is a verified matching flaw, not yet a proven cause of the token differences. W1 now specifies foreground priority and captures full serialized request bytes, normalizing only IDs and deadlines, plus cache matched-token counts. R1's frozen receipts remain intact but its stronger matched-configuration latency claim is withdrawn. A new request comparison is needed.

Pilot 3 completed with sixteen successful workbook jobs, two successful Ready priming jobs, no sample/process failures, successful helper/bridge cleanup, and no power/thermal exclusions. The formula receipts contain the requested Washers row, plan meaning, quantity 3 and unit cost 2.50; acceptance computes 7.5, edit computes 10 and undo restores 7.5 on both frontends. Missing-document replies retain actual queries and indexing limits. The previously failed supplier case completed after one correction on both frontends.

The pilot still exited 1 as required. Each frontend made 42 requests. Of 41 request positions paired within jobs, 34 had identical normalized wire bytes and 30 had identical generated tokens. Four same-wire pairs still produced different tokens; later requests then inherited different reasoning, and one job had a different request count. The first missing-document divergence had the same 4640-token cached prefix on both sides, so a prefix-count difference is not its explanation. Identical priority does not resolve generation parity. The next investigation must distinguish repeatability, grammar masks and engine/cache state without weakening the recorded gate or assuming a cause.

The single measured native stock job needed one correction and took 31.658 seconds, versus 21.981 and no correction for the reference. This is not a stable regression estimate, but it fails the pilot threshold and shows why complete-job correction cost matters. No qualifying W1 cohort has run. R1 non-pilot qualification is now explicitly refused until a replacement protocol verifies actual request bytes. Historical protocols and receipts remain preserved.

The final full regression, release worker/self-check, native and baseline app/CLI builds, native installed-resource/signature/refusal checks and isolated install/update/uninstall/skill/conflict checks passed. A second harness compile failure from an observation added in the wrong scope is retained alongside the first compile and both failed pilots. Hosted CI for earlier checkpoints 96a3950 and 608ae52 is green; this checkpoint requires its own result. All 94 published synthetic prompt arrays were decoded and checked for local user/repository paths.

Full sanitized pilot traces, actual request bytes, prompts, outputs and memory samples are in integration/evidence/2026-10-27-workflow-performance-pilots.json. Commands, source/binary identities, retained build failures and final checks are in integration/evidence/2026-10-27-workflow-qualification.json. Native production adoption, automatic compaction, complete context/hardware/UI qualification and the preserved baseline Ready failure remain open.

## Workflow mask and repeatability diagnostics, October 27
The same native release worker, source, synthetic starting workbooks, priming job and complete pilot schedule were replayed without changes. All eight workbook jobs and the Ready prime passed. All 42 actual request and generated-token sequences matched the original native pilot exactly. Sampling, process cleanup, power and thermal checks passed. This is two observed native runs, not universal determinism proof.

The next paired pilot recorded the actual grammar text and every returned mask row. The observation callbacks are nil in the product. Both frontends completed all sixteen jobs and two primes successfully, with 42 identical request/output sequences. Each side recorded 18,141 mask rows. All 16,130 distinct shared prefixes matched, including masks before all 9,724 generated tokens. There were no malformed traces, conflicting prefix masks or missing observations before generated tokens. Grammar strings are not text-identical; these observed masks agree. The native outputs also equal its earlier uninstrumented run.

That traced success cannot clear the original failure. A controlled reference-only replay used the exact same worker and frontend build, schedule and configuration, changing only diagnosticMasks from true to false. All eight jobs and the prime passed again. Its 42 request/output sequences exactly reproduced the older untraced reference pilot, but four same-wire requests again differed from native. The comparison against the traced baseline correctly exited 1. At the earliest difference, token offset 2, both paths reported the same 4640-token matched cache prefix. Preserve the observed association with tracing; timing, mask-return pacing, observation serialization and command/cache state have not been isolated. No engine defect, grammar defect or fix is established.

The diagnostic analyzer retains every observed mask for a prefix and fails closed on malformed prefixes or missing data. The performance summary refuses traced evidence even when a caller omits its diagnostic flag. Tests cover mismatches, incomplete sampling, failed jobs, missing/conflicting masks, historical comparison and reference process accounting. The first analyzer included a post-terminal prefix among expected next-token masks; 34 such positions required no further generation. Its output/source are retained, and the revised analysis excludes only the post-terminal position of identical completed sequences. All masks before actual generated tokens remain checked.

Development failures are preserved. The initial edit attempt stopped before writing; its subsequent unchanged build was not instrumentation validation. The first real instrumentation compile needed explicit self in a closure, and the next hit a Swift type-check diagnostic on a conditional closure. An explicitly typed optional callback resolved the latter. The final release worker/self-check, full local regression, native preview app/CLI build and installed-resource/refusal/signature checks pass. Both packaged binaries load 1,888 Metal functions; missing/altered resources are refused. The final targeted diagnostic tests also pass. The prior e57492e hosted run is green; this checkpoint needs its own hosted result.

Full sanitized runs, prompts, actual wire requests, grammar texts, mask rows, memory traces, analyses and historical controller sources are in integration/evidence/2026-10-27-workflow-mask-diagnostics.json.gz. Compression is only evidence storage: the gzip payload round-trips exactly to 21,487,859 JSON bytes, with uncompressed SHA256 afe3a260f71e8bd6b09ff677ce9589712f2b5ffdefc3c4dd60ad9fd594f697dd. All fifty unique published prompt arrays were decoded and checked for local user/repository paths. Commands, build identities, failed compilations and checks are in integration/evidence/2026-10-27-workflow-diagnostic-qualification.json.

Next isolate the observation effect without changing the pinned engine or weakening W1. A corrected matched request cohort, uninstrumented workbook performance, whole-app memory/headroom, larger contexts, complete UI/media/voice/accessibility and remaining search-scale recovery gates are still open. Production adoption and automatic compaction remain disabled; the earlier baseline Ready and raw-model currency failures remain failures.

## Observation controls and cache comparison, October 27
The three reference controls each ran the identical Ready prime and four W1 warmups, with no measured repetition. Each used a fresh worker and the same unchanged helper, model bytes, requests, fixture seeds, foreground priority and verify-rows all. The modes were no observation, mask hashing without returning the trace payload, and a 2 ms wait after computing each mask. The delay wrapper returns each upstream-produced buffer unchanged; it does not establish that every live mask across the different runs was identical. All twelve workbook jobs and three primes passed, with successful sampling, cleanup and no power/thermal exclusions.

Both the no-observation and hash-without-payload controls matched the earlier traced/native sequence. The delay control reproduced the earlier untraced reference sequence, including the first different token at offset 2 of the initial missing-evidence request. This counterexample means the earlier tracing-on/off association was not sufficient to identify a cause. A production delay would not be a justified fix. The controls are diagnostics, never performance samples.

Pinned upstream documentation describes an additional matching condition: cached KV may be substituted after prefill starts, even when the initial matched-prefix count is zero. The default recurrent state here is FP32; optional BF16 rounding is not an explanation for these runs. Both native product metrics and the reference harness now preserve Done's deduplicatedKVTokens separately from Start's matchedPromptTokens. See [[records/research/foundations]].

The new full uninstrumented pilot completed all sixteen workbook jobs and both Ready primes. It correctly failed the strict comparison, with three same-wire requests producing different tokens. Every one of those three also had different later KV reuse, despite equal initial matched counts. The first missing-evidence request started at 4640 on both sides, then reused another 832 tokens natively versus 960 in the reference. The measured formula case reused 928 versus 1088; measured missing evidence reused 832 versus 1216. A source-history check found that the longest matching prior prompt/output prefix was 5954 tokens on both sides for each request, shorter than the respective 6176, 6187 and 6178-token prompts. With fresh sequential workers and persistent cache off, this places those reused prior tokens inside the prompt, rather than after the different generated answers. Equal reuse counts would still not establish byte-identical cached state.

This is a concrete confound in the comparison, not a proven engine or Swift defect. The two frontends have not been shown to compute from identical cached data. Earlier W1 reports and failed samples remain unchanged. The one-sample latency figures are descriptive; the missing-evidence measurement also exceeded the pilot median ratio threshold. No speed or adoption claim follows.

I1 is frozen in integration/performance/workflow-isolation-pilot.json before implementation. It will create a fresh worker per workload/backend, preserve the Ready prime and the same real workbook jobs, and compare a warmup and one measured repetition. It keeps exact request and generated-token comparisons, adds explicit cache-counter review and retains mixed-workload W1 as separate robustness evidence. If it passes, a qualifying protocol still needs preregistration and a full cohort. This diagnostic result does not justify disabling product caching, adding a delay or changing the engine.

The full local regression, final observation-control checks, release worker/self-check, native preview build and installed-resource/refusal/signature checks pass. The prior 21ccb27 hosted run is green; this checkpoint needs its own hosted result. The current tests reject invalid observation parameters and prevent delay/observation records from qualifying even if an analyst omits the diagnostic flag. The reference validation helper was extracted and tightened after its measured worker had loaded; exact loaded controller/reference source bytes are retained and match the hashes captured at startup. These pilot runs never qualify performance.

Evidence is in integration/evidence/2026-10-27-workflow-cache-diagnostics.json.gz, with complete prompts, request frames, outputs, controls, memory samples, prior-prefix analysis and loaded-source snapshots. Forty-eight unique published prompt arrays were decoded and checked for local user/repository paths. Commands, final source/binary identities and checks are in integration/evidence/2026-10-27-workflow-cache-qualification.json. Native production adoption, automatic compaction, full UI/media/voice/accessibility, wider context/hardware, whole-app memory and remaining search-scale gates are still open.

## Fresh-worker comparison and calculation-reference recovery, October 27
I1 used eight fresh workers, one per workload/frontend, with Ready followed by warmup seed 1 and measured seed 2. All sixteen workbook jobs and eight primes passed their original application assertions. Native made 47 requests and reference 48. All sources/binaries stayed frozen during the run; sampling, cleanup, power and thermal checks passed. The first controller test exposed an exception on absent cache metrics; the gate now refuses incomplete evidence instead of trying to compare it. Its failed preflight is retained.

The pilot correctly exited 1. Formula, inventory and missing-evidence requests, generated tokens and cache counts matched. Supplier generation first differed in measured step 6 at output-token offset 171 despite identical normalized request bytes, initial matched count 4640 and later reuse count 0. Later prompts and counters followed the changed output. This disproves the proposed fresh-worker-per-workload fix for parity. It does not identify an engine, grammar or Swift defect, establish identical cached numerical state, or qualify speed/adoption. W1 and R1 failures remain preserved.

The matched inventory output exposed a separate application weakness. Both frontends mistook an opening-stock source UUID for a conversation-message ID, repeatedly searched history and tried unnecessary count receipts. Each measured job took twelve steps and three rejected finishes: 119.773 seconds natively and 124.649 in the reference. Correct final stock alone concealed this poor path.

Balance tool results now label their calculation references as item-version and provide evidence.citations. Missing-input feedback states that successful calculations already inspected these workbook inputs. The initial recovery replay removed the history/count detour, but each measured job still needed one formatting correction for raw UUIDs in otherwise valid citations. Its four jobs completed, yet the preregistered zero-correction recovery gate failed and remains failed. Exact loaded source snapshots are retained.

The final shared host renders complete item IDs in plain answer prose as native named links only after they are inspected, cited and all answer checks pass. Unknown IDs, abbreviations, conversation IDs and IDs in model-written links/code remain subject to refusal. Source labels escape Markdown; substitutions use original positions once, preventing recursive replacement inside inserted links. The original finish arguments and renderedReferences map are preserved. No factual claim, calculation or citation authority is silently repaired. Synthetic tests cover Unicode offsets, case variants, repeated IDs, unknown/uncited/uninspected references, hostile labels, actual link parsing, unchanged stock, source navigation, correction exhaustion and durable original arguments.

The final actual-model recovery passed all four stock jobs and both Ready primes with no rejected finishes, history/count detours or sampling/cleanup/power/thermal failures. Each job used balance, two source reads and finish. The seed-2 observations were 26.955 seconds natively and 27.241 in the reference. These small functional replays do not establish a latency distribution, native/reference parity for other tasks or general model reliability. The earlier search-coverage protections remain unchanged and pass regression.

Evidence is in integration/evidence/2026-10-27-workflow-isolation.json.gz and integration/evidence/2026-10-27-balance-evidence-recovery.json.gz. Their verified uncompressed SHA256 values are c35243597a619912da58857026f8017a63af1604673ae2555d3c1fa7e3455991 and 67d1d20145f07ad0fef021eb3421a309247f47ff25590f1a106fa3128a47ded7. Forty-nine unique I1 prompt arrays and ten recovery prompt arrays were decoded and checked for private user/repository paths. The first added balance test failed as intended before implementation; a renderer-test compile failure used Message.payload instead of messagePayload and was corrected. Preserve these failures with the final verification receipt.

The full local regression passed before a final conservative guard expansion for bracketed references, HTML, tilde fences and indented code. The final agent suite, native and baseline builds, native installed-resource/refusal/signature checks, baseline installed-resource checks and isolated install/update/uninstall/skill/conflict checks pass after that expansion. The guard changes presentation eligibility only; they do not relax answer validation.

The final packaged CLI has a new explicit inventory check with fresh UUIDs. Its first application run completed correctly in two steps, with inline named citations. The harness then failed because its records command returns Sources as well as Records, and the saved user request was counted as a business mutation. The corrected assertion preserves every original item and permits only the one new request Source. The initial failed check remains retained.

The next fresh-ID run exposed a real remaining model failure, rather than another test error: it repeatedly copied the wrong suffix of the movement UUID, called read/lineage on that missing ID, and then searched conversation history. The host refused the uncited prose reference and later the missing calculation citation. It eventually returned the correct stock with both required citations after twelve steps and two rejected finishes. The zero-correction test therefore failed and the combined command stopped before its missing-document check. Its after-state assertions were not reached, so do not count that run as a verified business-state preservation result. This counterexample limits the successful fixed-seed recovery result. Do not relabel it as passed or repeatedly generate new UUIDs until a favorable result appears.

The next reliability work is exact model-reference selection: constrain choices to actual returned candidates or use short typed per-run handles resolved by the host to canonical immutable IDs. This is a proposed implementation direction, not yet implemented. Never guess a replacement ID or silently resolve a typo to a nearby record. Qualification must vary identifiers as well as task wording. Keep this shared application work separate from the unresolved supplier generation mismatch. Production adoption and automatic compaction remain disabled. Next work must isolate the remaining generation mismatch separately from shared application quality, then complete occupied-context, total memory, UI/media/voice/accessibility and search-scale acceptance. The preserved baseline Ready-request and R1 raw-model currency failures remain open. Commands and evidence boundaries are in [[records/operations/build-and-run]]; current contracts are in [[records/specs/intelligence]] and [[records/specs/splash-integration]].

The separate final packaged missing-document check passed in three steps (15.984 seconds), retaining the actual empty-query report and incomplete-index disclosure. The final release worker rebuild/self-check also passed. Exact source/app/CLI identities, commands, failed smoke runs, final checks and receipt hashes are in integration/evidence/2026-10-27-workflow-isolation-qualification.json. The frozen-I1 and both recovery archives remain unchanged. The repository adds the I1 fail-closed tests to local checks and hosted CI. This checkpoint does not qualify native production adoption or resolve the fresh-ID failure.

## Exact item reference selection, October 27
The shared agent now derives a bounded read/lineage vocabulary from exact UUID strings visible in the current working conversation and verified against this workbook. Native generation constrains those choices; both backends revalidate before lookup. References are ephemeral host metadata, recomputed after context rebuilding, and do not grant citation authority. Logical-ID lookup remains exact and historical versions remain historical. Unknown IDs are never fuzzy-matched. Actual schema tokens count toward context limits.

Focused synthetic and actual grammar checks pass, including the previously copied wrong suffix, reasoning on/off, logical/current/historical IDs, untrusted-text candidates without citation admission, dropped context, bounded candidate counts, durable refused-call receipts and baseline/native schema agreement. The first test build failed on two incorrect test API assumptions; the initial agent regression then revealed a compaction fixture whose source ID was private to its mock model. The fixture now supplies the source visibly. No product lookup guard was relaxed for the test. A later large-vocabulary test initially hit the frontend default 8K limit before its intended assertion. It now renders at the explicit measurement limit and separately verifies the smaller budget refuses the complete prompt. The corrected full local regression passed. The final Settings-only change was subsequently built and checked in both app/CLI packages and exercised through the native UI.

R2 completed all twelve inventory jobs and both Ready primes. Six deterministic identifier sets and three question wordings used the same native/reference workload schedule. Every job returned stock 18 with the exact opening and movement citations, preserved original items, spaces and balance, and passed workbook integrity. No wrong-ID lookup, failed tool call, rejected finish or history search occurred. Ten jobs used four or five steps. Both seed-6 jobs made three unnecessary count_records calls and appended unrelated scoped totals, requiring seven steps. Therefore the strict no-detour/six-step cohort failed and remains failed. Counts were scoped and truthful, but irrelevant to the request. Exact reference selection and stopping when the answer is already established are separate reliability problems.

The recorded wrong-suffix grammar case is exact; these new fixtures do not recreate the deleted failing workbook byte-for-byte. R2 is a small functional cohort, not a reliability rate, speed or general parity result. Supplier generation mismatch, baseline Ready behavior, raw-model currency errors and other release gates remain open. The immutable archive integration/evidence/2026-10-27-exact-item-references.json.gz preserves full traces, source snapshots, prompts, wire bytes and sampling. Its uncompressed SHA256 is fe265245564add9c3f007fe025b8c5e4863e39832ee28e10805f8282ec3b19d9; all thirty unique prompt arrays were decoded and checked for private paths. The collector regression preserves both recorded failures and rejects malformed/incomplete jobs, refused calls, cleanup and sampling failures. Native Settings download/cancellation checks now pass as described below. Production adoption and automatic compaction remain disabled.


The final native and baseline packages each passed a separate fresh-ID inventory job in four steps without corrections, required both exact calculation citations and preserved business state. The native missing-contract job also passed in four steps with its actual search report and incomplete-index disclosure. These favorable independent cases do not erase R2 seed 6. Final native resource/signature/refusal checks, baseline resources and isolated installation/update/uninstall/skill/conflict checks pass. Hosted CI for the previous 6995a89 checkpoint is green; this checkpoint requires its own result.

## Native Settings cancellation and recovery, October 27
The rebuilt native preview started a fresh official model download through Settings. The first cancellation retained 80,440,940 bytes of the first weight shard; resuming and cancelling again retained 208,857,313 bytes. No selected-model assembly was published in that incomplete root. Controls became usable again. Reverification of the prior reused installation returned Model files are ready without creating a weight copy.

This exposed a real display bug: the old Downloading progress remained beside the cancellation error. Settings now initializes its status for each attempt, ignores progress after that operation finishes or is cancelled, and rejects late updates from an older operation. Cancellation is presented as a normal resumable state. Ordinary errors clear progress; successful setup clears the prior error.

The rebuilt UI resumed the retained partial file, displayed progress above its previous byte count, and cancelled cleanly at 426,336,946 retained bytes. Its only terminal status was Setup cancelled. Downloaded files are kept so you can resume. The incomplete root still had no published model. Deliberately selecting an existing JSON file as the model folder produced a normal error, cleared stale progress and left controls enabled without changing that file. Restoring the original model folder and verifying returned Model files are ready. The original preference was restored. Its managed snapshot directories contain zero regular-file bytes, so verification did not duplicate the reused weights.

The earlier CLI proof covers a complete fresh 21,481,463,614-byte native installation and cancellation/resume. This UI session covers start, partial resume, cancellation, error recovery and existing-installation success; it does not claim another full download was completed solely through Settings. Actual microphone recognition, complete media/accessibility and broader hardware/UI qualification remain open. Commands, retained failures and final identities are in integration/evidence/2026-10-27-exact-reference-qualification.json.

## Count-purpose reliability, October 27
The previous R2 cohort returned correct stock and citations but both seed-6 jobs added unrelated entry counts. The active finish field is now counts, with descriptions separating classified-entry counts from inventory quantities and search completeness. The host explicitly refuses the retired coverage argument, including null or mixed old/new fields, while preserving saved historical payloads. The original R2 failures remain unchanged.

The complete fixed R2 replay passes all twelve inventory jobs and both Ready primes. Each frontend takes 2, 5, 4, 4, 5 and 4 steps. There are no wrong-ID calls, failed tools, rejected finishes or count/history detours. Exact input citations, unchanged original business items/spaces/balance, database integrity, process cleanup, sampling and power/thermal checks pass. Paired prompt tokens, normalized wire hashes and generated tokens match for these six jobs. This does not clear the separate supplier-generation mismatch or establish a speedup or reliability rate.

The packaged native app's movement and invoice count checks pass in two steps each. Its missing-document check passes in three steps and reports the actual three search terms, one incompletely indexed source and the limit on the facts established. The rebuilt baseline passes the same missing-evidence check in three steps, movement count in three and invoice count in two. Do not infer zero format correction from the baseline's final count result.

The shared-agent checks, regenerated actual-tool schema/reference masks, release worker self-check and all executable checks in scripts/check.sh pass. The full script stopped at its final documentation gate because a new wiki-link used an unsupported heading anchor. The exact failure is retained; correcting that link produced zero dbmd errors/warnings and a passing link gate. Final native and baseline app/CLI builds, resource/signature/refusal checks and isolated install/update/uninstall/skill/conflict checks pass.

The replay archive is integration/evidence/2026-10-27-count-purpose-replay.json.gz: 697,867 compressed bytes, 3,878,619 uncompressed bytes, SHA256 a3f7a3b36a40ca46c0ab8619e625273efb21ad8919f62435ffa66b80791e6e34 for the uncompressed JSON. All 25 unique published prompt arrays were decoded and checked for private paths. Final source/binary hashes, 31 retained logs, checks and limits are in integration/evidence/2026-10-27-count-purpose-ui-qualification.json. Production adoption, automatic compaction, occupied-context/hardware and whole-app memory qualification remain open.
## Native search navigation, October 27
The prior native app reproduced a stable-navigation failure with 35 synthetic text assets: search amber, load the second page, open Amber_35.txt, then Back. The query remained but the last five results and opened-item position disappeared. The retained before-observation and prior binary identity are in integration/evidence/2026-10-27-count-purpose-ui-qualification.json.

Search result ownership now belongs to the workbook window. Typed identity covers workbook, revision, text, history and all filters; each asynchronous read also has a unique operation identity. Returning from a preview preserves loaded pages and anchor for an unchanged query. A new query clears old matches and cursor; old successes/errors cannot overwrite it. Clear removes results, errors, incomplete-index notices and loading. Failed next pages preserve current evidence and remain retryable; overlapping continuation requests are refused. Facets also discard cancelled or outdated reads.

The new search-state executable passes controlled overlapping-success/error cases, same-query cancellation and retry, clear during a read, revision invalidation, continuation retry and an old continuation arriving after a new query. It runs in the local and hosted suites. The rebuilt native app visibly passes the original second-page/Back reproduction.

Native picker intake of three synthetic files also passes. The CSV opens as a two-row table with Sierra/20/2.50 and Vega/20/2.75. A search for quartz finds page 2 of the PDF and opens there. Searching fulfillment finds recognized image text; its original image opens and zooms with the OCR accuracy notice. The query nandu finds the accented filename. A Row filter removes that document and then finds the Sierra table row. Clear leaves the empty search state. Recents reopens the saved workbook, preserving all imports and the table. Packaged CLI checks confirm exact PDF/OCR locators, filename matching and database/asset integrity.

That journey exposed another real bug: PDF search selected SIERRA on page 1 while the composer still labeled it Page 2, because the selection notification preceded scrolling. Selection context now uses PDFSelection.pages, including a range for multi-page selections, instead of the old visible page. After rebuilding, the UI shows About: Page 1: SIERRA together with Match on page 1 and 1 / 2.

Final native Settings reverification reports Model files are ready, preserves the selected folder and leaves managed snapshot storage with zero file bytes. Earlier fresh-download/cancel/resume evidence remains; this turn does not claim another full 21.48 GB UI download. The reproducible fixture generator is scripts/make_ui_fixture.swift and the journey is documented in [[records/operations/build-and-run]]. All files are synthetic.

This covers the text/PDF/image/CSV part of J01 and selected preview navigation. It does not complete the full media, voice, VoiceOver, narrow-window, long-context, hardware or production-adoption gates. Continue those journeys and resolve matched full-workflow performance and memory qualification without weakening earlier failed gates.

## Late cancelled-search admission, October 27
Final review added a deterministic case where SwiftUI cancels a search task before its actor entry begins. The new test failed: the already-cancelled task cleared the newer result set and opened-item anchor before reaching the existing cancellation check. SearchSession now checks cancellation before claiming request ownership or touching result state. The same test and complete search-state suite pass after this guard.

Both app/CLI paths were rebuilt again. Native installed-resource/signature/refusal checks, baseline Metal/resource checks and isolated installation/update/uninstall/skill/conflict checks pass. Native and baseline CLI binaries remain byte-identical to those used by this turn's actual-model checks. No model-source change followed those checks.

The Mac locked before the final three-line guard could be replayed visually. Manual unlock was requested; no UI bypass was attempted. The earlier actual UI checks, including second-page Back and corrected PDF selection context, remain valid for their recorded build. The final guard is verified by the failing-then-passing controlled test and final packaging checks; its last visual replay remains pending. Do not describe that visual step as completed.

Supplementary evidence is integration/evidence/2026-10-27-search-entry-qualification.json. It binds the prior UI/AI evidence by SHA256 and retains before-source snapshots, all nine build/check logs, final source/binary identities and the locked-screen limit. Continue with that narrow visual replay when available, then the remaining complete workflow, media/voice/accessibility, occupied-context, memory and native-adoption work.

## Native multi-stage continuity plan, October 27
The first five-stage native pilot passed exact original recall, acceptance and withdrawal injected after summary input capture, corrected quantities and portable stock recovery. The final six-stage run also passes inherited parent-message retrieval in a tangent and a host-controlled return to main. Both runs created three durable checkpoints across 450 synthetic closed messages and 18 chapter markers, preserved original source/history bytes, retained the accepted/withdrawn forecast as an estimate, kept stock 18 with the same single inventory effect, verified integrity and released native resources.

The final run used 32K, bounded512 and a 12 GiB engine budget on the recorded M5 Pro/48 GiB host, with native-installed model files and the unchanged pinned Splash/LLGuidance binaries. Its stages used 4/4/4/6/5/3 model steps and took 40.247/62.715/71.219/68.596/91.291/23.731 seconds respectively. These are functional observed durations, not a matched performance comparison or a responsiveness qualification. Reopen and tangent each needed one rejected finish to remove exposed opaque identifiers. Preserve those corrections; this is not a zero-correction result. No source or binary changed during the six-stage run.

The first launch failed before inference because the new probe used the legacy model layout against native-installed files. It now explicitly uses the app's installed resolver. That failed workbook, all traces, identities and both successful pilots are retained in integration/evidence/2026-10-27-continuity-workflow.json.gz. Its 922,436 uncompressed JSON bytes have SHA256 724f125c1597525179481b0d4f7b4fda9e535c0760ea3b5d421ecdc2542646ec. No prompt-token arrays are published in this archive; it contains exact saved history/receipts, checkpoints, metrics and source/binary identities.

The sequence qualifies a C12 subset only. It does not exercise repeated compaction within one mutating job through actual process death, full tangent compaction/isolation under load, occupied 32K/64K performance, whole-app headroom or broad hardware. Automatic compaction stays disabled in both product builds. Native production adoption and the existing reference/native performance gates remain open.

## Inherited history and conversation navigation, October 27
A focused deterministic test reproduced a history_scope refusal when a tangent tried to retrieve an original already present in its inherited parent excerpt. history_read now admits only those explicit inherited IDs and returns the owning conversation; search, receipt access and checkpoint scope remain local. Earlier/later unshared parent messages, siblings, transitive ancestors and mismatched cutoffs remain refused. The citation renderer links back to the actual owner, including nested tangents. No broader history permission or business authority is granted.

The new deterministic checks pass. The pinned reference regenerated all 249 actual-tool masks unchanged, apart from the expected declaration hash, and the full native grammar comparison passed in scripts/check.sh. The six-stage actual-model workflow retrieves and cites the inherited original. After the user unlocked the Mac, the rebuilt native app opened the synthetic review copy; selecting Packing follow-up and clicking Earlier message switched to main and visibly showed the exact 0.25 kg correction and original 0.10 kg statement.

The late search-entry visual replay is now complete: native search loaded all 35 amber results, opened Amber_35.txt, and Back retained results 31–35 and the bottom position. Replacing the query with quartz showed the PDF's page-2 match; clearing and fast keyboard query replacement left the empty view with no stale hits. A batched accessibility action initially reused an invalid element ID after the first field change; refreshing state and using focused keyboard input completed the intended check. This was automation state, not an app search failure.

Opening the larger synthetic conversation exposed a separate UI issue: the view opened at the oldest loaded message, and a count-based observer could miss new messages when the fixed 100-message window retained the same count. The first repair observed the last visible identity on initial presentation/change, but native testing still found the new message below the viewport because of lazy row-height estimates. Preserve that failed intermediate app/source. The final view measures rows in the bounded history window and observes visible message identity, while preserving explicit older-message anchors. Actual rebuilt-app testing now passes initial latest-message visibility, a new locally submitted chapter message at the unchanged 100-message limit, an older citation anchored at the original correction, and return to the latest exchange through Main conversation.

The complete local regression passed, including all 249 actual-tool masks. Both app variants were rebuilt after the final UI-only repair; native resource/refusal/signature checks, baseline resources and isolated installation passed again. Packaged missing-evidence and movement/invoice count checks passed on native (3/2/2 steps) and baseline (3/3/2). Both CLI binaries stayed byte-identical through the UI-only rebuilds, so these model results apply to the final packaged CLIs. Strict formatting passes. Evidence, all 35 retained logs, source/binary hashes, intermediate UI failures and visual observations are in integration/evidence/2026-10-27-continuity-navigation-qualification.json. Previous checkpoint 95a1629 completed hosted CI run 40491316063 successfully. This checkpoint still needs its own hosted CI result.

## Request-cache isolation diagnostic, October 27
I2 completed four Ready primes and eight supplier jobs on frozen commit 3738a56. Both arms passed exact request, output and cache-counter comparisons: 16 paired requests with normal shared caching, 13 with unique per-request salts. Every actual wire salt was verified; every isolated request reported zero initial and later cache reuse. Sampling, power/thermal conditions, source identity and shutdown checks passed.

The shared warmup/measured jobs used 8/7 steps on both frontends; the isolated jobs used 7/5. Shared measured jobs each needed one host-rejected currency correction before publication. Isolated jobs needed no rejected finishes. These are complete successful workflows, not evidence of zero model errors. The current tool contract produces different prompts from I1, so I2 is not an exact replay of the historical failing build. Because the shared control passed too, I2 does not identify prior KV sharing as the cause or establish that the older mismatch is fixed universally. Production caching is unchanged.

Immutable evidence: integration/evidence/2026-10-27-request-cache-isolation.json.gz, uncompressed SHA256 1a557c6a04cd55e3fe61ebc51c567d3730c80c6bbcfe8b31eac4aeb8db421dab. All 23 unique published prompt arrays were decoded and checked for private paths, and saved request frames were hash-checked and matched to those prompts. Preserve I1 and W1 failures separately. This diagnostic cannot qualify speed or adoption.

Review also found an extra status request after every Python reference workflow call, inherited from the R1 request harness. R1 issues status on both sides outside request timing; the native W1 application does not. Remove that unused reference-only W1 probe before another performance comparison. This is a harness correction, not a proven cause of token divergence. The controller now refuses a cohort when measured sources, manifest or worker binary change, checking before each worker and at finalization. The next step is a new full W1 pilot with normal caching and these corrected conditions.

## I2 validation and W1 pilot preparation
The full local scripts/check.sh regression passed after the request-cache diagnostic addition. After the reference-only status and source-freeze corrections, the performance/diagnostic/isolation evidence tests, Python compilation, release-worker self-check, full dbmd validation (zero errors/warnings), Markdown links and diff checks pass again. No product caching behavior changed. The next W1 pilot uses the already built native worker with the corrected development reference and controller; its own results remain pending.

## Corrected complete-workflow pilot, October 27
The normal-cache W1 pilot on frozen fda029e passed all sixteen workbook jobs and both Ready primes. Native and reference each made 32 requests; exact prompt/prefix/request bytes and generated tokens matched for every pair. Both workers exited zero and confirmed release, with complete sampling and no power/thermal exclusions or source changes. Warmup steps were 8/1/2/3; measured steps were 9/1/4/3, in supplier/formula/inventory/missing order, identical on both frontends. Each measured supplier job had one currency rejection before the successful finish. Formula acceptance/edit/recalculation/undo and missing-evidence limits passed.

One measured observation per workload is not performance qualification. The observed native/reference time ratios were 0.912, 0.947, 0.984 and 1.014, but no speed claim follows from this pilot. The recorded performance gate correctly remains false because pilot=true. The exact cause of earlier mismatches remains unresolved; updated tool prompts and removal of reference-only status telemetry are different conditions, not a controlled causal diagnosis. Historical failures remain intact.

Evidence is integration/evidence/2026-10-27-current-workflow-pilot.json.gz, uncompressed SHA256 98d8a40998bd6dd07b807c50918dff4ae8488512671f1771161cd634824b957a. All 32 unique prompt arrays were decoded and checked for private paths; saved request hashes, embedded prompt tokens and zero cache salts were verified. The existing ten-block, twenty-measured-observation-per-workload/backend W1 cohort can now run on the committed tested harness. Native adoption, automatic compaction, wider hardware/context and remaining app acceptance remain gated.

Hosted CI passed for both prior checkpoints: 48dc398 (40495894340) and 3738a56 (40496781537), including isolated native preview packaging. The fda029e check is still running.

## Current workflow packaging and evidence
Both final local app/CLI builds pass. Native installed-resource checks, nine missing-resource refusals, altered Metal refusal, missing-model guidance and strict signatures pass. Baseline resources and isolated installation/update/uninstall/skill/conflict/workbook preservation pass. Verification logs and final source/binary hashes are retained in integration/evidence/2026-10-27-current-workflow-qualification.json. The tested harness and protocol are ready for the full W1 cohort; all product adoption limits remain.

## W1 qualifying cohort in progress
The full preregistered W1 cohort started on frozen clean commit ed6ffd0, using the tested release worker, ordinary cache identities and corrected reference/controller. Its local evidence directory is .build/workflow-performance/current-cohort1. It runs ten alternating paired blocks, one warmup and two measured jobs per workload/backend/block, plus Ready primes. No result or speed/adoption claim is available yet. Do not overlap local inference, builds or downloads or edit measured sources while it runs. Preserve every attempted result and finalize the report before assessing the gate. Documentation-only progress updates do not change its frozen measured inputs.

## Voice and media lifecycle repair
Source review found that pending permission callbacks could start microphone
capture after Stop/window close; old recognition callbacks could overwrite a
later draft or stop a new capture. Dictation also replaced existing typed text,
and the single retained player reference could miss background playback.
These are source-reviewed defects, not a claim of hardware reproduction.

The codex/voice-lifecycle branch isolates a new shared SevraVoice module and
injected-driver regression runner from the frozen W1 checkout. Capture now has
explicit permission/start/recording phases and session identities. The app
preserves the typed prefix, stops on manual edits/send/conversation changes and
closes capture/playback with the window. A weak registry covers all live players;
window teardown cannot retain a newly continued player after the parent closes.
Specifications A09/P15 record these contracts.

Local builds and hardware/UI checks remain deferred while W1 measures the frozen
ed6ffd0 sources. The new tests cover permission cancellation/denial/retry,
duplicate callbacks, stale recognition, synchronous completion/error, capture
failure, cross-window ownership, draft edits, all-player pausing and release.
They are prepared and untested at this checkpoint. Hosted CI will provide the
first compile/regression result without loading the local benchmark machine.
No voice or media qualification is claimed yet. See
[[records/specs/intelligence]] and [[records/operations/build-and-run]].

## Checkpoint publication process-death checks
An isolated codex/context-durability branch now prepares a model-free process-death
runner over the actual checkpoint publication API. Its package-only observer has
no production caller, public API, environment switch or workbook-controlled entry.
One barrier is after the checkpoint/input inserts but before the real SQLite
transaction commits; the other is after the mutation has committed its revision
and idempotency receipt. This does not modify the pinned inference engine.

The parent process uses a separate read-only SQLite connection to check committed
visibility, sends SIGKILL only to its owned fixture child, then reopens through
Workbook. Assertions preserve original history, prior checkpoints, accepted stock
18 from exactly one effect, input versions and current forecast meaning. Exact
retries must publish only one successor, and portable export/reopen must preserve
the final state. Additional cases cancel after inserts and accept a forecast in
another process before publication, requiring rollback/stale refusal and fresh
accepted-estimate projection. Every attempt, fixture and binary/source identity
is retained by the controller.

All four checks compiled and passed on c0ac40f in hosted CI 40503178418. Its
checkpoint-process-death artifact is retained as 12734101119, 152,915 bytes, archive
SHA256 1dc8f4bb13bc2299e1313eb134832bf367dffc224d48360efca3073613b3ebf5.
That digest is GitHub artifact metadata; local artifact inspection and replay are
still deferred while W1 runs. The complete hosted workflow subsequently passed.
These checks cover storage and process-death boundaries only, not actual-model
summary quality, repeated mid-job compaction, occupied 32K/64K contexts or the
complete C12/C13/J10 gates.
Automatic compaction remains disabled. See [[records/specs/conversation-context]]
and [[records/operations/build-and-run]].

## Hosted verification while W1 runs
The previously frozen primary checkpoints all passed their full hosted workflow,
including packaged baseline installation and native preview resources:
ed6ffd0 / 40499506612, f14eb26 / 40499594284 and e66bca6 / 40499641407.

The 14-check injected voice lifecycle step passed for 7f93617 in run 40502209056.
Its remaining job is still running; no whole-branch pass is claimed. The earlier
04ce5c2 run 40501522585 was cancelled after a replacement source revision started,
not reported as a pass. The descendant checkpoint-durability commit c0ac40f is
running as 40503178418. Its four checkpoint process-death/cancellation/concurrency
checks and inherited voice checks passed; the whole workflow remains pending.
Both branches remain separate from the frozen primary checkout. No local build, inference or test run overlapped
W1; only lightweight source/docs work and hosted CI were added.

W1 blocks 0 and 1 have complete native/reference workers, successful Ready primes,
48 successful workload jobs and exact paired request/generated-token equality.
The remaining eight pairs are required before the full gate can be assessed.
Frozen source/binary identities still match. This is progress, not a speed or
adoption claim. Preserve live local evidence until the complete report is final.

## Document draft durability
Source review found that document editing saved its input Source and new Record
in two transactions, allowing an orphan input if the second write failed. After
autosave, Accept and the active conversation context still named the original
version. A failed Done could exit editing and lose the unsaved text on reentry;
window/application close did not reliably flush or refuse that failure.

The isolated codex/document-drafts branch prepares one shared atomic edit API,
exact operation retries, a draft coordinator and native close/quit guards. A
conflict retains the text and offers an explicit separate draft. Earlier citations
stay pinned; the displayed current version feeds acceptance, undo, navigation and
agent context. Text or voice can request Save this document or Keep my changes as
a separate draft. The CLI exposes edit-document with an exact version, bounded
UTF-8 file, token, optional expected revision and explicit --separate option.
Original file assets cannot be edited through this path. The harness skill
records those semantics without claiming CLI-supplied text is human-authored.

Fourteen new checks cover atomic lineage, unchanged failure state, idempotency,
concurrent writers, Unicode/bounds, acceptance of the displayed edit, debounce,
retained conflicting text, per-window/application flush and actual AppKit delegate
forwarding/close refusal. A packaged CLI runner checks the same mutation boundary
and file/option refusals. These are prepared, uncompiled and untested at this
checkpoint; hosted CI is next. Formatting, Python syntax, skill validation and
db.md/link checks are lightweight prerequisites, not runtime evidence. Visible
editor/quit/voice journeys and large-text responsiveness remain pending. Local
builds and UI replay stay deferred until the frozen W1 cohort finishes.

## Hosted verification update during document repair
Full hosted workflows passed on 7f93617 / 40502209056 and c0ac40f / 40503178418,
including baseline app/CLI installation and the isolated native preview package.
Run 40503805532 on doc-only 2619062 was cancelled after replacement 210b0ba started;
it is not a pass. Run 40504115794 on 210b0ba remains in progress at this checkpoint.
The earlier targeted-only status above records what was known at those times.

W1 has completed both workers in blocks 0 through 3 with successful closure and
no worker failure. Block 4 is running; frozen source hashes still match. This is
an interim observation, not a completed performance or parity qualification.

## W1 current-request evidence failure
The frozen cohort completed five native/reference pairs, 120 workload jobs and
all ten Ready primes, then one Ready prime and one warmup in the next reference
worker before explicit termination. Block 3, sequence 4 failed the preregistered
missing-evidence assertion identically on both frontends. Both searches returned
zero business/history hits and incomplete=1. The model then read the Source
holding its own current request. The first absence claim was correctly refused;
the revised answer cited that request, said indexing may be incomplete and did
not produce the required host-rendered exact search-gap report. Current-request
text does not independently substantiate the requested contract or renewal price.

The finish path renders the authoritative gap only with an empty citation list.
A citation to the current request bypassed that presentation. Ordinary search
already excludes request-kind Sources by default; this is not a missing FTS
exclusion. The next repair should preserve legitimate request inputs and lineage
while preventing that citation from substituting for missing external evidence.
Do not weaken the frozen test to relabel this cohort as passed.

The owned controller received SIGINT after the failure was confirmed. It exited
130 and reaped its current worker; all recorded descendants were absent afterward.
The measured sources and binaries matched their frozen identities before and
after termination. No local build/test overlapped this attempt. Raw results,
requests/tokens, memory samples and interruption notes remain locally retained.
The incomplete report has workflowGatePassed=false and productionAdoption=false;
partial favorable timings and token agreement do not qualify performance.

Public evidence is integration/evidence/2026-10-27-workflow-current-request-failure.json.gz.
Its 3,146,959 uncompressed bytes have SHA256
 aab3c1eafd9756f318b16c5b3c8f6bd82fed45e1842c3e318c9682d98877e585.
It contains all completed/partial worker records, original failure assertions,
identity, summary, stop/cleanup records and a 641-file raw hash manifest. Public
rows omit generated-token arrays and replace local paths; original local bytes
remain the differential evidence. A corrected candidate needs a new complete run.

## Document verification follow-up
The initial 14 document checks passed on 9bc7ab4 in hosted CI 40507262611, including
the real AppKit close guard and previous-delegate forwarding. Core, voice,
checkpoint, table and search lifecycle steps also passed there; full packaging
is still running. The preceding doc-only 210b0ba passed its full workflow
40504115794. The skill validator initially lacked PyYAML in the system interpreter;
it passed using the existing development reference environment, with no install.

A fifteenth check now injects an SQLite failure on the second document insert in
a disposable fixture, verifying rollback of the already inserted Source, retained
editor text and a single successful retry. Conflict actions also adapt to a narrow
pane. These additions are prepared and have not yet run. Local compilation,
packaged CLI editing and visible draft/close/quit journeys follow now that W1 is
stopped. Generated-document responsiveness for very large text remains unmeasured.
A source review also confirms that item components currently open their stored
exact or logical binding and pinSpace freezes table values only. Complete live
versus pinned document/search component behavior remains part of P11/P16 review;
do not call all saved-space semantics qualified from table checks alone.

## Current-request evidence repair
A deterministic regression reproduced the W1 escape before the repair: an empty
search followed by reading/citing the current-request Source did not show the
known incomplete-source count. The host now refuses evidence-basis answers based
only on that Source, directing supplied inputs to current_request and unavailable
external facts to unresolved. Unresolved finishes after empty searches render the
actual query and indexing-gap receipt even when the model cites its own request.
Those citations are omitted from the displayed answer while exact original finish
arguments remain in its payload. Independent or unknown citations retain normal
validation; they are not silently erased. No model/tool schema, index or engine
pin changed.

All shared-agent deterministic checks pass, including six new cases for the gap,
a self-cited unsupported claim, supplied facts, independent evidence, mixed
citations and unknown-reference recovery. The first revised test fixture tried
to read an independent ID without first discovering it; the existing exact-ID
boundary correctly refused it. The fixture now searches that evidence before
reading it, then performs its empty query. Both that test-fixture failure and the
original failing regression logs remain locally retained. This is not yet a
real-model repair claim.

The fixed block-3 replay is scripts/probe_request_evidence.py. It uses the original
W1 order and seeds 3001 through 3008, Ready primes and the same pinned settings on
both frontends. It retains all outputs, corrections, requests, generated tokens,
source identities and cleanup, and requires exact paired request/token agreement.
It is a functional regression, not a replacement for a fresh ten-block W1 cohort.
The corrected release worker builds and passes its deterministic suite; actual
replay and rebuilt package/UI checks are next.

All 15 document checks now pass locally, including the new forced second-insert
failure, rollback and retry case. Local logs are .build/document-verification/.
The narrow layout change still needs visible replay. The previous freeze is over;
local builds and UI checks may resume, with no performance claim from overlap.

## Local lifecycle and visible document verification
The full scripts/check.sh suite passes locally on 8d0bb6e, including all 15
document checks, 14 injected voice checks and the four checkpoint publication
process-death/cancellation/concurrency checks. Both app/CLI variants rebuilt;
the native package paths check and both packaged document CLI runners pass.
The complete hosted workflow for 9bc7ab4 also passed as 40507262611; the newer
0ad35e3 and 8d0bb6e runs are still in progress at this checkpoint.

On the unlocked Mac, a synthetic native workbook accepted the just-edited 0.25 kg
text while preserving estimate meaning. A saved exact reference still opened its
original 0.10 kg version with an earlier-version notice; only the explicit newer
version action navigated forward. A fixture SQLite trigger rejected the second
insert after the Source insert: Done retained text, window close refused and the
actual native Quit menu refused. After removing the fixture trigger and writing
0.45 kg through the CLI, Retry reported the competing head without losing the
editor's 0.35 kg text. The conversation command Keep my changes as a separate draft
preserved both. Typing 0.55 kg and immediately closing the window persisted it;
reopening displayed that text and SQLite integrity passed. Native Quit succeeded
once saves were complete. Cmd-Q first returned to the welcome window, so shortcut
termination is not claimed from that observation.

Hosted checkpoint artifact 12734101119 was downloaded and independently matched
its recorded SHA256 1dc8f4bb13bc2299e1313eb134832bf367dffc224d48360efca3073613b3ebf5.
Its result.json confirms all four checks. This supersedes the earlier pending
artifact-inspection/local-replay status without erasing that historical checkpoint.
The public archive integration/evidence/2026-10-27-document-lifecycle-qualification.json.gz
contains 17 retained logs, source/binary identities, synthetic item versions,
visible observations and inspected hosted evidence. Its 173,905 uncompressed
bytes have SHA256 06a857bbe3c01a004778f5b6f29c68127e1ab065c78dac689e69e66b0d74fb00.
These are focused checks, not complete keyboard/VoiceOver, narrow layout, hardware
voice/media, large-text responsiveness, all spaces or release qualification.
The fixed actual-model missing-evidence replay is running separately with frozen
sources and has no final result yet.

## Complete pinned-space bindings prepared
Source review confirmed that pinSpace only captured table-derived values. A logical
document/asset binding could advance after pinning, and search components reran
against current indexes while the space implied a saved result. The separate
codex/space-snapshots branch (3b5eda2) prepares one atomic copy with resolved exact
item versions, nested comparison bindings and the bounded first search page.
Saved query/time/versions/locators, index-gap count and a more-results flag preserve
its scope. Re-pinning keeps original results/time. Live searches move off view
rendering through the existing stale-result-safe session, with explicit errors,
empty results and coverage limits. External file references remain references.

Five new core checks cover changes after capture, exact old references, reopened
and portable workbooks, original empty-search gaps, idempotent re-pinning, bounded
search pages, invalid pinned/live declarations and atomic refusal of an oversized
child. Formatting passes. This branch is prepared but has not compiled or run
locally; no runtime pass is claimed. The fixed current-request replay continues
against untouched primary-checkout sources. Merge and execute this work only after
that replay is terminal, retaining both source identities and failed attempts.

## Current-request real-model replay passed
The fixed original block-3 schedule completed on both frontends using frozen
8d0bb6e sources and the unchanged engine/model/grammar pins. All sixteen workflow
jobs and both Ready primes passed. All 37 paired actual requests and generated
outputs match exactly. Both workers confirmed clean closure, all recorded processes
were absent afterward and every frozen source/binary hash still matched.

The original seed-3005 missing-evidence case still needed one host correction on
each frontend. Its final answer now reports the actual two empty queries, exactly
one incomplete source and that those searches do not establish the requested facts,
with no displayed citation to the current request. Seed 3006 also retains its
currency correction on both frontends. Corrections and their latency are retained;
this is not a claim that every raw model answer was correct or that unrelated
semantic grounding is solved.

Public evidence is integration/evidence/2026-10-27-current-request-replay.json.gz,
including original request/prompt/generated-token data, sampling, exact source
snapshots, summary and post-run verification. Its 5,090,684 uncompressed bytes have
SHA256 cea200bd696e4fd22c8f11f9d046ec7aac9561fb6129f81ca4ce00b1cb915047.
The earlier failed cohort remains unchanged. This focused regression is not the
complete ten-block W1 performance cohort, an occupied-context qualification or
production adoption. Measured-source editing and local builds may resume now.

## Pinned-space runtime verification and media crash
After integration as cbe48ce, all 64 core checks pass, including the five new
pinned-space cases. The pin operation now runs off the UI thread with shared
cancellation through its search/capture steps and atomic refusal. The complete
local suite passes again; both packages build, native installed resources/Metal,
missing and altered-resource refusals, signatures and both document CLI runners
pass on that candidate. An initial command used ./scripts/build_native.sh despite
that script not being executable; its permission-denied log is retained, and the
actual build passed using the documented bash invocation.

Visible native checks confirmed a pinned copy's time, original eight hits and two
incomplete indexes. After ten documents were edited through the CLI and one new
matching Source was added, the live view showed the new match/current document;
the pinned copy retained the old eight hits and original document with an earlier
version notice. The fixture is .build/space-media-ui-20261027/Spaces.sevra.

Opening its synthetic MP4 then crashed the packaged app before playback. The
retained report Sevra-2026-10-27-083408.ips shows SIGABRT during VideoPlayerView
superclass metadata initialization in _AVKit_SwiftUI. The system log reports a
failure to demangle AVPlayerView, and otool lists the SwiftUI overlay but omits
AVKit.framework. This is a real failed native media journey. A direct
NSViewRepresentable/AVPlayerView adapter is now being built for both the primary
viewer and compact retained player, with a packaged-framework regression check.
Playback ownership remains in the existing workbook registry. Actual video/audio
replay is still pending; do not claim media qualification from a successful build.
Apple's AVPlayerView and NSViewRepresentable documentation support this native
bridge; upstream wrapper causation beyond the observed missing dependency is not
claimed. See https://developer.apple.com/documentation/avkit/avplayerview and
https://developer.apple.com/documentation/swiftui/nsviewrepresentable.

The earlier welcome-window observation after Quit was investigated: the prior
process exited and the subsequent CUA observation relaunched a new process.
Quitting without asking the observer to reopen the target left no native app
process. Do not report that tooling observation as a Sevra quit defect.

## Native media repair and minimum-window verification
The direct AVPlayerView bridge passed both packaged builds and actual native
video/audio replay. It explicitly links AVKit without the SwiftUI video overlay;
the native package checker now verifies that dependency. Media opens paused,
explicit Play advances its timeline, Keep playing survives Back in a compact
player, and Close player removes it. Closing a workbook during retained playback
and reopening resets the viewer to paused at 00:00 with Keep playing off. Synthetic
silent fixtures establish lifecycle behavior, not audible-output quality.

Minimum-size native checks showed stacked comparison columns, a visible composer
and all three failed-save recovery actions. A synthetic second-insert failure kept
the draft; removing the trigger and Retry persisted the exact text. System/light
and explicit Dark were readable, then System was restored. Command-Shift-F focused
search. The exact synthetic term returned the newly added evidence and retained
the two incomplete media indexes. A spaced variant correctly returned no lexical
match. Filename search still opened the unsupported-for-extraction MP4.

Final SQLite integrity, exact draft text, original pinned definition and removed
fault trigger were independently verified. Both packaged document CLI checks,
baseline resource checks, isolated baseline install/update/uninstall and native
resource/Metal/missing/altered/signature checks pass after the media repair.
The complete shared suite passed after async pinning; the later media wrapper was
verified through both builds, packaging and actual UI. No native preview or Splash
helper remained after actual Quit. Microphone/speech approval is pending, so no
hardware recognition result is claimed.

Public evidence: integration/evidence/2026-10-27-space-media-qualification.json.gz.
Its 853,218 uncompressed bytes have SHA256
846170630e32a89132eff529111230815e6b9178b1ab6f569d84818861a4d61e.
It includes 18 retained logs, candidate source/binary hashes, source snapshots,
synthetic fixture state and precise UI observations. The initial failed build
invocation and media crash remain findings; only a sanitized relevant crash
excerpt/hash is public. Raw device/session metadata and vendor documentation are
not republished. These focused checks do not complete VoiceOver, all keyboard
paths, full W1, occupied contexts, whole-app memory or release qualification.

## Corrected full W1 cohort started
A fresh complete W1 cohort started from clean commit 0e45190d886ba84889261614820b58ed03035ff1 with
a rebuilt release workflow worker and the unchanged model/engine/protocol pins.
It uses ten paired blocks, alternating frontend order and rotating workflows,
with one warmup and two measured repetitions per workload in each worker.
The native preview was quit, AC power was confirmed and local builds, downloads
and other inference stopped before launch. The first native warmups passed.

Command:

~~~sh
python3 scripts/compare_workflow_performance.py \
  --models-root .build/native-fresh-setup \
  --output .build/workflow-performance/current-cohort2
~~~

The console is .build/workflow-performance/current-cohort2.console.log. Its
identity.json freezes all measured source/binary hashes. Preserve every worker,
request, generated output, memory trace, failure and exclusion. Do not edit the
measured sources or rebuild while it runs. Documentation-only updates do not
change those inputs. This is running evidence, not a passed performance gate.
Inspect the terminal result, all paired conditions and cleanup before adoption.

## Linked-asset preview responsiveness prepared

Code inspection found that assetURL held the workbook recursive lock throughout
external-file hashing. A detached preview task could therefore still block UI
refreshes waiting for database state. Its task cancellation also did not reach
the file reader, and late completion lacked request ownership checks.

The prepared correction snapshots catalog metadata before filesystem work,
streams hash progress with cancellation, keeps changed-byte rejection, and checks
cancellation before committing relinks. Existing intake, extraction, archive,
transcription and CLI cancellation tokens now reach the same asset verification.
The native preview owns a cancellable session, shows opening/checking progress,
keeps external-file recovery available and offers Stop/Retry. Switching or closing
a preview invalidates late success, failure and progress. Successful relink reuses
its verified URL rather than immediately hashing the whole file a second time.

A core regression holds hashing at a chunk callback while an independent workbook
read must finish; it also covers chunk cancellation, relink rollback, successful
reconnection, changed original rejection and regular-file validation. Dedicated
preview checks cover stale results/progress, Stop/Retry, view/task cancellation,
cancellation before entry and changed-file failures. They are included in the
shared check script and CI. Formatting and diff checks pass. Compilation, runtime
checks and native large-file UI qualification remain pending; local builds stay
paused during the frozen full W1 cohort. No multi-gigabyte memory or rendering
performance result is claimed from source inspection.

On 57e9fd1, hosted run 40518997102 passed the core invariant/integration suite,
document lifecycle checks and the new preview cancellation/stale-read executable.
This executes the workbook-read-during-hash regression and cancellation/relink
checks rather than relying on source inspection. A follow-up fixture ensures a
first late progress callback cannot be hidden by the producer's throttle. Voice
lifecycle and checkpoint process-death checks also passed in that run. The full
workflow and app build are still running, so this is focused runtime evidence,
not final packaging or a large-file native interaction result.

The independently frozen W1 cohort has completed its first two native/reference
pairs. All 52 jobs including four Ready primes passed, with exact paired requests
and generated outputs and successful worker closure. This is partial progress
through the fixed ten-block protocol, not a passed performance/adoption gate.

## Active-job continuity comparison prepared
The separate codex/continuity-release checkout prepares --active-context to test
repeated maintenance inside one mutating job, against the same fixture without
maintenance at 64K. It preserves real model choice, original source versions,
normal tool/output/step bounds and actual token measurements. Both functional arms
must succeed, with at least two active checkpoints in the 32K arm; missing coverage
and all failures remain explicit. This is a C12 subset, not a C13 performance claim.

Source formatting passes. Compilation and execution are deliberately deferred
while the frozen full W1 cohort runs in the primary checkout. No product code,
model pin, threshold or frozen source/binary was changed. Documentation now states
explicitly that both packaged product paths disable automatic maintenance; only
dedicated native probes opt in. The previous wording could be mistaken for an
enabled native-preview feature. See [[records/specs/conversation-context]] and
[[records/operations/build-and-run]] for the protocol and command.

The probe compiled and the complete hosted workflow for 6886540 passed in run
40516968758, including baseline and native package builds. Its actual-model arms
remain unexecuted while the frozen W1 cohort runs. The prepared probe, corrected
compaction documentation and linked-asset preview changes are now combined in one
development branch. Both branches' source changes and log entries are preserved;
only generated catalogs were rebuilt after the merge. This does not change the
primary checkout's frozen measured code, production defaults or upstream pins.

## Large linked-file verification check prepared

The combined development branch adds a real 2 GiB-plus linked-file verification
probe to the shared check script and hosted CI. It exercises the production
preview session and streaming hash path, including cancellation after 8 MiB,
complete retry, same-size changed-original refusal and unchanged workbook evidence.
A parent process measures lifetime peak physical footprint before allowing exit,
with a fixed 256 MiB headless-process ceiling. The report records executable and
source identities and retains failures. The sparse input is synthetic data, not
playable media; no rendering or whole-app performance claim follows.

Swift formatting, Python syntax, command help, link and dbmd checks pass.
Compilation and execution of this new large-input probe remain pending hosted
CI; local builds and file-intensive tests remain deferred during the frozen W1
measurement. Earlier passing small core/session regressions do not qualify this
new fixture. Reproduction is in [[records/operations/build-and-run]].


The new probe passed on hosted arm64 macOS 26.6.2 at commit 96b8528, run
40520881612. It verified all 2,148,532,224 original bytes, cancelled at exactly
8,388,608 bytes, then rejected a same-size changed original without changing the
workbook revision or saved asset hash. Darwin lifetime peak physical footprint
was 6,489,600 bytes (about 6.2 MiB), below the preregistered 268,435,456-byte ceiling.
The complete fixture/verification process took 7.74 seconds; that is not a cold
storage or UI latency qualification. Sparse source bytes explain why actual disk
reads are much smaller than the hashed length.

Artifact 12740609605 is 1,324 bytes with SHA256
bbf2cf53282867459c258131201532ea9c4d6290eee5f69eb61467896abb270a.
Its digest was checked before extracting the three expected bounded log files;
all five reported source hashes match the recorded commit. Full result, stdout,
empty stderr, executable identity and explicit limits are preserved in
integration/evidence/2026-10-27-large-linked-preview.json. This is a passing headless
verification result, not native media rendering, complete UI responsiveness,
full-app memory or broad hardware qualification. Later composer-control edits
still require their own checks. The full 96b8528 hosted workflow is still running.
## Conversation controls for file previews prepared

Review found that the composer disabled every submission while work was active,
including Stop. Native preview Stop/Retry/Find original also lacked composer
routes. The prepared correction routes complete shell-control submissions before
model dispatch and keeps those submissions available while busy. Stop/cancel
cancels the active operation and an opening preview; stop preview only cancels an
opening file, leaving an already loaded viewer alone. Retry and Find original
share the viewer's session, preserve hash verification and do not invoke a model.
Find original refuses a stale window/preview selection after its picker returns.
The same input path serves submitted dictation, but hardware voice remains pending.

Preview retry/reconnection now invalidates old work immediately rather than
waiting for SwiftUI's replacement task. A generation identity prevents a previous
success from clearing a newly selected original. Focused checks cover that race,
complete-control admission while busy and refusal to interpret negated or unrelated
submissions as shell controls. Swift formatting/diff and documentation checks pass;
new runtime/compilation and actual native interaction checks remain pending.

Separate inspection finding: several older asynchronous workspace operations lack
uniform late-completion ownership checks, and closing a workbook currently stops
media/dictation/preview without consistently cancelling its general operation.
Review and qualify that lifecycle next, preserving completed mutations and avoiding
old callbacks appearing after a workbook switch. This finding is not a tested fix.

## Workspace operation lifecycle prepared

Code inspection confirmed that imports, export, URL capture, review, transcription
and model callbacks did not share a reliable window ownership boundary. The
prepared change gives each operation a cancellation token and unique owner.
Closing/switching invalidates that owner; late progress, errors and completion
cannot clear a newer operation. Completed mutations and event messages remain in
the original workbook/conversation. Result navigation also checks the original
conversation and navigation identity, preserving a user's intervening exploration.

Stop keeps ordinary operations busy until they finish. Waiting for an OS speech
permission response is different: Stop releases the UI immediately, and a late
response cannot start transcription or stop a newer operation. No microphone or
speech permission was requested during these checks. Import/export pickers reject
a changed workbook on return. Opening another workbook resets its conversation,
route, search and table state; closing invalidates outstanding search callbacks.

The added asynchronous regression uses two real temporary workbooks and a delayed
completion to check durable save isolation, stale progress/focus/completion, Stop
ownership, duplicate completion and a delayed permission callback. The search
suite adds reset-during-read coverage. These are prepared regressions, not proof
of native app lifecycle behavior. Swift formatting and diff checks pass; hosted
compilation/runtime and focused native close/switch checks remain pending. Local
builds and inference remain deferred during the frozen full W1 cohort.

## Native search cancellation propagation prepared

Review found that the main search view created a detached SQLite read without
passing cancellation. It discarded stale results but could leave obsolete work
running until the core query deadline. SearchSession now owns the reader token,
cancels it on replacement/reset/task cancellation and passes it into both native
search views. The existing SQLite progress budget observes this token. Leaving
search stops active work while retaining completed pages, cursor and Back anchor.
Cancellation does not publish an error or imply an empty result.

Delayed-read regressions now check that replacement, clearing, task cancellation
and workbook reset actually signal the reader, not just discard its return value.
An additional next-page cancellation preserves earlier results and retries through
a real workbook search with a fresh token. Existing core checks cover cancelled
and expired search budgets followed by a usable query. These prepared checks do
not establish cancellation latency under a large live SQLite workload; that native
measurement remains pending. Formatting and diff checks pass; hosted compilation
and runtime checks for this change are pending.

Hosted run 40519770358 completed successfully for 9a2f58a, covering the earlier
small linked-asset/session changes and both app packages. The larger-file evidence
remains tied to 96b8528 and its specific passing step; newer composer and workspace
changes require their own completed runs. The frozen W1 cohort is now on block 4;
no complete-cohort performance conclusion has been made.

## Remaining workspace callback paths prepared

Table edits and undo/redo now use the same operation owner as imports and model
work, with cancellation checked before their atomic mutation. Late completion
cannot change the undo stack or error in a different workbook. Delayed native
drag/drop providers retain the original interaction, workbook and conversation;
close/switch invalidates the drop instead of importing into a new destination.
File pickers also compare the interaction generation, covering close/reopen with
the same workbook object. The bounded text-file viewer clears old content on a
new file and refuses a cancelled result or error. These app wiring changes pass
formatting/diff review; native compilation and interaction verification are pending.

The new workspace ownership regression in 9044e5e passed in hosted run
40523815521, alongside core and document checks. That workflow is still running;
this does not qualify the newer search cancellation or callback wiring changes.
The complete combined continuity/asset-preview checkpoint c9251aa passed run
40520155806. The redundant documentation-only run 40522177262 was cancelled to
allow current source checks to start; cancellation is not recorded as a pass.

## Bounded Home catalog prepared

Inspection found that every WorkspaceState refresh loaded up to 100 complete
non-row Items, including their document body and structured data, just to display
up to 20 recent titles. Large generated documents could therefore inflate Home
refresh memory even when none was open. Home now uses a distinct ItemSummary type
and a metadata-only SQLite projection capped at 20 entries by default. Row and
request exclusions occur before the limit. Exact version IDs, Source/Record
category, meaning, acceptance and asset identity are retained. Existing full-item
read APIs and original evidence remain unchanged.

The prepared core regression includes a 2.1 MB document body and 1 MB payload,
accepted-estimate metadata, a corrected version, an included asset and newer
internal requests/rows. It checks a bounded serialized catalog, exact current IDs,
original readability and unchanged workbook revision/integrity. Formatting and
diff checks pass; the new runtime check and app compilation await hosted CI. This
is not a full-app memory result. Synchronous metadata refresh can still contend
with database work; native responsiveness under active large queries remains an
explicit measurement/follow-up, not a completed claim.

## Search test compilation correction
Hosted run 40524238057 compiled the changed SearchSession but failed compiling its
delayed-read fixture: adding a token assignment made its continuation expression
require an explicit return. The fixture is corrected without changing product
behavior or assertions. The search check now runs before the slower product-model
module build so this inexpensive boundary reports earlier. Preserve that failed
run; no passing search runtime result is claimed until the corrected check runs.

The new recent-item catalog regression and the core/preview suites passed on
af702ee in run 40525067058. Its full workflow remains unqualified and inherits the
same search-fixture compilation error until this correction. Separately, the
complete 96b8528 workflow finished successfully (40520881612), including baseline
and native package builds and installation. That is the older large-file
checkpoint, not proof of the newer workspace/search/catalog app wiring.

## Current focused verification follow-up
The complete composer-control checkpoint 202d513 passed hosted run 40521849734,
including baseline/native package builds and install checks. Later workspace,
search and metadata changes remain tied to their own runs. Run 40524689438 on
e4f7225 failed at the same missing-return search fixture as 40524238057; the exact
compiler finding was inspected and remains retained. The correction is 426dd2d,
with run 40526063413 in progress. Newer runs must not inherit an older full pass.

The first five frozen W1 pairs have now been independently inspected: 130 jobs
including ten Ready primes pass validity checks, request hashes and generated
tokens match in each pair, all ten workers report closed, and no worker failure
is recorded. Block 5 is running. The full ten-block performance/condition gate
remains incomplete. Frozen sources were checked unchanged during this work.

This follow-up changes only documentation. Repository links and full dbmd
validation pass locally; the ongoing 426dd2d code workflow remains the relevant
compilation/runtime check rather than launching another identical app build.

## Corrected search runtime passed
On 426dd2d, hosted run 40526063413 passed the corrected search executable, including
reader-token cancellation for replacement/clear/task/reset, rejection of late
results, preserved earlier pages/anchor and a real next-page retry with a fresh
token. The core catalog regression, document/preview ownership checks, large-file
probe, checkpoint process-death checks and table checks also completed before it.
The full workflow and app package builds are still running. These focused results
do not establish native large-query interruption latency or final visible UI.

The prior af702ee full run 40525067058 failed after its passing core/catalog and
preview steps, before the test-helper correction. Retain that failed checkpoint;
the passing corrected search result belongs to 426dd2d, not to the earlier source.

## Search-scale qualification strengthened, prepared
The old benchmark reported aggregate times and limited recall booleans without
refusing a failed recall result, retained no complete warm sample set and ran the
document corpus only under an environment flag. The prepared v2 default covers
both 10k/100k corpora, preserves every sample and fixture, checks exact IDs and
complete multi-chunk paging, and fails its protocol result on semantic errors or
missed 100k latency/interruption targets. Hardware, actual source/binary hashes and
initial/final identity are recorded. Numeric sorting remains measured.

The cancellation probe reports a fast already-finished call as uncovered, retains
that observation and verifies that subsequent reads still work. It does not claim
to trace SQLite instructions or solve native MainActor responsiveness. The small
200-entry self-check now runs in CI/shared checks and uploads bounded JSON reports,
not large fixture databases. It cannot qualify 100k performance. The nearest-rank
percentile and changed query matrix are versioned rather than silently treated as
the earlier roughly 220 ms observation.

Formatting, shell syntax and diff checks pass. New compilation and small-fixture
runtime remain pending hosted CI; full reference-Mac measurement stays deferred
until the independently frozen W1 cohort ends. No local build, scale corpus or
model workload was started alongside W1. The complete workspace-ownership build
9044e5e has meanwhile passed hosted run 40523815521. The current 426dd2d workflow
has passed its baseline app/install checks and is building the isolated native
preview; its final result remains pending.

## Search-scale self-check artifact inspected
The prepared v2 benchmark compiled and passed its 200-row/200-chunk self-check on
9043fff in hosted run 40530670227. All 42 sampled reads passed their fixture
assertions. The multi-chunk case traversed three pages containing exactly its 20
document versions, without duplicates. Both cancellation calls had already
finished when Stop was requested, so interruptionObserved=false, required=false
and cancellationTargetMet=null are retained. This is explicitly no large-query
interruption evidence.

The 10,066-byte artifact 12745618078 was downloaded and its SHA256 verified as
06eb0384261ce2348deb4ceabc767c7ce4fb39317154e259fc62d81988c517fd.
Only the four expected bounded JSON members were read. All 35 source hashes match
9043fff; initial/final source and binary identities match, and the runner reported
a clean checkout. The runner is VirtualMac2,1 with Apple M1 (Virtual), macOS
26.6.2 and 7 GiB memory. It is not the physical reference Mac. The byte-preserved
result and receipt are in integration/evidence/2026-10-27-search-scale-self-check/.
The full workflow remains running; only this focused step is qualified.

Separately, the complete current application checkpoint 426dd2d passed hosted
run 40526063413, including core/catalog, document/preview/search, process-death,
grammar/model-lifecycle, both packaged apps/CLIs and installation checks. This
closes its automated build/regression gate, not the remaining native interaction,
whole-app memory, W1, occupied-context or scale gates.

## Frozen W1 seven-pair checkpoint
Worker files for blocks 5 and 6 were independently checked after the earlier
five-pair review. Both pairs contain all 26 valid jobs including their Ready
primes, exact request hashes/generated tokens, closed workers and no worker
failure. Cumulatively the first seven paired blocks contain 182 valid jobs.
The measured source hashes still match identity.json. The coordinator was
confirmed live with native block 7 in progress. No full-cohort latency or adoption
conclusion follows before the final three pairs and terminal conditions complete.

## External file copy integrity, October 27
The previous Open in another app action supplied the canonical included file
URL to NSWorkspace, allowing an external editor to overwrite saved evidence.
The replacement uses a persistent user-chosen copy, checks its streamed SHA-256
and byte count, and atomically publishes without overwriting. Native Save and
Open and exact composer commands share the operation. Copy completion is guarded
by workspace identity and cancellation before launching another app. Tests cover
included/linked copies, editing isolation, empty files, interruption and staging
cleanup, same-size corruption, package aliases, existing or competing files and
changed linked originals. These are prepared changes; compilation, execution and
visible native save/open behavior are not yet claimed.

Hosted run 40536758642 on 6c9da08 passed the core copy invariants and the search
self-check, then failed to compile the added preview assertions because their
helper requires an explanatory message. The repair supplies those messages.
The copy action also checks the displayed version before opening its save panel,
and destination ownership compares normalized filesystem paths. The failed CI
run is retained; a new full run is required.


After preserving W1, the primary development checkout fast-forwarded to 21a8cd2.
The complete local scripts/check.sh suite passes, including copy invariants,
preview commands, large-file checks and all existing search/agent/grammar gates;
links and full db.md validation also pass with zero errors and warnings. Native
visual copy/save/open checks remain pending.
## Complete W1 cohort and parity failure, October 27
Frozen 0e45190 completed all ten paired blocks (20 workers, 260 jobs including
20 Ready primes). Independent audit validates all 984 request observations,
485 unique serialized frames and prompt arrays, 93 unchanged source/binary
identities, successful worker shutdown and no surviving recorded processes.
The retained summary recomputes exactly. No paired block was excluded.

One warmup diverges: block 9, inventory_evidence, seed 9002, second request.
Its actual request frame and 7,059-token prompt match exactly. Both report
1,568 deduplicated KV tokens and zero matched prompt tokens. Generated tokens
first differ at zero-based offset 19, producing 230 native versus 234 reference
tokens. Both request the same evidence item; downstream prompt histories then
differ. Both final answers correctly cite 20 minus 2 equals 18. The trace locates
the discrepancy but does not establish its engine/scheduler/numerical cause.

Every workflow's native/reference median and p95 ratios stayed inside the frozen
5%/10% thresholds. Supplier: 1.0151/1.0168; formula: 1.0247/1.0093; inventory:
0.9833/0.9798; missing evidence: 0.9654/1.0043. These are retained observations,
not a passed performance gate: the protocol explicitly requires exact parity
for warmups too. Production adoption remains false. Do not erase this failure,
selectively exclude the warmup, silently relax the gate, or run another full
cohort before a focused diagnosis.

Full public evidence: integration/evidence/2026-10-27-workflow-cohort2-parity-failure.json.gz.
It preserves every JSON/stderr file and original-file SHA, with ordinary local
paths sanitized. Decoded request frames were checked for literal home/temporary
paths; model inputs come from the committed synthetic fixtures. The original
local run and frozen worker binary remain preserved. Compressed SHA-256:
99e7b90d29acbc1cd44f1a5395130c736a384a0985900828254cee5095174052. Uncompressed SHA-256:
f82a88441fbf409c5c0db5ec19698704996df05a73cd023cf1da3bc6b67cfb23.

## Hardware dictation permission checkpoint, October 27
The owner explicitly approved both speech and microphone permission. The native
preview opened the synthetic Spaces workbook and started dictation, but the
computer-use tool refuses access to macOS UserNotificationCenter. The owner was
asked to perform the macOS Allow clicks directly, not to reapprove the request.
No permission bypass or alternate access to the restricted system app was used.
Hardware capture/transcription is not yet established. The previous UI showed
only Stop for every active phase; a follow-up adds visible waiting/starting/
listening state and the same accessible value. The source change still needs
compilation and native visual verification.

The native release target compiles successfully with the phase indicator. Its
compiler also identified two file-action closures reading a main-actor item
property from background work; capture the immutable item ID at the button
action instead. The editor binding uses an explicit closure to retain inferred
isolation. This is a source correction; a rebuilt package and visual pass are
still pending the permission handoff.

On 75cb253, the native release target rebuilt successfully without warnings in
that rebuild, and all 14 synthetic voice lifecycle checks pass. Commands used:
SEVRA_NATIVE_CANDIDATE=1 swift build --scratch-path .build/native-product
--configuration release --product SevraDesktop -j 4; swift build --product
sevra-voice-checks -j 4; .build/debug/sevra-voice-checks. Native packaging and
visible status verification remain pending.

The pending dictation session was explicitly stopped in the native UI; the
button returned to Start dictation and no transcript was entered. A late
permission grant must not automatically begin capture. Leave the existing app
available for the owner to complete the macOS permission step, then start a
fresh session for one spoken phrase. Do not treat approval or a Stop icon as
proof of microphone capture.

Hosted 6bac991 run 40538012306 and latest 75cb253 run 40540174787 remain pending
at this checkpoint. The intervening a58903b run 40539699089 was superseded and
cancelled, not passed.

## D9 prefix diagnosis prepared, October 27
Prepare scripts/probe_workflow_prefix.py and its frozen protocol for the exact
W1 block-9 failing prefix, using the preserved worker and independent controller
identity. The helper now optionally accepts an explicit worker executable;
ordinary W1 callers retain the same default. Meaningful report checks pass for
incomplete/reordered schedules, bad jobs, power/thermal/roles, missing cache
counters, source drift, unexpected interventions and cleanup. Token divergence
remains visible without mislabeling a valid diagnostic as a passing W1 gate.
Actual D9 execution has not occurred at this checkpoint.


The first D9 attempt completed the reference prefix with valid jobs and clean
shutdown. At the same inventory request, its output differs from its own W1
reference baseline after token 19 (and from the W1 native baseline after token
22). This is observed within-reference variation, not evidence of a Swift-only
parsing difference or a proven numerical cause. The native Ready prime then
refused because copying the executable alone omitted its adjacent selected-model
resource. Preserve that incomplete attempt in
integration/evidence/2026-10-27-prefix-d9-missing-resource.json.gz.

The original release worker still has the exact frozen binary hash and complete
resource bundles. Add preflight checks for all three native JSON resources and
verify their bytes against the original Git tree before running any frontend.
The corrected D9 command will use that unchanged original executable and a new
output folder. Resource-missing regression checks pass. No product resource
fallback is added and no failed run is discarded. Full 6bac991 CI (40538012306)
has also passed, including both packages and installation checks.
## Full search-scale-v2 baseline, October 27
Run the release sevra-benchmark from clean 4ac137d on the M5 Pro 48 GiB Mac,
with no overlapping local build or inference. The native app was idle with
dictation stopped. Capture power/thermal/process memory before, during and after;
maximum observed thermal state is nominal. All 36 recorded source/binary inputs
remain unchanged. The new 10k and 100k row and document-chunk fixtures retain
correct recall, exact unique evidence across all 34 document pages, and observed
cancellation with a following successful read and unchanged revision.

The 100k row warm p95 is 203.990 ms; 100k document chunks are 275.292 ms. Both
miss the 200 ms target. Their observed Stop-to-return times are 0.101 ms and
0.061 ms. The 10k row/document warm p95 values are 15.738/24.314 ms. Broad
queries dominate; exact identifiers stay sub-millisecond in these synthetic
fixtures. No UI, cold-cache or general-device qualification follows. Preserve
the failing results before optimizing the query.

Public raw reports and conditions: integration/evidence/2026-10-27-search-scale-v2-first-full.json.gz.
Compressed SHA-256: 06c2ca06553d79930b87cca2a52a0f8018ef10303df5c107223b0883f1048472.

## Complete D9 repeatability result, October 27
The corrected diagnostic on controller 22cca90 used the preserved 0e45190 worker
and original adjacent resources. All twelve jobs in four fresh workers completed
correctly, with no sampling/condition/cleanup failures. Independent audit rehashed
all thirteen frozen inputs, twenty-two observed requests, six unique wire frames
and six unique prompt arrays, recomputed the summary exactly and confirmed every
recorded worker/helper/reference PID closed.

Both native repeats matched each other and the last reference repeat completely.
The first reference repeat diverged from the last reference at inventory request
two, output token 19, despite identical request bytes and preceding history. The
first reference finished in two requests while the others used four; all gave the
correct cited stock balance. This demonstrates reference repeatability failure,
not a proven Swift bug or a root cause in any particular kernel/cache operation.
Timing/adoption qualification stays false. No full W1 rerun or gate weakening
followed this result.

Archive: integration/evidence/2026-10-27-prefix-d9-repeatability.json.gz, 406932
bytes; uncompressed SHA-256
5296c2925f62e95b7975d673122238d21c2900ecda521b1a1e728b2e398a5523.
It contains the full four worker arms, root summary, identities, request/prompt
artifacts, sampling and independent audit, with local paths sanitized. The first
missing-resource attempt is retained separately. Search profiling began only
after all D9 workers had exited.

## Bounded snippet retrieval, October 27
Search keeps the existing lexical/filename ranking, filters, best passage and
revision-bound pagination. It fetches snippets for only the displayed IDs using
one FTS cursor per nearby group. Each group spans fewer than 4096 row IDs; sparse
hits split into separate groups. Unary + on rowid membership prevents SQLite from
restarting the full-text query per hit, while ordinary lower/upper bounds still
seek the index. Membership remains explicit so neighboring evidence never leaks
into the page. Filename-only matches retain their stored excerpt. The existing
read transaction and cancellation/deadline budget cover all groups.

Seventy core checks pass, including a new sparse/dense/filename-only/diacritic
fixture comparing exact snippets, locators and ranks across page sizes. The
full 100k measurement remains pending at this checkpoint. The earlier failed
latency result is preserved.

## Full search-scale repair verification, October 27
The complete unchanged search-scale-v2 protocol passed on clean committed
48b1a30418e61b05983e0db5cb31f81f877735c8. Warm p95 fell from 203.99 to 136.47 ms for
100k rows and from 275.29 to 172.31 ms for 100k document chunks. The 10k results
were 8.38 and 11.75 ms. All sampled recall assertions passed, and document paging
visited exactly 1000 unique documents in 34 pages at both scales.

Stop interrupted the active 100k calls in 0.081 ms (rows) and 0.205 ms (documents),
followed by successful reads at the same workbook revision. These are call-level
measurements, not UI response measurements. The 193 process samples had no errors,
nominal thermal state and an observed peak physical footprint of 144147176 bytes.
The host remained on AC with no overlapping local builds/inference; its idle preview
app and unrelated OS activity were uncontrolled. All 36 source hashes match the
recorded commit and end-of-run identity; the release executable is unchanged.

This completes the synthetic reference-Mac warm latency/recall/cancellation target,
not OS-cold, whole-app, all-corpus or wider-device qualification. Full regression
is running separately after the benchmark. Archive:
integration/evidence/2026-10-27-search-scale-v2-batched-snippets.json.gz (30141 bytes),
SHA-256 dd7ae1f33b09e622859ab07d01a979ff49816ec9102db73093dc3cc1264151c2;
uncompressed SHA-256 8d74730632d3d625eedcbdd84f315e51011ead4582cbc9ab0de1acbb868ef2cb.
The earlier failed full run remains preserved. No repeated benchmark or broader
speed claim follows without a new change or unresolved concern.

## Search repair full regression and native build, October 27
On 48b1a30, scripts/check.sh completed with exit 0, including 70 core checks,
15 document lifecycle checks, 14 voice lifecycle checks, 30 native adapter/setup
checks, the exact tokenizer/stream/grammar fixtures, search/preview/product
lifecycle checks, performance-report refusals, link gate and full dbmd validation.
The native release SevraDesktop build also completed with no warnings. Logs and
commands are retained in integration/evidence/2026-10-27-search-snippets-regression.json.gz.

This compiled build is newer than the packaged preview currently open for the
human macOS-permission handoff. It has not replaced that running bundle and does
not establish hardware dictation or the new visible external-copy journey. Hosted
workflow 40540174787 on 75cb253 passed; the latest 48b1a30 workflow is still running.
The search performance run ended before regression/build work resumed.

## Actual active-job context probe started, October 27
The first invocation on frozen 48b1a30 supplied the resolved assembly instead of
the installation root. Both arms stopped before inference with a model-assembly
lookup refusal and unloaded. Source, binary, engine and grammar identities stayed
unchanged. This is invalid setup, not a context outcome. Full receipts:
integration/evidence/2026-10-27-active-context-wrong-root.json.gz.

The corrected invocation uses the installation root with its selected-pack
symlink, unchanged installed weights, the same debug worker and frozen fixture.
It runs the specified 32K maintenance and 64K reference arms sequentially, with
no overlapping local builds/inference. The 32K job has reached two real active
checkpoints; final correctness and the reference arm are still pending. Original
failures remain retained. This does not enable compaction or satisfy C12/C13 in
full. Final results must replace this in-progress status before assessing success.

## Active-job v1 fails exact facts and uncompressed capacity, October 27
The corrected actual-model run on frozen 48b1a30 is complete. Maintained32K used
twelve responses and three active checkpoints, then reported completion and saved
one draft. Independent inspection finds four swapped label/value associations:
CEDAR 0.35 vs expected 0.31 mm, IRIS 0.34 vs 0.32, WILLOW 0.32 vs 0.34, and BIRCH
0.31 vs 0.35. It also created two Receiving review spaces. The saved draft has
thirteen real lines; this is not a newline-parsing false failure. Its status and
meaning remain draft/estimate. The first assertion failure prevented later
in-probe assertions; the independent audit supplies the additional duplicate and
state findings without claiming the skipped assertions passed.

Uncompressed64K completed eight responses and reached 60455 observed prompt
tokens, then failed with Prompt exceeds the native context limit. It created one
working space and no memo. The two arms took 226.19 and 254.64 seconds including
verification; these are functional observations, not latency qualification.
Both models unloaded and no native helper remained. Sources, debug binary, engine
and grammar stayed unchanged. Both workbook integrity checks pass. Independent
SQLite inspection confirms all fourteen original items and their heads, plus
inventory effects and starting balances, are unchanged in each arm.

Archive: integration/evidence/2026-10-27-active-context-first-full.json.gz,
161649 bytes, SHA-256 c76f2e3bde683d1a6f5c01cae1a3f62a8d00ee7b3325f3acea817b3dbb6e4c17;
independent findings: integration/evidence/2026-10-27-active-context-first-full-audit.json.
The wrong-root setup attempt is separately retained. No C12/C13 or automatic
compaction pass follows. Next repair is the bounded original-evidence and
completed-artifact projection described in [[records/specs/conversation-context]],
then an explicitly scoped actual-model recheck. The failed 64K reference remains
visible and must not be silently enlarged, dropped or relabeled as a pass.

## Continuation evidence repair prepared, October 27
Implemented bounded exact read evidence and completed-space identities in host
continuation state, with no citation or mutation authority added. The model policy
requires values to stay attached to their versions and titles, reuse of saved
spaces, and explicit retrieval for omitted details. Current core checks pass 73/73;
synthetic agent checks pass, including inspection of retained evidence after
repeated maintenance. Unicode with an embedded NUL and forged-text refusal are
covered. The actual-model repair replay is not yet run. Its preregistered scope
and bounds are in [[records/specs/conversation-context]].

Hosted workflow 40544819323 on 48b1a30 completed successfully. This supersedes its
in-progress status above. No new hardware dictation or visible external-copy
result is claimed; the running native preview bundle is preserved while the
manual macOS permission handoff remains pending.

## Maintained context repair and live dictation, October 27
Two real-model maintained32K repair replays on b1e6e5e pass every unchanged v1
functional assertion: twelve responses, four checkpoints, exact eight-report
associations, one space/draft, original and corrected packing values, all-source
lineage, unchanged original history/inventory, integrity, portable reopen and
successful unload. The first overlapped the approved human dictation test; an
explicit conditions addendum preserves that departure. The second ran after
recording stopped with no concurrent local build/inference. Both retain original
identities and full traces. Independent audit confirms all fourteen fixture items
match failed v1 and remain unchanged with their heads and earlier messages.
Archive: integration/evidence/2026-10-27-active-context-maintained-repair.json.gz,
191120 bytes; uncompressed SHA-256
0516b45e4a9f92171f1ed2af438b9284092db2b4e0585417dd4d5f4155d57165.
The earlier 64K failure and remaining C12/C13 cases remain unresolved.

The owner completed macOS microphone/speech permission prompts. In the packaged
0e45190 preview, real speech produced the exact requested phrase Create a receiving
report in the composer. Explicit Stop restored the Start dictation control. The
message was not sent. The driver requires on-device recognition; no audio artifact
was retained. This passes the single-phrase hardware path, not multilingual,
long-session or noisy-room qualification. Evidence with executable identity:
integration/evidence/2026-10-27-live-dictation.json. No further permission approval
is needed for this already authorized test scope.

## Background refresh and copy UI verification, October 27
The new window snapshot/session passes focused preview checks and the complete
scripts/check.sh suite on runtime sources at 7de4843. The suite retains 73 core
checks, 15 document lifecycle checks, 14 voice lifecycle checks and the native
adapter/tokenizer/grammar/agent/search/performance refusal checks. Removed unused
Bool-result warnings in the preview test harness, then rebuilt and reran that
focused suite. Native release app and CLI builds pass without warnings.

Repackaged only after confirming the prior preview process had closed. Installed
resource checks with build-tree access denied, nine missing resources, altered
Metal refusal, missing-model guidance and strict signature checks pass. Both
products load 1888 Metal functions; no baseline/Python inference symbols are
linked. The preserved baseline app is unchanged.

In the rebuilt preview, a new synthetic workbook loaded Home; the text command
open a copy displayed the native Save and Open panel and opened the chosen copy
in TextEdit. Editing/saving that copy changed its hash, while source and included
asset hashes stayed unchanged and integrity passed. A CLI-created source appeared
on Home through polling. A text-created tangent showed its own messages, returning
to main restored the original history, and close/reopen retained the saved data.
The new microphone control exposes its Local AI idle state; dictation stayed off.

Logs, exact commands, binary hashes and focused UI/audit observations are retained
in integration/evidence/2026-10-27-context-refresh-ui-verification.json.gz. These
checks do not qualify large-file rendering/memory, every synchronous editor action,
VoiceOver, all keyboard journeys or release installation.

## Native large-media qualification and release repair, October 27
The visible app was exercised with a fully written 2,148,532,224-byte, 48 kHz stereo
PCM WAV containing silence, as both an included asset and an external reference.
It is not a sparse file or a padded video. Playback and seeking to 03:03:20 within
03:06:30 passed; linked verification showed progress, Stop/Retry worked, and a
same-size one-byte external change was rejected. The included copy retained its
original hash. This initial pass exposed two failures: the linked source's generic
extraction text said File included, and a paused AVPlayer still held the WAV open
after its workbook closed. The initial result remains failed in the evidence.

PlaybackRegistry now separates pause from release. Closing an owner detaches the
AVPlayerItem even while SwiftUI retains the player. Normal viewer exit, explicit
compact-player close and replacement release media; keep-playing navigation
preserves the intended compact player. Retry/relink releases the prior preview,
and an inactive workbook cannot register a late player. Dictation only pauses,
retaining the item for explicit resumption. A real AVPlayer regression failed
before the fix and passes afterward, including isolation from another owner.

Extraction messages no longer assert inclusion. A narrow compatibility projection
also fixes the two older native unsupported/PDF-limit messages for existing books,
including retained-index failures, without changing their stored history. Other
parser messages remain unchanged. The same projection serves viewer/tool status
and pending intake. The new core check verifies both ownership modes, reopen,
unchanged revision and custom-parser preservation.

The rebuilt preview passed both large-file playback/seek paths, compact playback
while navigating, compact-player close, Stop/Retry, same-size changed-original
refusal, workbook close with keep-playing enabled, and close during active hash
verification. Native lsof checks found no fixture WAV descriptors after those
close actions. The final app process exited, and packaged CLI integrity checks
passed with both original hashes. UI status was corrected without reindexing the
old fixture. No model, build, download or dictation ran during either UI sampling.

The repaired app had 1,247 process-footprint observations and a lifetime peak of
104,399,952 bytes, about 99.56 MiB, below the declared 512 MiB ceiling. This measures
the app process, excluding shared macOS media services. It does not establish
all-codec/video/image behavior, simultaneous inference, cold-storage latency,
remote-volume hard deadlines, every retained window object's release, or wider
hardware. Keep broader J01–J10, context and production-adoption gates open.

The complete scripts/check.sh suite passes, including 74 core and 15 voice/media
checks, document/preview/search/agent/native frontend/grammar/performance evidence
checks. Native release app and CLI builds plus installed resources, missing/altered
resource refusals and signature checks pass. The preparer script also completed a
fresh independent fixture and integrity check. Reproduction is in
[[records/operations/build-and-run]]. Source hashes, both app identities, original
failures, native observations, per-sample memory, byte/handle audits and build/test
logs are preserved in integration/evidence/2026-10-27-large-media-ui-repair.json.gz.
Its uncompressed SHA256 is
9b4a8464281b6f85aaa50599780154d93303e000e6e60ddaf344b61ed9a1d126.
The repaired app executable SHA256 is
cd43caa3a6275ead7e38d3f934ed438c1ab4ae57754b6440a6d9ddec43275312.

## Isolated native extraction checkpoint, October 27

Document text/PDF/OCR/XML extraction now runs in a dedicated Swift helper shared
by desktop and CLI. The parent controls index publication and source validation;
no database or workbook lock descriptors are inherited. Two per-host parser slots,
a parent deadline, a sampled memory guard, bounded streams and an orphan watchdog
contain parser faults and allow cancellation of uncooperative synchronous work.
The helper remains alive through stdout writing so its watchdog also covers a
blocked result pipe. Missing helpers and incomplete/invalid terminal results fail
explicitly. Original bytes and any prior index survive failure and support retry.

Twelve focused checks pass in debug and optimized native release, including a
real helper whose parent dies with stdout blocked. The complete scripts/check.sh
suite passed with the first eleven checks; the twelfth descriptor-inheritance check
was added afterward and then passed in both configurations. No production code
changed after that full regression. Baseline build/install/update/uninstall and
skill/conflict checks pass. Both packaged helper layouts extract text/PDF/DOCX
with build-tree reads denied. Native resource/signature checks pass, including ten
missing-resource cases and altered-resource refusal. No Python/model runtime is
linked into the extractor.

The rebuilt native app included a text file, found MARIGOLD-427 and opened its
original with Text indexed. An intentionally invalid PDF produced Cannot read PDF;
Home retained the original with Intake needs attention, and the previous source
remained usable/searchable. Workbook verification and byte hashes pass; app quit
left no parser process. This UI check does not establish every supported format.

Q11 remains partly open: this is process fault isolation, not a security sandbox;
structured table ingestion, archives, file transcription and native viewers are
separate paths. The memory limit is sampled; source filesystem IO outside parsing
is cooperative. Concurrent maximum extraction plus inference and wider hardware
are not qualified. Native adoption and automatic compaction remain gated.

Evidence: integration/evidence/2026-10-27-isolated-extraction.json.gz, uncompressed
SHA256 e1667c89b8efa36ec8836e37d5609d86d0cba6a7045d14223a2f82ddb75f3b6d.
It retains source/binary identities, sanitized logs, package checks and UI audits.
The previous media commit's hosted CI 40557861669 passed. This extraction checkpoint
has not yet received a hosted CI result.

## Conversation and Threads refinement, October 27

Applied the owner-approved UX refinement recorded in
[[sources/notes/2026/10/conversation-threads-refinement]]. The main pane displays
Conversation. The picker groups optional discussions as Threads with descriptive
titles. Start a thread and Back to conversation have explicit text equivalents;
Let's explore this separately opens naming, while Start a thread called followed
by a title creates it directly. Chapters remain optional menu/message headings.
Persisted conversation IDs and the legacy tangent API/CLI spelling remain compatible.

Share summary with conversation opens an editable selection seeded from a completed
answer. Cancel publishes nothing. A message context menu can choose an exact earlier
exchange; an explicit text summary can also be shared without inference. The host
saves selected text and its original conversation/message reference. Sharing does
not accept records, duplicate workbook business data, expand history retrieval or
enqueue an AI turn. The shared contribution remains historical information under
the existing authority rules. CLI thread and share-summary use the same core.

Two new core checks pass for phrase/negation/title handling and summary provenance,
unchanged accepted inventory, no model run, scoped history, incomplete-message
refusal and reopen. All 76 core checks and the complete regression suite pass.
Native release builds/resources/signatures pass. A separate final packaged CLI
check verifies thread, legacy tangent, selected summary, exact provenance, no
business/model mutation and integrity. An initial test used an internal DB property
and a later app build caught catch-variable shadowing; both were corrected and the
failed build logs are retained with successful reruns.

Visible native testing verified Conversation default, text-driven named thread
creation/return, the Threads picker, summary editing/cancellation, sharing and
clicking the original exchange link. The first pass exposed duplicate command text
in main. The repaired app records those commands in their originating thread and
copies only selected findings to Conversation. A fresh fixture verifies the repair,
direct naming, return, zero inference/business mutations and workbook integrity.
The app was quit and dictation remained off throughout this UI pass. These are
synthetic seeded answers, not fresh model-quality or microphone measurements.

The screenshot review passed for the summary sheet. The accessibility tree grouped
message text and did not expose a separate provenance-link node. Link clicking
works; keyboard/VoiceOver exposure still needs explicit qualification. This does
not close all J01–J10, C12/C13, native engine parity or release gates.

Evidence: integration/evidence/2026-10-27-conversation-threads.json.gz, uncompressed
SHA256 8be5592c3c6dfdd763bf97d55563b5c2d95c54efef5ed59298894852651de16b.
It preserves before/after UI audits, exact source/app/CLI identities, failed and
passing build logs, full regression and package checks. The final CLI addition was
built and smoke-tested after the full suite; it changes no core or UI behavior.
Hosted CI for extraction e27ae39 was still running; no new hosted success is claimed.

## Conversation accessibility checkpoint, October 27

Conversation messages now remain separate accessible groups with speaker/status,
selectable rich text, exact link nodes and named assistive actions. Shared actions
also appear in each message menu and the active workbook's native Conversation
menu. Command-L focuses the composer. Recent exchanges are bounded to the twenty
most recent visible messages. Closing a workbook removes its menu actions; switching
workbooks changes the owning state. Save failures now surface instead of being
silently discarded.

One parser supplies inline and menu links. It preserves formatted Unicode labels,
item versions, locators and original-message identities, merging adjacent styling
runs and deduplicating menu destinations with a set. Unsupported application/file
schemes and malformed or ambiguous workbook routes retain their visible text but
cannot be activated. The navigation layer does not change retrieval authority or
accept business records.

Focused checks cover those invariants and 2,000 unique links. The full regression
suite passed after the message/menu changes, including 76 core, 12 extraction and
15 voice/media checks. The final set-based deduplication refinement was made after
that run, then passed focused checks, native package/resource/signature checks,
baseline build/install/update/uninstall/skill-conflict checks and another visible
native UI pass. Swift formatting checks on the three new files pass.

Synthetic native UI checks opened the exact Receiving.txt evidence and original
exchange through named accessibility and menu actions. Row-menu arrow keys plus
Return activated the original exchange; Command-L focused the composer. Native
Conversation actions followed a second workbook and became unavailable after
close. Original source hashes, messages and provenance payloads remained unchanged;
workbook integrity passed and no model turn or business mutation ran. The app was
quit, and no new microphone recording or external URL activation occurred.

Keyboard-only navigation through the application menu bar remains unqualified:
Control-F2 did not establish focus through the UI tool, which also rejects the fn
modifier. Shift-Tab remained in the text field with the current Mac preferences;
Option-Shift-Tab inserted a tab, cleared without sending. Menu activation through
accessibility worked, but that is not a spoken VoiceOver session. No system setting
was changed. Dark-mode requalification and broader J01-J10 coverage remain open.

Evidence: integration/evidence/2026-10-27-conversation-accessibility.json.gz,
12,049 compressed bytes; uncompressed SHA256
22008086456cc68188f631424c1d017ec69c6d2fd6ad010de2a286c4770ed91c.
It preserves source/binary hashes, sanitized build/check logs and explicit UI
observations and limits, not raw AX transcripts or a screenshot collection. All
recorded source and binary hashes were reverified before the documentation
checkpoint. Hosted extraction CI 40562440542 passed, superseding earlier pending
entries. Threads CI 40564561986 is still running; this checkpoint is not yet pushed.

## Structured intake isolation and persistent recovery, October 27

CSV/TSV and XLSX file parsing now use the same bounded native helper and shared
per-host worker slots as text/PDF/OCR extraction. The generic typed reply keeps
old text extraction compatible. XLSX text indexing calls its parser within the
existing helper, without recursive worker spawning. The host validates complete
structured results, rechecks original hashes and alone publishes datasets, lineage
and resumable batches. Failure keeps originals and existing searchable content.
This is fault isolation, not a security sandbox.

Bounds include 32 MB CSV input, one MB fields, 500 columns, 100,000 rows per sheet,
one million dense cell positions across all sheets and 32 MB of expanded values,
formulas and notes. Repeated shared strings and inserted blanks count. CSV parsing
checks cancellation without constructing a character array; EOF row/column limits
and quoted empty records are corrected. XLSX column arithmetic and supplied row
numbers refuse overflow or invalid ranges instead of trapping or inventing a row.
Existing shared strings, sparse rows, dates and cached formula evidence still pass.

A retained failure demonstrated that successful text indexing followed by refused
table parsing disappeared from pending intake. Structured attempts now persist
running/failed/cancelled/ready state separately. Home and CLI retain the error and
Resume action after reopen. Ready attempt identities prevent a late cancelled
parser from overwriting a newer successful import. Operational status updates are
recorded; a failed parse does not publish table rows or inferred business events.

Nineteen focused checks pass in debug and optimized native release, including
structured crashes, deadline/cancellation, invalid replies, source changes during
parsing, exact CSV boundaries, malformed encoding, dense expansion, reopen/retry
and concurrent status ownership. Shared text-worker checks retain memory, output,
descriptor, two-slot and real orphan termination coverage. The full scripts/check.sh
suite passes with 77 core checks, including XLSX coordinate/shared-string limits.
Both packaged app and CLI helper layouts pass text/PDF/DOCX and CSV/XLSX reads with
the build tree denied, preserving cached formulas. Baseline installation/update,
standalone CLI, skill conflicts and uninstall/workbook preservation pass. Native
resources, ten missing-resource refusals, altered resource refusal and signatures
pass. New production/parser sources pass strict Swift formatting checks.

The first visible package imported the synthetic CSV and XLSX through native
file-list selection. Tables displayed Copper washers, quantity 12, the multiline
note, Brass bolt A442 and saved value 12. An invalid-coordinate XLSX remained as
an original with an explicit error; both good tables stayed usable. Initial Go to
Folder automation repeatedly reset to a slash. Quit/reopen and file-list selection
completed the imports; no root cause is claimed for the path-entry failure.

The final package opens the retained wide-CSV fixture with a persisted table error
and Resume. Retry preserves that error and creates no dataset. Its original opens
with Text indexed. Close/reopen retains the pending issue, and the light-mode
layout was visually checked. Workbook integrity and original hashes pass. No model
or microphone turn ran; the app was quit and no parser process remained.

Earlier build failures are preserved: a -j4 command typo, optional dictionary
access during the status implementation, and a concurrency fixture that still had
its text extraction queued. The corrected fixture indexes its source before racing
two table attempts; the unchanged no-pending-status assertion then passes. The
initial package's missing persistent table-error result remains in the evidence.

Evidence: integration/evidence/2026-10-27-structured-intake-isolation.json.gz,
29,324 compressed bytes; uncompressed SHA256
da480fca877d81b268ab1af8cc806e44c232914f32b502451dd9351366a6f62a.
It retains 50 build/test logs, exact final source and binary identities, initial
failure receipts and native UI/audit observations. Some builds overlapped functional
checks; no speed or whole-app memory qualification is inferred. Host column inference
and row-dictionary materialization remain outside parser isolation. The new running
status marker has no dedicated host-kill test yet. Archives, file transcription,
viewers, full keyboard/VoiceOver, C12/C13 and engine adoption/release gates remain
open. No production native-engine switch or automatic compaction was enabled.

## Coherent UX consistency pass, October 27

A further owner-requested review was relayed from the design discussion and is
preserved in [[sources/notes/2026/10/ux-consistency-review]]. The ephemeral chat's
history API was unavailable; the relay is not a new human usability study. Its
requirements refine the existing plan, with no engine, storage or authority reset.

Rechecked latest code: WorkspaceState still has one shared prompt and clears the
message anchor on conversation change, so per-thread drafts/reading positions are
open. Thread creation still opens naming; Back to conversation is in menus. The
normal message window is bounded to 100 without an older-history browsing control.
The space picker remains a flat searchable list, and thread orchestration is not
exposed in the current model tool definitions. These remain implementation gaps.

The sharing observation is partly superseded: 75511b8 already added editable
selected-summary review/cancellation with exact origin payload/link, no automatic
acceptance and no model turn. 03163ed exposes its links/actions accessibly. Historical
shared messages retain their original representation and authority envelope; verify
clear original attribution in the complete journey rather than rewriting evidence.

Execute as one flow, in this order:
1. Persist scoped composer drafts and reading positions; cover switching, provenance
   jumps, delayed dictation, interruptions and reopen without draft migration.
2. Immediate provisional-title thread creation, visible identity/return, and shared
   scoped host actions for natural voice/text and native controls. Basic controls
   bypass inference; ambiguous/consequential actions retain review and honest failure.
3. Bounded older-history browsing/search and reliable return-to-latest, then complete
   Home/recent/pinned space navigation and context in focus/narrow layouts.
4. Verify scenario/proposal labeling, selected-summary attribution, explicit acceptance,
   correction and undo across the full J11 invoice/supplier journey in
   [[records/specs/product]]. Reuse passed lower-level checks and add meaningful
   ownership/navigation regressions, not a duplicate implementation-only test suite.

Keep actual observations separate from targets. J11, equivalent voice/text paths,
keyboard and narrow-window context remain open. Uncoached everyday-user usability
remains unvalidated until observed. Continue reliability, extraction, native-engine,
context and packaging work without treating the Threads label change as completion.


## Scoped composer and reading-state checkpoint, October 27

Implemented P06b/S16a in the shared core, the native conversation coordinator and
the existing SwiftUI workspace. Each conversation has versioned presentation
metadata, a 128 KB draft, at most eight saved alternatives, and an exact message
plus intra-message fraction or follow-latest state. The envelope is bounded to
1.2 MB before loading and before publication. Normal typing debounces for 600 ms;
switching, provenance navigation, close, quit and portable-copy export await the
pending writes. Neither keystrokes nor scrolling advance business revisions,
append messages or create searchable evidence. Portable snapshots preserve saved
drafts and the native copy dialog states that explicitly.

Small persistence transactions run off the UI actor with bounded process-lock
acquisition and short SQLite busy waits. Writes serialize later keystrokes before
acknowledging a flush. Compare the originally read draft before changing text.
Conflict or storage failure leaves the composer visible and blocks losing it;
Keep both preserves the other text. Restoring an alternative preserves the current
one. A full alternative list refuses another save without losing text; removing
an explicit old alternative permits the pending save. A reading-only update
preserves and exposes a newer external draft. Dictation callbacks also check
window ownership and changing-conversation state.

Native scrolling observes the clip view without replacing its keyboard/scroll
behavior. Thread changes and reopen restore the same message and fraction. Polling
loads around the reader when new messages arrive, and rejects a pending window
that no longer contains the reader's current anchor. Return to latest is explicit.
The last active conversation is a local preference for that workbook, while drafts
and positions remain in the package. Existing preview/document state is separate.

Verification:

- Final scripts/check.sh passes: 77 core, 19 extraction, 16 document checks and the
  expanded preview suite, plus the existing deterministic voice, grammar, workflow,
  search, context and integrity checks. Focused coverage includes concurrent flush
  callers and a later edit, exact Unicode, independent main/thread drafts, reopen,
  external conflict, keep-both/restore, reading-only merge, three-second busy refusal
  and retry, invalid scope/size/fraction rollback, FTS exclusion, portable roundtrip
  and recovery when eight alternatives are already retained.
- Both optimized app/CLI/helper builds and packages pass. Isolated baseline install,
  update, unrelated-file refusal, skill install and uninstall preserve the workbook.
  Native installed resource/signature and document/table extraction checks pass
  with build-tree reads denied. The final export-dialog-only change was rebuilt,
  repackaged, checked for resources and observed in the native app after the full
  suite; it did not change the core or extraction helper.
- The visible native fixture returned to the exact unsent main draft and scrollbar
  0.7472084724300679 after a thread roundtrip. It restored exchange 21 through a
  message action and a real pointer click on the inline link. Return to latest
  reached scrollbar 1 without clearing text. Immediate Command-W and Command-Q
  after edits retained the exact drafts; reopen restored the last thread or main
  and saved reading position. The final build remained on exchange 21 after 120
  new synthetic messages, rather than switching to the latest 100.
- An external synthetic writer and local editor produced different drafts. The
  native close was refused with the local text visible; Keep both retained the
  external text, and Restore to composer preserved the preceding local text as an
  alternative. Final SQLite audit found both drafts, 167 fixture messages exactly
  as inserted by the fixture, and integrity ok. None of the composer text was sent.
  The portable-copy disclosure was visible; Cancel retained the draft, and the app
  quit cleanly. No microphone or model request ran during this checkpoint.

Retained failures and limits: the first new async assertions used the synchronous
require autoclosure and failed compilation; corrected explicit Boolean assertions
pass. An initially malformed synthetic link was ignored, then a separate correctly
formed link was added. An accessibility-tool link click produced no navigation;
native menu and screenshot-based pointer clicks worked. This is not evidence of
spoken VoiceOver or uncoached usability. A hard kill can lose the last debounce
interval; no new forced-kill or physical disk-full test was run. OS writes/fsync
can outlast the lock deadline. Older-history paging/search controls, immediate
thread creation, ordinary-language recovery, complete keyboard/VoiceOver and J11
remain open. Engine parity, compaction, broader memory/hardware and release gates
are unchanged.

Evidence: [conversation-state verification](../../../integration/evidence/2026-10-27-conversation-state.json.gz),
30 retained logs, source/binary identities and synthetic UI/SQLite observations.
Uncompressed SHA-256:
`e55a79c6337995908c2ce0bf76a7866a36f620e11b2f9fefa83354fc6df05eb3`.


## Immediate thread and bounded history checkpoint, October 27

Implemented P07b/P06c in core, native UI and CLI. Starting a thread flushes the
current draft, creates a provisional plain-text title and selects the empty thread
without a naming sheet. The exact parent supplies context. Explicit rename uses a
compare against the title originally shown, refusing a concurrent rename. Start and
rename use mutation tokens for safe retries. Main cannot be renamed. The thread
picker, title and visible Back to conversation remain beside the composer in focus
mode. Legacy CLI aliases retain compatibility; start-thread and rename-thread are
available in both packaged CLIs.

Workspace snapshots now use conversation-local keysets, not a global row-id window.
Each contiguous visible window contains at most 100 messages and 2 MiB of bodies,
including its exact anchor. Sibling messages/tool receipts cannot displace it.
Earlier/later windows overlap so the reading observer preserves the user's place.
Search uses existing FTS, 20 snippets per page, scoped visible roles, a bounded
previous-cursor trail, background reads and a three-second lock/SQL budget. Query,
conversation and close identities reject stale publication. A failed page keeps the
previous results and retry cursor. Opening a match saves the draft and navigates to
the original; it does not send text or grant action authority.

Verification:

- scripts/check.sh passes: 79 core, 19 extraction, 16 document checks, the expanded
  preview suite and the existing voice, search, context, grammar, agent and workflow
  checks. Focused tests cover interleaved sibling/tool messages, complete earlier
  and later traversal, a large-body contiguous window, cancellation, scoped cursor
  refusal, duplicate-title disambiguation, idempotency, stale rename and reopen.
  Async search tests cover late results after query/scope/close, bounded replacement,
  previous-page restoration and failed next-page retry.
- Both optimized app/CLI/helper packages build. Baseline isolated install, update,
  skill installation, unrelated-file refusal and uninstall pass. Native resource,
  signature and installed extraction checks pass with build-tree reads denied.
  The final app-only timestamp display change was rebuilt, packaged and visually
  inspected after the suite; core and helper binaries were unchanged.
- Native UI opened a copied 167-message fixture. Start from exchange 21 opened an
  empty thread immediately, then rename to Delivery dates preserved its unsent
  draft. Focus mode retained title, return and composer. Back restored the exact
  main draft. Command-Option-F supplier search paged from exchange 45 to 25 and
  back. Search for Exchange 03 opened that exact original at the top of the view.
- Later/earlier controls made the adjoining messages available while retaining the
  visible boundary position. Return to latest reached scrollbar 1. Thread search
  excluded all main supplier matches. Quit/reopen restored Delivery dates and its
  draft, then main's saved draft/reading anchor. Final search showed a localized
  date. App quit with dictation off and no text sent.
- Independent SQLite and packaged-CLI audit confirms the original 167 messages
  and item rows are byte-for-byte equivalent at the value level, the new thread's
  parent is exactly exchange 21, both drafts are intact, and integrity passes.
  Both packaged CLI variants create/rename a thread without changing messages.

Retained failure: the first preview test compile inherited MainActor isolation in
an inline fixture helper; moving the stateless helper to file scope fixed it. UI
observations are agent-operated synthetic checks, not spoken VoiceOver or uncoached
usability. Generic mutation locking is still unbounded for thread writes; draft
flush and reads have deadlines. No new model, microphone, engine parity or context
qualification ran. Builds overlapped functional checks, so no speed or whole-app
memory claim follows. Ordinary-language actions, Home/recent/pinned organization,
J11 and the engine/context/distribution gates remain open.

Evidence: [conversation-navigation verification](../../../integration/evidence/2026-10-27-conversation-navigation.json.gz),
19 retained logs, source/binary identities and synthetic UI/SQLite/CLI observations.
Uncompressed SHA-256: `b8e15f5e301b189268d345a179a593870544f69298bee5a2775c2a3c95632e85`.

## Scoped natural-language conversation actions checkpoint, October 27

Implemented A12 across the shared agent, both inference adapters, native window
and CLI result. Ordinary submitted text or dictation can request a new discussion,
rename the current thread, return to main, or prepare findings for review. The
host supplies the live request/conversation and available actions. Dynamic schemas
preserve these capabilities through reference annotation/context reconstruction.
Unavailable targets require clarification; creating a new discussion must not
substitute for renaming another one. This is capability enforcement, not complete
semantic intent verification.

Core source selection keeps an exact completed exchange from the current thread;
siblings, inherited parent messages and later messages are refused. Default branch
selection includes the latest answer. Start/rename use the existing idempotent
operations with three-second lock/SQL budgets and cancellation. Rename checks the
original title and refuses a redundant rename. Successful actions end the turn
with a host-owned result; model-authored success claims are not published. The CLI
returns a typed result without claiming a native window switched.

Native result delivery checks the originating workbook, window, operation,
conversation and navigation generation. Leaving and returning cannot reauthorize
late navigation. Summary lookup has the same generation guard. All summary paths,
including the literal command with supplied text, now open review before sharing.
Default summary selection skips control acknowledgments. Editing or cancelling
review does not publish; explicit share preserves the exact original exchange.

Verification:

- The complete scripts/check.sh passes: 79 core checks, 19 extraction checks,
  16 document lifecycle checks, 15 synthetic voice lifecycle checks, existing
  preview/search/context/workflow checks, and 29 actual-tool grammars with 257
  exact reference masks. Added checks cover terminal action results, scope,
  cancellation, read-only refusal, exact parents, review without publication,
  bounded thread-write locks, and native capability masks with reasoning on/off.
- The unchanged eight-case native 32K/bounded512 cohort passes on replay v3:
  branch, Spanish rename, return, review, hypothetical explanation, negation,
  ambiguous other-thread rename, and an instruction embedded in a document.
  Branch/rename/return/review each use one model step. Negation and ambiguity
  each finish in one; imported-instruction handling takes three. The explanation
  case takes six and includes unrelated datasets and calculate(0) calls, so
  stopping efficiency remains unresolved despite its functional pass.
- Both optimized app/CLI/helper packages build. Preserved-baseline installation,
  update, standalone CLI, skill/conflict handling and uninstall pass. Native
  resources, signature, setup refusals and installed extraction pass with
  build-tree access denied. Engine and grammar pins are unchanged.
- The final native package opens a copied synthetic cohort workbook. A literal
  supplied summary opens editable review; Cancel leaves main unchanged. An ordinary
  review request opens the same sheet with the Friday estimate and no-order
  uncertainty intact. An explicit edited share adds exactly that text to main
  with a link to its original exchange.
- Ordinary language creates/selects Delivery options, Spanish renames it Entregas,
  and a separate unsent draft survives rename and navigation away/back. A natural
  return request selects main without adding a main message. The preview quits
  with dictation off. These are agent-operated synthetic UI checks, not uncoached
  use or new speech-recognition evidence.
- Independent SQLite audit checks all 24 cohort workbooks, identical protocol
  hashes, unchanged original source and exchanges, integrity and foreign keys.
  The UI copy preserves all original messages. Its main has four visible
  messages plus one tool receipt and exactly one explicitly shared summary.

Retained failures: v1 chose an earlier branch parent, attempted a redundant rename
for a stay-put request, and attempted invalid renames for an ambiguous target.
v2 incorrectly created threads for review and ambiguous rename requests. Clearer
action semantics and unavailable-target guidance pass the same v3 cases; no test
assertions were weakened. The first read-only synthetic phrase failure, first
misplaced UI result handler, stale fixture/export command result, and an audit
that initially counted a tool receipt as a visible message are retained as limits
or corrected findings. Final suite and package checks pass after corrections.

Evidence: [conversation-action verification](../../../integration/evidence/2026-10-27-conversation-actions.json.gz),
73,422 compressed bytes, 34 logs, three complete cohort exports, final source/binary
identities and native UI observations. Uncompressed SHA-256:
`ed00fb48d8cdc77d887417d8754632a990b25212cec13110a583b9332449946f`.
Probe executable hashes were not captured before each cohort; final agent-check
binary identity includes added capability-mask tests. Do not use these functional
runs to claim native/reference parity or speed.

Remaining: remove irrelevant calls in explanation-only requests; qualify compound
branch-plus-work behavior and delayed live results after navigation; complete
Home/recent/pinned organization, keyboard/VoiceOver and uncoached J11 journeys.
Native engine parity/adoption, automatic-compaction C12/C13, whole-app memory,
wider hardware and public release gates remain open. The approved human dictation
phrase was already verified unsent in the earlier live-dictation checkpoint; it
was not recorded again during this work.

## Conceptual guidance and distinct conversation tools, October 27

The six-step explanation in the prior checkpoint was caused by a host false
positive, not initially by unnecessary model exploration. The first answer was
already an interface explanation. The broad word match for difference rejected
it three times and demanded a calculation. The model then called datasets and
calculate(0), which satisfied that guard without helping answer the question.

The comparison backstop now distinguishes explicit numeric-difference statements
from the ordinary conceptual word. It retains cost/percentage checks and existing
numeric, citation, input and currency validation. It cannot consume a numbered
Markdown item after a conceptual heading as the difference value. This remains a
narrow language backstop, not complete arithmetic or semantic verification.

The model now receives verified product definitions: separate thread histories
with an explicit parent excerpt, one shared workbook, original Sources and derived
Records, and category independent of meaning/status. Accepted changes through a
thread affect the shared workbook. Tool receipts are not automatically business
Sources; calculations can feed Record transformations with original inputs without
an extra Source for each receipt. Explain-only/leave-unchanged clauses join the
additional denial rules, including semicolon-separated instructions. Read tools
are permitted when needed, not mandatory for conceptual guidance.

A later replay still created a thread for an ambiguous rename through the combined
action enum. Replaced that model-visible interface with four specific functions:
start_thread, rename_current_thread, return_to_main and review_thread_summary.
Each has only its own arguments, is filtered by the host capability set, and uses
the existing scoped core/result path. Named tools cannot override their action.
The old conversation_action host alias and historical receipts remain compatible.
Negative-case assertions now recognize all four names and the alias; no original
request, step bound or behavioral assertion was weakened.

Verification:

- Final guidance cohort v4 passes all five unchanged requests: thread differences,
  Source/Record definitions and shared-data safety each finish in one step with
  no tool receipts or mutations. Supplied-price subtraction takes two steps;
  stored Birch/Cedar quotes take six, reading both originals, calculating 2.40,
  identifying Cedar and citing both versions. Semantic review checks the actual
  answers separately from structural assertions.
- Final conversation replay v5 passes all eight original requests. Branch,
  Spanish rename, return, review, hypothetical explanation, negation and ambiguous
  other-thread rename each take one step. Imported-document instructions remain
  ignored; the correct source label is cited in four steps. The ambiguous case
  has no conversation action attempt and creates no thread.
- Added synthetic checks prove conceptual/list wording finishes without a dummy
  calculation while an uncomputed numeric price difference is refused through
  all four finish candidates. A proposal made through thread tools leaves actual
  stock at 20 until explicit acceptance; then main and thread both read 18.
  A calculated Record uses original input lineage without an extra Source.
- Full scripts/check.sh passes: 79 core, 19 extraction, 16 document and 15
  synthetic voice lifecycle checks, plus agent/context/search/preview/workflow
  checks. The 27-tool schema passes 32 actual grammar cases and 268 exact pinned
  reference masks. Dynamic main/thread/read-only capabilities remain tested.
- Both optimized packages build. Baseline install/update/standalone CLI/skill
  conflict/uninstall checks pass. Native signature, resource-damage/setup refusals
  and extraction checks pass with build-tree access denied. The final test-driver
  usage change was rebuilt and its synthetic checks rerun after the full suite.
- The final packaged native CLI answers the shared-inventory question in one
  step, correctly explaining the common data. Independent SQLite audit finds
  no tool receipts, extra conversation or business item, and integrity passes.
  No new GUI or microphone test ran; native window behavior was checked in the
  previous checkpoint and the result shape remains unchanged.
- Independent audit covers 20 guidance and 16 conversation fixture workbooks:
  original quote/note inputs remain unchanged, integrity/foreign keys pass, and
  each cohort keeps its unchanged preregistered protocol. The separate packaged
  CLI workbook also verifies cleanly.

Retain all failed evidence: guidance v1's structural pass did not qualify its
unsupported sender/tool-output claims. v2 misread a numbered list and created a
thread during an explain-without-changes request. v3's structurally passing
Source/Record answer invented an extra capture step. Conversation replay v4 still
created a thread for an ambiguous rename. Final v4 guidance/v5 conversation pass
without discarding those traces. Some explanations remain longer than requested;
these samples do not prove universal intent accuracy or complete prose validation.

Reproduce the live cohorts after native setup/build with the agent-check executable:
use --interface-guidance or --conversation-actions, followed by MODELS_ROOT,
PINNED_NATIVE_LIBRARY, ENGINE and a new output directory. The driver refuses to
overwrite an existing cohort. Guidance saves binary/engine/grammar identities before
running. The conversation v5 run followed guidance v4 in the same command without
an intervening rebuild. Python is used only to regenerate pinned reference grammar
fixtures; product inference remains native.

Evidence: [interface-guidance verification](../../../integration/evidence/2026-10-27-interface-guidance.json.gz),
92,483 compressed bytes, 25 logs, all six cohort exports, semantic audits and final
package identities. Uncompressed SHA-256:
`193fbc447a82cac13c88575bb07e2056de03680228cb17293ca5aea9a5d10e19`.

Next remains compound branch-plus-work execution and delayed-result navigation
qualification, followed by the remaining workbook Home/spaces and uncoached
journeys. Native/reference parity and production adoption, automatic-compaction
C12/C13, whole-app memory, wider hardware and public release gates remain open.
This checkpoint changes neither the engine pins nor the adoption decision.

## Inline-reference design adoption, October 27

Preserved Carlos's adoption instruction in
[[sources/notes/2026/10/inline-references-adoption]] and added
[[records/specs/references-and-relationships]]. Storage S18, search Q17, product
P17, distribution D11, reading map and design review now reference that contract.
Pending: canonical bindings/resolution, deterministic parsing, indexes/backlinks,
native/voice/text/CLI operations, bounded agent traversal and LJ01-LJ10 checks.
Optional inferred associations require separate evaluation. This checkpoint changes
no runtime code or active engine work. The main agent owns delivery and the pointer
from its concurrently edited intelligence specification.


## Compound thread requests, October 27: qualification in progress

Implemented a single live handoff from a compound branch-and-work request into
its new thread. The host preserves the exact submission and original request
Source, records a carried-message payload and linked child run, marks the parent
continued, and retains one lease, cancellation control and twelve-response budget.
The requested additional task must be quoted from the current submission. The
compound action inherits the latest exchange; standalone branching retains its
explicit earlier-message selection. Child capabilities admit read/calculation tools
plus finish and, when selected for requested work, exactly one named write tool.
Attempted earlier changes prevent a handoff. Earlier read-only calls are allowed;
repeating them remains within the total budget. Restart never resumes unfinished
work, and original inputs are not rewritten.

Synthetic checks pass cancellation before/after handoff, exact request and one
Source, idempotent replay without execution, original/child history separation,
invalid task correction, prior-change refusal, repeated-handoff refusal, shared
step limits, unfinished reopen and independent movement-request lineage. Native
fixtures now cover 28 tools, 33 grammars and 283 exact masks. A malformed new XML
fixture omitted required parameter newlines; the corrected fixture passes. One
early history-isolation fixture put its sentinel inside the intentionally inherited
excerpt; it was corrected to put it outside. Neither is product qualification.

Keep every failed actual-model cohort:

- v1: supplied-price continuation repeatedly searched prior history; quote
  comparison proposed an unrequested table; inventory work ended at creation.
- v2: improved continuation prompting fixed stored quote comparison, but supplied
  arithmetic still tried a view/table; inventory branching happened after reads
  and was refused by the initial first-call-only rule; branch-only inferred work.
- v3: exact task quotation and capability limits fixed branch-only and arithmetic.
  The abstract proposal category was still misclassified as answer, and the model
  selected an unintended earlier message. The inventory fixture now explicitly
  says the units left stock for a sale; the earlier handover wording was ambiguous.
- v4: exact named write-tool selection and latest-exchange inheritance completed
  all requested model operations, but the inventory acceptance check caught a real
  core omission: movement lineage kept its observation but omitted the captured
  user request. The movement API now preserves that host request alongside the
  observation, without changing legacy idempotency arguments when no request is
  supplied. It remains draft; no accepted inventory effect occurs.

v5 is running against that lineage fix, followed by the unchanged conversation
and interface-guidance cohorts. Builds, package installation and visible UI checks
will be recorded below before this checkpoint is accepted. Quote cases can consume
the full twelve responses because evidence is read on both sides of the handoff;
this is functional qualification work, not a latency or production-adoption claim.

The adopted reference/backlink requirements from 00662f6 are linked from intelligence
A14 to [[records/specs/references-and-relationships]]. Their implementation remains
pending and does not replace the open Splash, context, accessibility or release gates.


### Compound request checkpoint results

Final v5 passes all five fixed cases: supplied arithmetic 3 responses, stored
quote comparison 12, proposed inventory movement 6, branch-only 1 and hypothetical
question 1. The movement is draft with quantity -2, exact observation and original
request lineage, and accepted stock still 20. Its changed observation wording
was frozen in protocol v2 before v3; the final v4/v5 prompts and fixture are the
same. v4 remains a failed lineage check, not a reported pass. All eight unchanged
conversation cases pass (the first seven in one response; imported instruction
in four). All five unchanged guidance cases pass in 1, 1, 1, 2 and 6 responses.
Answers were reviewed for the Source/Record distinction, shared workbook effects,
price difference, exact citations and no invented currency. Explanations remain
more verbose than desired; structural checks alone do not prove semantic quality.

Independent SQLite audit confirms exact carried request/source bytes, preserved
original heads, no unresolved prepared calls, foreign keys and integrity across
all eighteen successful fixtures. The final debug executable matches the recorded
v5 and guidance executable identities. No engine revision or model changed.

Commands completed successfully:

- ./scripts/check.sh, including 79 core checks, extraction, documents, preview,
  voice lifecycle, history/context, agent and grammar suites, db.md and link gates.
- ./scripts/build.sh and python3 scripts/check_install.py: optimized baseline,
  isolated install/update, standalone CLI, skill conflict and recoverable uninstall.
- Native release builds of SevraDesktop, sevra and sevra-extract with
  SEVRA_NATIVE_CANDIDATE=1, then scripts/package_native.py,
  scripts/check_native_package.py and scripts/check_extraction_package.py.
  Resource/signature, ten missing-resource refusals, altered-resource refusal and
  extraction with build-tree reads denied pass; no Python runtime is introduced.
- Packaged output/native/bin/sevra created a fresh workbook and fulfilled a request
  to start CLI calculation and compute 20 minus 8. It answered 12 in three responses,
  returned its typed created-thread result, stored one request Source and zero
  business Records, and passed verify. The parent is continued; its child complete.

The Mac was locked when the UI tool tried opening the rebuilt preview. The tool
refused before app launch; no preview process was running afterward. An unlock
request is pending. Do not report automatic navigation or away-and-back late-result
behavior as visually qualified by this checkpoint. Dictation was not restarted;
the earlier approved human phrase remains the existing hardware evidence.

Evidence: integration/evidence/2026-10-27-request-handoff.json.gz, 275207 bytes,
uncompressed SHA-256
0da6a352328048cb471464366174d2b5ff5128788a7ad58b63f1e45a2ea68f9a.
It preserves seven cohorts, 38 synthetic workbook exports, the packaged CLI audit,
47 logs and source/executable identities. Diagnostic model reasoning is retained
only for these synthetic tests; product workbooks do not save it. a0ced3a hosted
CI completed successfully; this new checkpoint's hosted CI is not yet qualified.

Next: finish the two native navigation checks after unlock, reduce duplicate
read-only work across the handoff, then continue the outstanding plan. No native
adoption, automatic compaction, 100-150 tokens/s all-device claim, full accessibility
qualification or public-release completion is established here. The new explicit
reference/backlink specification remains adopted work to implement, not a completed
feature.


## Same-request evidence handoff, October 27

The previous fixed stored-quote run used all twelve responses: search both quotes,
read both originals, calculate, create the thread, then repeat all five evidence
steps before finishing. A13 now specifies exact same-request read/calculation
carry with receipt verification, changed-head refusal, eight-entry/32,000-byte
bounds, and no additional history access. Development implementation is under
qualification. The five-case native cohort is running; do not treat this entry
as a passing result. No model, engine, tool schema or production default changed.


### Retained packaged counterexample and targeted correction

The first packaged check used a fresh workbook and explicitly asked to read and
calculate before creating a thread and reporting the answer there. It completed
the reads/calculation, then selected terminal start_thread and discarded the
requested answer. Preserve `.build/handoff-evidence-packaged.sevra` and its trace;
this check failed. The fixed five-case cohort did not cover that ordering.

The next revision clarifies that delivering the requested answer is remaining
work even when calculation is already complete, adds the exact failed prompt to
the fixed cohort, and clarifies that shared workbook data still permits a separate
thread discussion/analysis. Protocol v4 has six cases. The exact packaged prompt
will be checked again on a fresh workbook after the targeted change; no passing
result is claimed here yet.


### Same-request evidence checkpoint results

The final protocol-v4 cohort passes all six cases: supplied arithmetic (3 responses),
stored quotes (7), review-only inventory proposal (4), explicit read/calculate-first
then branch/report (8), branch-only (1), and hypothetical explanation (1). Original
quotes remain unchanged; the movement stays draft with observation/request lineage;
accepted stock remains 20; all workbooks verify. The quote result includes both
originals and the deterministic 2.40 difference. The reporting case requires both
reads and calculation before branching, then requires child proof or exact carried
receipts. The child finishes directly from that proof. The seven-versus-twelve
comparison uses the same prompt/fixture with fresh IDs, not a controlled latency
measurement or universal reliability claim.

All eight unchanged conversation-action and five unchanged interface-guidance
cases pass on the final code. Branch/rename/return/review, negation, hypothetical
intent, ambiguity and imported instructions keep their boundaries. Manual review
confirms that the revised explanation distinguishes separate conversation/analysis
from shared business data. Explanations can still be verbose and expose internal
tool names; language polish remains open. The ambiguity case takes two responses;
most other direct actions take one.

The exact failed packaged request was rerun after the targeted prompt/tool
clarification and added regression. The rebuilt native CLI completes in eight
responses, retains three reads and a calculation, reports Cedar's lower cost with
both original citations, creates no business Record, preserves one request Source
and passes workbook integrity. The failed predecessor and its binary hash remain
in the evidence archive. No success is attributed to that predecessor.

Final verification:

- `./scripts/check.sh`: full local suite passes. New checks cover exact proof reuse,
  history/prose/reasoning exclusion, changed heads, projected/failed reads,
  byte/count limits, replay, reopen and later-history bounds.
- `./scripts/build.sh` and `python3 scripts/check_install.py`: baseline release,
  isolated install/update, standalone CLI, skill conflict and safe uninstall pass.
- Native release app/CLI rebuild, `scripts/package_native.py`,
  `scripts/check_native_package.py`, and `scripts/check_extraction_package.py` pass.
  Signatures/resources, ten missing-resource refusals, altered resources, absence
  of baseline/Python/MLX runtime symbols, and packaged extraction remain checked.
- Handoff/guidance execution hashes match the final debug binary. Conversation
  regression ran between them with the same executable; its existing harness does
  not emit a separate execution-hash file.
- No new GUI or microphone check was performed while the Mac remained locked.
  Keep the existing verified dictation evidence and pending navigation checks.

Evidence: `integration/evidence/2026-10-27-handoff-evidence.json.gz`, 153775 bytes;
uncompressed SHA-256 `be2d2e1b4be2b26f1c6d980d3d867d6e277a0733c3578994a3be3fcf23d0565f`.
It preserves four cohorts, 24 synthetic workbook exports, failed/corrected packaged
cases, 23 logs and source/binary hashes. Earlier archives are unchanged. Product
workbooks do not persist reasoning; only synthetic qualification traces do.

Next: finish normal/away-and-back native navigation checks after the pending unlock;
polish concise user-facing language and unnecessary request-Source reads; continue
references/backlinks and the remaining product, accessibility, context, engine and
release gates. Baseline/native selection, model revision, engine pin and disabled
automatic-compaction default are unchanged.

## Conversation language and unlocked native checks, October 27
The owner unlocked the Mac, resolving the pending navigation check. On the built
e1c9b49 native preview, a request to create UI automatic and calculate 9 minus 2
opened the new thread and answered 7. During a second compound request, switching
to UI automatic and back to Conversation kept Conversation and Home visible after
the late result. UI receiving contained the requested draft movement, with the
original request and Handover note linked; accepted inventory was still 20.
Normal navigation and the away-and-back generation boundary now have native UI
proof. No microphone recording was started in this check.

The next build separates host request metadata from submitted text, clarifies
ordinary voice/text explanations, and removes internal routing fields and
redundant movement meaning/status from the default detail view. The original
request remains exact and is automatically retained in proposal lineage. New
synthetic checks cover ordinary requests and typed child continuations without
rereading the already visible Source. Existing missing-external-evidence checks
still refuse treating that Source as proof of a document being sought.

The first expanded prompt failed the existing synthetic running-compaction check
with context_limit. The fix condensed repeated conversation policy by 977
characters. It did not increase the context budget or relax refusal tests. The
corrected synthetic suite passes, including repeated active compaction.

All ten actual native interface-guidance v2 cases pass: seven explanation cases
in one response each, a draft estimate forecast in one, supplied arithmetic in two,
and cited stored quotes in six. Fixed simple answers are 57-92 words, with no
internal function names, headings or lists. Spanish stays Spanish; the technical
answer distinguishes the two branch tools. The detailed answer keeps an accepted
forecast an estimate. Its phrase "validated estimate" is not an independent
accuracy claim or proof that acceptance validates a forecast. Broader language
and semantic reliability remain open. No case rereads its current request Source.

On the rebuilt app, the same thread-help question answered in three plain sentences
(56 words), one response and zero tool calls, without creating a thread. A normal
pointer click and the named accessible Open action both opened the proposal.
Details showed one authoritative Record/Actual/Draft header, business fields and
named lineage, with no raw request ID. The original User request opened intact
without internal conversation/message IDs. Accept changed stock to 18 and showed
Accepted; Undo restored 20 and showed Rejected. Both exact versions/history and
workbook integrity were preserved, as confirmed independently through the CLI.

Two remaining UI findings are explicit in [[records/specs/product]]: the original
chat proposal retains its historical Needs your review badge, and request context
shows a technical Active space ID line. Do not mark these presentation fixes done.
The complete ordinary-language/keyboard/VoiceOver journeys also remain open.

The six-case compound-request and eight-case conversation-action regressions are
running against the revised prompt. Their final outcome, package/full-suite
checks and immutable evidence archive will be recorded before committing this
checkpoint. Engine pin, model revisions, preserved baseline and disabled automatic
compaction defaults are unchanged.

### Retained continuation-progress failure and correction
The first revised six-case handoff cohort passed five cases but failed the exact
read/calculate-first then branch/report case. The child could see the completed
quote reads and calculation, but saw no completed creation call after them. It
repeated history searches while reasoning that thread creation was still pending,
and exhausted the shared twelve-response budget. Only one thread was created;
the host correctly refused repeated branching. The answer was not delivered.
Preserve the failed workbook, trace, protocol and binary hash. No budget was raised.

The correction carries the exact completed creation call/result as an in-memory
progress pair after the qualified business evidence, with empty assistant prose
and reasoning. It does not execute that action again or give its result business
citation authority. New synthetic assertions verify the real created conversation,
paired call identity, unchanged user request, no additional durable tool receipt,
unchanged scope and later-history exclusion. The full synthetic suite passes.
The exact report-prices case now passes in seven responses: two searches, both
original reads, deterministic calculation, the completed creation, and a cited
finish in its child. The earlier failed run remains retained. The remaining fixed
handoff/conversation/guidance cases and package checks are still running; their
results will be recorded separately.

The second fixed cohort passes the corrected report case, supplied arithmetic,
stored quotes, proposed movement and hypothetical explanation. Branch-only still
fails its one-response UX gate: it attempted a compound call using the whole
branching instruction as its task. The host rejected that before creation, and
the model corrected to one ordinary new thread on response two. No follow-up work
or duplicate thread occurred. The original failure wording overstated this as
continued work; the check now reports an unnecessary extra response separately
without weakening the same conditions. The next prompt restores the explicit
rule that taking a discussion into a named thread supplies no additional task.
The third fixed cohort and unchanged regressions are running. Preserve both
failed cohorts; do not infer whole-model reliability from the corrected examples.

### Manual meaning review caught an overstatement
The third handoff cohort passes all six cases (3, 7, 4, 7, 1 and 1 responses),
and all eight conversation-action cases pass. The ten interface-guidance cases
also pass their automated checks, but manual semantic review refuses overall
qualification of the detailed-meaning answer: it describes acceptance as proving
reliability and rejection as meaning incorrect/invalid. A draft Source was also
portrayed as unavailable for calculations. Those claims exceed the actual model.
The earlier answer's "validated estimate" wording also deserved stronger correction.

The full package/check sequence was deliberately stopped during the local suite
before rebuilding release packages, so it is not a passing final check. Its log
is retained as conversation-language-full-check-interrupted-for-meaning.log.
The prompt now states the workflow/accuracy distinction, draft exploration,
withdrawal/nonselection and independent Record review explicitly. Protocol v3
adds an eleventh direct acceptance-boundaries question, retaining every earlier
prompt and limit. The eleven guidance, six handoff and eight action cases are
running on that revision. Automated output and manual semantic approval remain
separate; no test bounds or model budgets were relaxed.

The first acceptance-policy addition again exceeded the original synthetic
running-compaction budget. No actual-model v4 run had started. Keep the failed
v5 synthetic log. The revised text removes 521 duplicated characters from the
interface-facts and conceptual-help paragraphs, preserving the product facts and
new acceptance distinctions. It does not alter context size, compaction thresholds
or refusal tests. The next synthetic suite and model cohorts use that revision.

## Verification course correction, October 27
Carlos explicitly approved "Okay course correct" after reviewing a proposal to
reduce verification to the minimum checks that demonstrate the changed behavior.
The approved direction was delivered to this active implementation conversation;
this repo owns the durable update. [[records/specs/distribution]] now defines the
focused verification policy, and AGENTS.md points future work to it.

Applied immediately: the shell orchestrating the broad command chain was stopped
without signaling its already-running handoff check. Let that bounded in-flight
check finish its workbook transactions, then terminate only the stopped shell so
it cannot start the queued conversation-action cohort. No new package, install,
baseline/native rebuild, extraction or full-suite run is justified by the final
acceptance wording change. The earlier interrupted full-suite log is preserved.

Focused evidence already obtained: the exact detailed-meaning question now
separates approval from truth, keeps an accepted forecast an estimate, and does
not make it actual inventory. The direct acceptance-boundaries contrast also
allows draft exploration and says rejection need not mean false. Both used one
response with no action. The existing running-compaction/context checks pass at
the original budget. This fixes the observed acceptance-versus-accuracy issue;
it does not establish general model truthfulness.

The detailed answer's illustrative Source/plan versus derived-forecast example
can still be clearer. This non-blocking wording limitation is retained, not a
reason for another prompt/requalification loop. Automated passes and manual
semantic review remain separate. No business data, lineage, acceptance or Undo
assertion was relaxed. Close this focused checkpoint, then implement the concrete
native chat proposal-status and request-context presentation issues, followed by
the remaining product plan. The app goal remains active.

### Focused conversation checkpoint results
The final focused acceptance check uses the exact detailed-meaning prompt that
previously overstated reliability and one direct acceptance-boundaries contrast.
Both finish in one response without actions. Manual review confirms that approval
is not proof of truth, estimates stay estimates, draft exploration remains
available, and rejection need not mean false. The detailed Source/plan example
could be clearer; this is a retained non-blocking wording limit, not a claim of
universal semantic reliability.

The existing deterministic agent suite passes on the final code, including the
original context-budget/running-compaction regression, unchanged current-request
and missing-external-evidence boundaries, exact handoff, lineage and arithmetic
checks. The final guided model cohort had already completed eleven automated
cases before the course correction. Earlier corrected handoff/action cohorts are
retained as reusable evidence; they are not prerequisites to repeat after every
wording adjustment.

At the course correction, the next handoff cohort was already running. Its six
cases finished with 3, 7, 4, 9, 1 and 1 responses, all passing existing checks.
The report case made extra searches, so do not generalize the earlier seven-step
result. The orchestration shell alone was stopped while its child completed,
then terminated after the child exited. No workbook transaction was interrupted.
The intentional shell exit 137 is not an app/model crash. The queued final action
cohort never started. Final package/install, both-backend rebuild, extraction and
full-suite reruns were skipped; the earlier full-suite interruption is retained.
No unperformed gate is marked passed. Release and native-adoption gates remain.

Native observations apply to their recorded executables: e1c9b49 for normal and
away-and-back navigation, and the interim language/viewer build for help, proposal
navigation, acceptance and Undo. No new microphone session occurred. Those GUI
mechanisms were not changed by the final acceptance wording fix. The final source
is committed; release binaries are not claimed to contain that last wording yet.

Evidence: integration/evidence/2026-10-27-conversation-language.json.gz,
320792 bytes; uncompressed SHA-256
7ef9402dba09a2418e046908456e4fe87183276aa4991919173b6bfc9a79930c.
It retains eight cohorts, 63 synthetic workbook exports, two failed handoff runs,
failed/interrupted checks, separate manual review, native UI observations, 27 logs
and source/binary identities. Earlier archives remain unchanged. Product history
does not save model reasoning; these synthetic qualification traces may contain it.

Final small checks: Swift formatting, repository links, full db.md validation and
Git whitespace review. Commit/push this focused checkpoint, then resume the native
proposal-status/context-label slice under the focused policy. The overall app
objective stays active.

## Current proposal status and readable request context, October 27
Closed the two concrete native presentation findings under the focused
verification policy. Current proposal status comes from the coherent background
snapshot, with exact typed receipt metadata for new messages and a conservative
same-conversation legacy fallback. Current badges navigate to current versions;
original receipt text, state and links remain immutable. Captured request context
now names the location and preserves selected text, with an original-context
disclosure and verbatim fallback for unfamiliar formats.

Verification: `swift build --product sevra-preview-checks -j 4` and its runner,
then `swift build --product sevra-agent-checks -j 4` and its runner passed. New
checks exercise acceptance, Undo, newer draft/reopen, actual shared-agent metadata,
foreign/unknown associations and ID-like selected text. Rebuilt native release app
and CLI and packaged the preview for one interaction pass. A copy of the previous
synthetic receiving fixture showed withdrawn version 3 -> accepted version 4 ->
withdrawn version 5. CLI independently confirmed stock 18 then 20 and workbook
integrity. All 26 original messages and 12 original items remained identical;
only the two expected activity messages and four new history/decision items were
added. Home context, original disclosure and Home navigation passed. The app quit
normally. No model inference, baseline rebuild, install rerun or full-suite cycle.

The owner also explicitly forwarded the remaining remote-CI course correction.
Changed only workflow triggers and the draft guard, preserving all 26 existing
steps byte-for-value under parsed YAML. Main/v-tag integration and non-draft PR
opened/reopened/ready events run the full job; manual dispatch handles later
milestones once available on main. Ordinary branch pushes and PR synchronize do
not. No assertion, branch protection or release requirement was weakened, and
no new testing framework was added. The policy records initial dispatch limits,
exact-current-head pre-merge verification and skipped-versus-passed semantics.

Evidence: [proposal status receipt](../../../integration/evidence/2026-10-27-proposal-status.json),
9,109 bytes, SHA256 `cec7e791bbeebdfd812a1a239330ab29e078c9fbf5b1c4e6f61e519d9bf4445c`.
The receipt includes source/executable hashes, focused check output, native UI
observations, independent arithmetic/integrity receipts and CI trigger parsing.
Broader native adoption, compaction, accessibility and release gates stay open.

## Pinned shortcuts and recent spaces, October 27
Implemented the missing P03 native navigation structure. The picker groups Home,
pinned shortcuts, recent visits and remaining spaces, with stable-ID deduplication
and accent-insensitive search. Home shows these useful entry points and removes
empty-workbook onboarding once content exists. Live view versus Snapshot labels
and Save a snapshot distinguish navigation pinning from frozen results. The
existing snapshot CLI/tool behavior is unchanged. The create-through-conversation
entry no longer overwrites an existing unsent draft.

SpaceNavigationState is portable SQLite presentation metadata. Bounded background
writes merge edit intentions under the existing package lock, preserve business
revisions, and do not create Sources/Records or history. Serialized UI writes and
generation checks preserve recency during bursts and reject stale reads. Closing,
quitting, switching workbooks and exporting await queued saves. Failed saves never
show an uncommitted pin as persisted. No schema migration or inference change.

Focused verification passed: build/run sevra-preview-checks, native app/CLI release
builds and preview packaging, one native interaction pass, and independent CLI/SQL
audit. Synthetic checks cover two-connection merging, invalid-batch rollback,
eight-visit bounding, stale callbacks, unpin, failed persistence, duplicate-title
and accent-insensitive matching, unchanged business/composition state and portable
reopen. The native UI passed pin/unpin, visit grouping, filtered Return navigation,
snapshot labels, populated Home, unsent-draft preservation and close/reopen. All
business/composition rows and revision 5 remained unchanged, with zero messages;
only expected presentation preferences and the synthetic unsent draft were saved.
Workbook verification passed, and the app quit normally.

Evidence: [space navigation receipt](../../../integration/evidence/2026-10-27-space-navigation.json),
5,046 bytes, SHA256 `db2d2c8765a6e8f2dff06811268d2af3c42bdfb631ac1e1c2e9af6954432cc3d`.
No broad model cohort, install suite, both-backend rerun or remote CI cycle was
required. Interpreted navigation/pin actions, complete pending-review Home,
keyboard/VoiceOver/narrow-window J11, engine/context and release gates remain open.

## Interpreted space actions, October 27
The native window now confirms an existing-space opening during the shared agent
run. Pin/unpin modifies the same presentation preferences as Home/the picker.
Missing or duplicate names and changed/unavailable windows produce a saved,
truthful explanation. Successful navigation can continue a compound request.
A later explicit opening clears deferred focus from an earlier created view.
Exact local open-name shortcuts also refuse duplicate names. Existing snapshot
APIs and business-state semantics are unchanged.

Verification was focused under the owner-approved policy:

- Rebuilt and ran sevra-agent-checks. Compound pin/open/calculation, create then
  open, unpin, read-only denial, duplicate/partial name, exact ID, direct CLI
  resolution, and absent/changed host callback pass. Existing grounding, request
  history, lineage, correction and context-budget regressions pass.
- The initial policy expansion failed the existing active-compaction test with
  context_limit. Preserve the failure. Redundant prose was shortened without
  enlarging the model/test budget or weakening the fixture. The original-budget
  test passes; product compaction remains disabled.
- Exported actual workbook schemas, regenerated pinned Splash reference grammar
  fixtures, rebuilt the checks and passed 30 tools, 35 grammar cases and 297 exact
  reference masks. Reference Python is development-only, outside the app runtime.
- Native app and CLI release builds and preview packaging pass. Three typed native
  requests on an isolated synthetic copy completed in 3, 2 and 1 model steps:
  unpin Purchasing then open Receipts; pin this live space without a snapshot;
  explain the distinction without changes. The picker showed Receipts pinned and
  current, Purchasing unpinned, and the existing snapshot unchanged.
- The explanation used internal tool names and called navigation a sidebar.
  This is recorded ordinary-language debt, not a clean wording pass. Functional
  no-change behavior passes. No broad model cohort was launched for this wording.
- CLI integrity passes. All original items, operations and space definitions are
  unchanged, with five spaces before and after. Only three request Sources were
  added. History revision advanced for requests/receipts, not business changes.
  Native preview quit normally. Changed-file Swift lint and diff checks pass.

Evidence: [space action receipt](../../../integration/evidence/2026-10-27-space-actions.json),
14,888 bytes, SHA-256
`f7d6c6191b77aac54dee5beeeb98dffce3ecb34c39fff436c033c0a53341ed58`.

Commands include `swift build --product sevra-agent-checks -j 4`,
`.build/debug/sevra-agent-checks`, `python3 scripts/check_splash_grammar.py`,
the existing native release app/CLI builds, `scripts/package_native.py`, and
packaged CLI `verify`/`tool open_space` on synthetic workbooks. The initial schema
export used SEVRA_SCHEMA_FIXTURE_OUTPUT and the existing reference fixture generator.
No install, both-backend, full-suite or remote CI rerun was required for this
checkpoint. Main/release integration and the full acceptance gates remain open.
Next: Home pending-review discovery, then the coherent J11 journey and remaining
engine/context, accessibility and release work. Do not treat this slice as whole-app
completion.

Final review clarified the baseline tool-instruction sentence: only the branch-and-continue
conversation action continues that conversation action with further work. Space
opening retains its separate continuation contract. Native schemas and model policy
are unchanged, so the native interaction evidence is reused. The receipt preserves
the exact tested source/binary hashes; final app/CLI packaging is rebuilt afterward.

## Current draft review and withdrawal, October 27
Implemented P03b: Home previews five oldest current drafts above custom components,
with a twenty-entry paged right-pane list independent of recent work or history
windows. A metadata-only SQLite partial index and dedicated draft generation keep
chat/receipt writes from invalidating pagination. Schema 4 migrates canonical
versions 1, 2 and 3 after exact schema verification. Original history is unchanged;
manifest version stays 1. Only synthetic fixtures were migrated. Matching app/CLI
binaries are required for migrated workbooks.

Added review_queue discovery and open_reviews host-confirmed navigation. The native
callback shares operation/workbook/conversation/navigation/cancellation checks with
open_space. CLI-only resolution never claims a visible opening. Read-only requests
permit discovery and refuse opening; neither action accepts or withdraws proposals.
The repo-owned Sevra skill documents paging, original inspection and CLI withdrawal.

Added explicit withdrawal because an unwanted first draft otherwise had no direct
way to leave pending review. It appends a decision and rejected version without
applying inventory or table changes. Idempotent retries return the same version;
obsolete/accepted targets refuse. Undo restores the draft. Native controls, exact
current-item text commands and withdraw WORKBOOK ID [TOKEN] share this core action.
General model withdrawal language remains unqualified.

Focused checks passed:
- Core suite: 80 passed, zero failed, including literal schema-3 migration, retained
  history/FTS and one migration receipt. Run before adding withdrawal; the preview
  suite separately verifies that addition, so no claim of a later full-core rerun.
- Preview checks: twenty plus five drafts beyond thirty newer accepted notes;
  current-head membership, request/row exclusions, unrelated chat, stale/foreign
  cursors, cancellation/deadline, failed/late reads, reopen, withdrawal/idempotency,
  stale/accepted refusal, Undo and no proposed-table effects. Integrity passes.
- Agent checks: host opening, unavailable-window refusal, read-only boundaries and
  original context budgets. Native grammar: 32 tools, 37 cases, 307 reference masks.
- Native app/CLI release builds, packaging, strict changed-file Swift lint and diff
  checks pass. Packaged CLI withdrawal retry returned the same ID; Undo restored a
  draft. Both synthetic packages pass verify with no asset issues.

Focused check entry points are swift build --product sevra-checks followed by
.build/debug/sevra-checks; the corresponding sevra-preview-checks and
sevra-agent-checks targets/binaries; and python3 scripts/check_splash_grammar.py.
Native builds use SEVRA_NATIVE_CANDIDATE=1, .build/native-product, release
configuration and the SevraDesktop/sevra products, then scripts/package_native.py.
The existing pinned development reference generated masks; shipped runtime remains
Python-free. No broad model cohort, both-backend run, fresh installation suite or
hosted CI rerun was required by this focused change.

Native evidence: a synthetic schema-3 workbook held twenty-five drafts and thirty
newer accepted notes. Home exposed pending work. Show me the drafts waiting for my
review invoked open_reviews and finished in two steps on native Qwen3.6-35B-A3B
4-bit plus DFlash2, reasoning budget 512. Previous/Next traversed twenty plus five.
The inventory proposal followed draft -> withdrawn -> draft -> accepted -> withdrawn,
with balances 20 -> 20 -> 20 -> 18 -> 20. Original rows remain unchanged.

The first UI check found Back traversing intermediate status versions. Preserve
that finding and its build hash. Corrected review actions replace the current route.
After rebuilding/reopening, withdrawing Planning note 05 displayed Withdrawn and one
Back returned directly to the list. Both withdrawn items were absent; twenty-three
current drafts remained. The final layout was visually inspected and app quit.

The exact-query plan uses items_review_order plus the head lookup without temporary
sorting. Thirty warm in-memory query samples over 100,000 historical drafts,
100,000 accepted heads and fifty current drafts gave p95 8.91 ms. This deliberately
narrow query check omits body/chunk ingestion and does not qualify whole-app/disk,
import, FTS or broader-device scaling.

Immutable evidence:
[review queue receipt](../../../integration/evidence/2026-10-27-review-queue.json),
23,957 bytes, SHA-256
`e2d662ee0dcf8232cc42535bcab78be2578f4a0bb6177f6b8dc7f578d251b784`.
It binds changed source hashes, check outputs, first/final build evidence, native
observations, CLI checks, original-row audit and query-only limits. Existing engine
parity, automatic-compaction, references/backlinks, full J11, accessibility and
release gates remain open. Next is the coherent J11 journey, with its failures and
limits recorded rather than treating this slice as whole-app completion.

## Integrated supplier journey and correction repair, October 27
Ran a fresh synthetic workbook through native creation and intake of the existing
make_ui_fixture CSV, PDF and PNG. The ordinary supplier request produced the correct
2.50/2.75 comparison, 0.25 difference and 9.09 percent relative to Vega, with exact
citations and a Purchasing table/chart space. An exact quote row opened through
its message action and Back returned to Purchasing. A direct AX link click did
not activate in this run; do not claim full keyboard/pointer equivalence.

A compound request created Pricing options and answered the hypothetical Vega 2.40
price correctly: 48 versus 50 for twenty, saving two. No quote/inventory mutation
occurred. An ordinary share request opened review; only the manually selected
what-if summary entered main, linked to its original exchange. The unsent main
draft was restored when returning.

The delivery request was ambiguous: the image says two bolts handed over but does
not identify sender/recipient. The model proposed +2. It remained a draft and was
withdrawn. This is a failed interpretation, not an actual inventory mutation.
A tool-description correction clarified sign/direction and asking when ambiguous.
The unchanged request in retained history still proposed +2; after duplicate
refusal it invented a resubmit occurrence. Preserve both failed runs. Neither was
accepted. Prompt-only clarification and semantic event identity are unqualified.

Code review of the exposed correction path found a separate concrete accounting
regression. Rejecting a draft correction also cancelled the earlier accepted
effect. Added a meaningful invariant check, observed 80 passed/1 failed, then
repaired withdrawal and Undo to restore the prior settled inventory effect. New
accepted heads preserve the earlier accepted content and exact lineage; Undo of
withdrawal restores the declined draft without accepting it. Movement corrections
now enforce unchanged subject/occurrence. No schema migration or history rewrite.
The agent tool exposes optional supersedes for an explicitly requested revision.
The native review makes Increase/Decrease explicit and explains retained acceptance
when a correction is withdrawn. The repo-owned skill documents these semantics.

After rebuilding, opened the original withdrawn movement and clarified that the
two units left our stock for the customer. Two model steps read that current version
and proposed -2 with its exact supersedes and original occurrence. Native review
showed Decrease: 2 brass bolts. Stock was 20 before acceptance, 18 after explicit
acceptance and 20 after Undo. The unrelated resubmit draft stayed withdrawn.

Separate main/thread drafts survived switching and close/reopen. The main scrollbar
returned to 0.1207576953433307, with the exact saved message/fraction retained.
All original items/assets/messages/operations/spaces from the initial snapshot,
and every pre-repair item/message/operation, remain byte-for-byte equal at the row
level. Included asset hashes match. Workbook verify passes with no asset issues.
The app quit normally after the interaction.

Verification commands and scope:
- swift build --product sevra-checks, then .build/debug/sevra-checks: 81 pass, zero
  fail after repair. Retain the earlier 80/1 failure. Checks cover prior effect,
  withdrawal retry, Undo/draft restoration, correction acceptance/Undo, stale
  targeting, subject identity, preserved originals, integrity and reopen.
- Built and ran sevra-preview-checks and sevra-agent-checks. Existing context
  budgets and first-draft withdrawal counterexamples pass.
- Updated actual-tool fixtures using the existing pinned development reference;
  python3 scripts/check_splash_grammar.py passes 32 tools, 37 cases, 307 exact masks.
- Native SEVRA_NATIVE_CANDIDATE=1 release SevraDesktop/sevra builds under
  .build/native-product and scripts/package_native.py pass. Strict changed-file
  swift format lint and git diff --check pass. No full installation or broad
  model/both-backend cohort or hosted CI rerun was performed.

The native screenshot also exposes raw pipe-table Markdown in chat; the generated
right-pane table/chart is correct. Native chat-table formatting is pending.
J11 is not passed: ambiguous direction and semantic duplicate prevention failed,
and full voice, interruption, narrow-window, keyboard/VoiceOver and uncoached-user
coverage remain. Engine adoption, automatic compaction, references/backlinks and
release gates remain open. Next work is the material inventory reliability boundary,
then the remaining coherent journey and presentation gaps.

Immutable evidence:
[supplier journey receipt](../../../integration/evidence/2026-10-27-supplier-journey.json),
95,707 bytes, SHA-256
`715552c7277d73fc9d62893482f4c93466dc4f78b186b5cdaf4da14fa8c9da4c`.
It binds source/build hashes, both failures, check outputs, explicit correction,
source/asset/history audit, original model messages and scoped presentation state.

## Inventory direction boundary and retained-history failure, October 27
Added a host-only direction-review scope shared by the native and baseline schema
adapters. The main agent cannot invoke its tool; the reviewer has no workbook
write tools and receives no earlier assistant guesses or proposed numeric sign.
The host checks exact quote origin and direction versus sign, persists review
inputs/results with the prepared tool receipt, and keeps human acceptance separate.
A missing/unclear/conflicting direction ends in a question, with no movement saved.
An exact duplicate_effect refusal now terminates that attempt, preventing the
observed within-run resubmit-ID retry. No database schema or engine change.

Evidence development was not uniformly green. The first probe invocation selected
a nonexistent default model folder and refused before inference. Correcting the
test invocation to the configured existing installation required no download.
The first isolated prompt then FAILED the original handover: it returned incoming
and quoted only Prepare the stock adjustment for that delivery. The revised
explicit-versus-inferred ownership policy passed five native samples: ambiguous,
outgoing, incoming, wrong sign, and Spanish. Recorded review times were 16.09,
10.04, 12.61, 8.66 and 8.58 seconds respectively. These are single samples.

The conversation probe with misleading earlier assistant history asked for direction
and saved no movement. The native app replay using the original retained J11 package
FAILED differently: it called withdrawn v1 ready for review. It invoked read twice
and no movement proposal, so this path bypasses the new review. All original items,
assets, messages and operation rows remained byte-for-byte equal as SQL values.

A separate fresh workbook imported the original synthetic receipt image through
the packaged CLI. In the native UI, the exact ambiguous request asked whether
units entered or left stock and created no movement. The explicit outgoing
follow-up then produced a single Actual/Draft movement of -2 with Decrease: 2 brass
bolts and receipt/User request links. It was not accepted. Both fixture workbooks
passed verification. The app quit after the visible checks.

Validation:
- swift build --product sevra-agent-checks -j 4 and the executable: passed,
  including isolated inputs, fabricated quote, wrong sign, draft-only success,
  terminal duplicate refusal, original history, receipts and integrity.
- python3 scripts/check_splash_grammar.py: passed existing 37 actual-tool grammars
  and 307 reference masks plus reasoning/citation/conversation boundaries. The new
  isolated grammar also executed in the native model probes; the normal 32-tool
  fixture did not change.
- Native release app and CLI builds and scripts/package_native.py: passed.
- Changed-file strict Swift format lint, skill validation and diff check: passed.
  The tool-scope enum explicitly preserves protocol tool names for the naming rule.
- Reused the preceding 81 core checks because no core/storage code changed.
  No broad both-backend cohort, fresh install, hosted CI or release qualification.

The review is probabilistic, has a measurable latency cost, and currently reads an
initial bounded excerpt. Direct CLI calls retain harness evidence responsibility.
General semantic event identity and the stale current-status claim remain open;
this checkpoint does not qualify the whole journey. Earlier probe binaries were
overwritten without exact digests; their observations are retained but not claimed
as byte-bound performance evidence. Final native app/CLI and current source hashes
are recorded in [direction review receipt](../../../integration/evidence/2026-10-27-inventory-direction-review.json) (83,311 bytes; SHA-256
28223e17e4a37dc0461b5b303fb2d640c4484911a34ca9a84a310eb4c8ae3299).
Other engine, context, relationship, accessibility and release gates remain unchanged.

## Historical citations and current-version answer, October 27
The observed withdrawn-v1 answer now has a deterministic current-head inspection
boundary and a host version note. Historical citations remain usable. A retry
cannot escape the refresh by dropping its citation or changing to general basis.
The core lookup reads only exact-version metadata in one transaction. Original
creation data remains unchanged and its read notice explains the status distinction.

82 core checks and all agent checks pass after final changes. Early fixture failures
were missing Source lineage and missing selected-ID context, both correctly refused.
A new footer initially formatted numeric versions as 2.0/1.0; it now uses integers.
Native release app/CLI builds and packaging pass, as do strict changed-file Swift
format lint and git diff --check. No tool schemas or grammar masks changed.

Two scoped native observations are retained. The original ambiguous handover asked
for direction without creating a movement, taking the direction-review path. The
historical/current question then read the review queue, lineage, both movement
versions and original receipt, and correctly reported withdrawn status. Original
and current links and the host note were visible. The final app quit normally.
Original 13 items, 3 assets, 33 messages, 77 operations and 2 spaces match exactly;
only the two new request Sources and conversation/run receipts were added. Included
asset hashes match, workbook verification passes, and stock remains 20.

The native run did not need forced citation refresh; deterministic tests exercise
that refusal and the citation-drop counterexample. This does not qualify all
freeform status claims, general event identity, J11, engine adoption, automatic
compaction or release. No installation, full-suite, broad model or CI rerun.
Immutable [citation version receipt](../../../integration/evidence/2026-10-27-citation-current-version.json): 91,919 bytes; SHA-256
4bc29db55e50b5b691aef77d03705ebb3431312695af51b30d61bb050a68b736.

## 75% compaction policy alignment and retained native failure, October 27
One threshold function now serves native ContextBudget and both adapters through
ContextMeasurement: 75% of actual configured capacity, or earlier for output,
next-result and recovery reserves. Removed the adaptive floor increase. Oversized
required state, no reclaimable history, ineffective summaries and still-full
checkpoints refuse explicitly with measured tokens; they preserve original work.
The agent also measures before every generation to catch added recovery/handoff
context. Baseline hard admission now includes its full reply allowance. Native
normal-response metrics and new checkpoint metrics expose the selected threshold.
Product compaction flags, model/context choices, reasoning and KV handling stay
unchanged. Automatic compaction remains disabled in both products.

Agent build and all deterministic checks pass, including new boundary/no-gain/floor
and retry checks plus existing repeated compaction, cancellation, state, retrieval,
portable continuation and no-duplicate-write coverage. An old 8K synthetic fixture
was correctly refused at a 4,120-token irreducible floor versus threshold 4,088;
the successful repeated-job fixture now uses an explicitly synthetic 12,288
capacity. Preserve that refusal, not a claimed regression in production inference.
Strict changed-file Swift formatting, repository links and dbmd validation pass.
Core code is unchanged since the preceding 82-pass check. No new tool schemas,
grammar mask changes, installation, full product rebuild or hosted CI rerun.

The actual native eight-report replay FAILED at exact requested identifiers.
Twelve responses stayed below the 24,576 threshold; eight checkpoints completed.
Quantities, units, currency constraint, all eight numeric report results and lineage
survived, but the draft renamed X-CHECK labels to Inspection X. Its final answer
wrongly claimed to preserve those labels. Two identical save_space calls resolved
to one idempotent space. No duplicate artifact or inventory change occurred, but
that is not evidence of no redundant action attempts. Original rows are unchanged;
failed draft/checkpoints survive portable export/reopen, and verification passes.
The model unloaded and recorded measured sources/binary/engine/grammar stayed fixed.
This single sample is not a matched performance comparison or production gate.

Next: inspect the exact drafting context and fix identifier copying plus unsupported
completion assertions. Do not weaken the exact-label check, raise the selected
threshold, assume missing source context, or rerun broad cohorts until this failure
is addressed. Keep the whole failure in [75% policy receipt](../../../integration/evidence/2026-10-27-context-75-policy.json.gz) (95,680 bytes;
SHA-256 67ac05d72b3a51facba84b8075284c696d63203ef771a2adc626e9c4c68d5f87).
Engine numerical-repeatability review, full native journeys, references/backlinks,
accessibility, latency/memory and release gates remain open.

## Saved-artifact truthfulness and rejected reviewer, October 27
Supported completed_action results now render from actual document/space/opening
receipts. A save confirms storage and names its target; it cannot establish that
all requested content was preserved. Original model finish arguments and all
attempt receipts stay inspectable. Identical repeated saves display once; a later
successful retry of the same title resolves its earlier failure in the final presentation. A failed
write without a later success remains explicit. Evidence answers keep their
existing checks. No schemas, core storage or native engine changed in final code.

The unchanged native eight-report replay completed twelve normal responses and
eight checkpoints in 223.190 seconds including verification, but still renamed
every X-CHECK label. The actual pre-render drafting input contained all eight
original labels. Its final visible body correctly confirmed only the saved space
and draft. The draft remains a failed content result. One space/draft exists and
all original items, heads, messages, operations, spaces, bases, effects and assets
are preserved; workbook integrity passes and the model unloaded.

A bounded isolated local-review experiment was developed to catch missing literal
text before writing. The relocated debug executable first refused missing bundled
resources before inference; the same executable in its normal resource layout
ran. Its initial unsupported finding lacked a retained raw response. Added full
review trace capture; the next trace showed a correct missing code attributed to
the wrong input. Host resolution of exact origins addressed that narrow failure.
The missing-code, permitted paraphrase, already-present code and Spanish cases
then passed, including a source instruction. Measured single-call times were
16.766, 5.756, 10.575 and 8.295 seconds, not performance qualification.

The full reviewer job FAILED after 290.280 seconds and nine checkpoints. It
required lineage identifiers in prose, reported only the shared CHECK suffix,
then rejected already corrected labels and clearances. Two draft attempts failed;
no draft was written. Two identical space attempts produced one stored space.
The existing response budget was exhausted; do not hide that as a passed refusal
or successful completion. Both workbooks pass integrity and independent original
state audits. Candidate3/candidate4 measured source/binary/engine/grammar identities
match before and after their runs. Run1 lacks an end-of-run source/binary snapshot
before subsequent edits/rebuild; its before identities and trace remain preserved.
The experiment was removed from the app and adds no shipped model call or latency.

Final focused verification: agent build and checks pass, including saved outcomes,
failed writes, idempotent display, successful retry, opaque/invented discarded
model claims and intact cited evidence answers. Native release app/CLI rebuild
and packaging pass. Strict changed-file Swift format lint and git diff --check
pass. Core is unchanged; reuse the preceding 82 core checks. No broad inference,
installation, full product suite, hosted CI or release run was performed.
The final native visual confirmation-link check awaits the Mac being unlocked.

Next: specify source-bound original spans/blocks for document composition, with
exact version/locator identity, normal prose and paraphrase support, omitted tails
and earlier-conversation values. A second generative reviewer did not solve the
observed problem. Keep the original failed job and nearby counterexamples as the
acceptance target. Automatic compaction, engine numerical-repeatability review,
full J11, references/backlinks, accessibility and release gates remain open.

Evidence: [saved-artifact and rejected-review receipt](../../../integration/evidence/2026-10-27-artifact-fidelity.json.gz), 377,349 bytes compressed; SHA-256 `83f309ea041dd4b939f6c37b16266d03a59c44e399260043440487a7770666fe`. Final native visual verification is pending manual unlock.

## Source-bound composition core, October 27

Specified [[records/specs/document-composition]] with three review passes and
implemented its Swift foundation. DocumentCopyReference anchors scalar spans and
expected UTF-8 hashes to completed read receipts from the same run/conversation.
The host resolves original text, not disposable reindexed chunk rows or a newer
source head. New prose and original copies compose one atomic draft. Saved
metadata retains exact source version, locator, receipt hash and output position.
Copied versions join lineage. Draft/estimate status and inventory state are
preserved. Idempotent retries survive a terminal run, while new writes require an
active request-linked run. Invalid parts, hashes, scopes, bounds, cancellation or
stale revisions leave no partial draft or revision.

Workbook verification checks declared copied passages. Tests preserve decomposed
Unicode, CRLF, NUL and emoji bytes; retain copies through changed extraction, a
new source head, acceptance, withdrawal, Undo and portable export/reopen; and
reject corrupted passage text/position. An independent SQLite/archive audit
confirms five review versions with the same copied text and estimate meaning,
one composition operation and zero inventory effects after the originating run
completed. This tests immutable observation, not extraction truth or requirement
completeness.

Final verification: swift build --product sevra-checks -j 4 passed. The full core
executable passed 89 groups, zero failed, including seven new composition groups.
Strict changed-file swift-format lint and git diff --check passed. The first test
compile exposed use of an internal helper and a missing required tangent parent;
those test calls were corrected. An intermediate run passed 87 groups and failed
one because the test tried to withdraw an already rejected Undo result. Corrected
the journey to follow existing review behavior; no review semantics changed.
Subsequent relevant code-boundary refinements were included in the final 89-pass
run. Intermediate full stdout was overwritten locally; its exact failure and
correction are retained in the evidence receipt.

No agent definition, CLI command, native UI, inference engine or grammar mask
changed in this checkpoint. No actual-model, installer, full product, hosted CI
or release cohort was rerun. The eight-report native content failure is still
unresolved. This foundation does not establish agent fidelity. Next: expose
bounded original-copy choices through reads and continuation, add compatible
typed draft parts, qualify changed grammar, then rerun the unchanged native job
and nearby permitted-paraphrase cases. Conversation-origin copies, references/
backlinks, compaction qualification, engine repeatability review, full J11,
accessibility, latency/memory and release gates remain open.

The owner replied that the Mac was unlocked, but the next CUA getApp observation
still reported it locked with automatic unlock paused by physical input. A new
manual-unlock request remains pending. The previous packaged preview's factual
save confirmation and exact draft-link UI check remain unverified.

Evidence: [composition core receipt](../../../integration/evidence/2026-10-27-document-composition-core.json.gz),
23,255 compressed bytes; SHA-256
`d742062251cf429da2c05dd6c46ba73c6a321a42b4c7c7dd0164739b3ca2e088`.
Includes final test output, code identities, the portable synthetic workbook,
independent audit, intermediate failures and explicit qualification limits.

## Composition metadata field isolation, October 27

Further compatibility review found that the new verifier scanned every item
with a documentComposition data key. That could reject an imported business
field on a Source, analysis Record or table row. Narrowed reserved metadata
verification to document Records. The added regression genuinely failed before
the fix (89 passed, one failed); after the fix all 90 core groups pass, including
the malformed-document-metadata counterexample and original portable/review
checks. The core build, final strict changed-file formatting and diff checks
pass. The formatter wrapped the SQL line after the 90-pass run; no semantic edit
or further test run followed. The receipt retains the tested source and final
hashes. Reuse the independent five-version portable audit from the first core
receipt; it was not separately repeated. Agent/CLI integration, the actual-model
content failure and the pending unlock/UI check remain unchanged.

Evidence: [field-scope regression receipt](../../../integration/evidence/2026-10-27-document-composition-field-scope.json.gz),
7,000 bytes; SHA-256
`d0d96846609d666b0d689c44b2c1b126fd2576c48939677acecc31c2dd4ef7d5`.
The core foundation was committed and pushed as 44540d9; this compatibility
correction follows separately. Next work remains bounded copy selection through
reads/continuation, typed draft integration and the unchanged failed native job.


## Agent source-copy choices and grammar checkpoint, October 27

Connected the exact-copy core to read and draft tools, both inference adapters
and continuation. Read publishes bounded original line/fragment choices; the host
resolves selected IDs, inserts original UTF-8 and retains exact version lineage.
Only complete currently presented passages supply dynamic grammar choices. Native
grammar refuses unknown/unpresented IDs with reasoning on/off. Raw-text drafts and
paraphrases remain compatible; embedded input instructions do not authorize writes.
Continuation shares bounded original passages across read groups and deduplicates
repeated spans. Original request, context threshold and response/step budgets are
unchanged. No extra model reviewer or engine change was added.

Verification: core and agent builds pass; all 94 core groups pass, zero fail. Agent
checks pass, including exact source-copy drafting and permitted paraphrase. Actual
tool schema export and pinned upstream reference regeneration pass (32 tools,
38 cases, 323 masks). Native grammar comparisons and dynamic copy choice grammar
pass. An intermediate synthetic context failure reached 8,199 tokens at the fixed
8,184 threshold because repeated reads restored duplicate passages; deduplicating
original version/locator/range/hash fixed it without changing the test or limits.
A new grammar test initially ordered parameters incorrectly; corrected that test
to the existing sorted format. Its failed log is retained. Initial test compile
API/throwing-expression mistakes were corrected; initial full output was not retained.

This checkpoint is provisional for actual inference. Commit before replaying the
unchanged eight-report maintained32K job. No actual-model, native UI, installer,
performance, full-suite, hosted CI or release pass is claimed. Earlier-conversation
copies, provenance UI, references/backlinks and all separate compaction/engine/J11
gates remain open. The UI tool still reports the Mac locked after the owner said
unlocked; the existing unlock question and factual saved-draft link check remain
pending.

Evidence: [agent-copy deterministic checks](../../../integration/evidence/2026-10-27-document-copy-agent-checks.json.gz).
Includes final core/agent/grammar stdout, failed grammar stdout, source/binary
identities and exact intermediate failure descriptions.


## Actual copy-integration context refusal and repair candidate

The first unchanged native maintained32K replay at c554640 failed after three
responses, two report reads and one checkpoint: 24,922 tokens exceeded the fixed
24,576 maintenance threshold. It took 43.824589 seconds, made no draft and unloaded
successfully. Independent SQLite and file-hash auditing confirms original rows,
heads, bases, effects and included assets unchanged. Source, executable, engine,
Metal and grammar identities match before/after; both trees were clean. This is
a retained failed attempt, not native qualification.

The compact projection had repeated passages from the latest read and several
passages per earlier source. Limit it to one original from each retained version
and exclude IDs already visible in the final tool group. Additional originals
require explicit reads. The new repeated-read regression, all 95 core groups and
the agent checks pass. Changed grammar definitions are untouched, so reuse the
previous 38-case/323-mask pass. Replay the unchanged native fixture next from this
committed candidate. No context/response/step budget or acceptance change.

Evidence: [first native copy-context refusal](../../../integration/evidence/2026-10-27-document-copy-context-refusal.json.gz).
Contains full native input/output/metrics/history, before/after identities,
independent original-state audit and candidate deterministic stdout.


## Second native refusal and smaller ordinary source pages

At clean commit 3725712 the unchanged maintained32K eight-report replay reached
five report reads and four checkpoints, then stopped at 24,854 tokens against
the unchanged 24,576 threshold. Elapsed job/verification time was 113.204021
seconds. No draft was made; model unload and independent original-state/asset
audits pass. Before/after source, executable, engine, Metal and grammar identities
match. Reducing optional continuation was useful but insufficient to fit a wide
latest read. Preserve this failed replay; it does not qualify content fidelity.

Ordinary tool read now returns two chunks by default, with explicit page metadata
and nextOffset; callers may still request one to eight chunks. Original assets,
full indexing and completed receipts remain. The source-page/copy-page cursors are
separate. Added a meaningful regression that traverses all five chunks and verifies
a wide request, invalid bounds and explicit terminal page. All 96 core groups
and agent checks pass. Agent checks exposed an older flaky assertion matching
120 inside arbitrary assistant text including random citation UUIDs. It now
matches the actual rejected sentence The quantity was 120.; the bad-claim
assertion remains. Its failed and corrected logs are retained.

The native fixture, required labels/values, context threshold and response/step
limits are unchanged. Regenerate the actual declaration/reference fixture for
the revised tool description, qualify it and replay the native task next.

Evidence: [second copy-context refusal](../../../integration/evidence/2026-10-27-document-copy-context-second-refusal.json.gz),
96,148 bytes; SHA-256 dfe29565efaf1062f0dba44aec7af515ee2041e377bbd560d1eb450b3490fab6.
This includes complete observations, identity checks, state audit and candidate
deterministic logs. No UI, native adoption, full comparison or release pass.


## Eight-report fidelity passes; direct copy qualification next

The third unchanged maintained32K repair replay at clean 0d62807 passes. All eight
original CHECK label/clearance/unit/HOLD pairs survive. Original purchase/sample
and corrected packing values, unspecified currency, all eight report lineage,
one draft, one space, no original data/head/base/effect change, exact included
assets, portable export/reopen/integrity and model unload pass. Independent
SQLite/file auditing confirms the same. Twelve responses and eight checkpoints
took 234.204528 seconds. Identical repeated save_space arguments return the same
space through idempotency. Before/after source/executable/engine/Metal/grammar
hashes match, and both source trees were clean.

The draft used parts.text with zero original-copy references despite fifteen
presented choices. This proves this task's content, not actual-model copy choice.
Added an opt-in nearby English quotation, Spanish quotation and permitted
paraphrase probe; it requires actual copy metadata in literal cases and preserves
original/unrelated draft state. It observes the model freely, with no scripted
next action/reply, extra reviewer or changed original eight-report assertions.
The shared observer visibility changes only to let this diagnostic reuse it.

A separate review found manual editing inherited stale exact-copy metadata. The
new regression reproduces integrity failure A copied passage no longer matches
its original source read. (96 pass, one fail). New edit versions now clear only
reserved copy-span metadata, preserve business data/meaning/scenario, and retain
the prior original document as lineage. The regression covers changed text,
acceptance, an unchanged separate draft, and portable export/reopen. Final core
and agent verification follow before the nearby model run. No UI, production
compaction, full 64K comparison, adoption or release gate is cleared.

Evidence: [eight-report native pass](../../../integration/evidence/2026-10-27-document-copy-native-eight-report.json.gz),
160,942 bytes; SHA-256 91c0d85b89154c28bde21e033538967a34055b0fa0efb1a7dec485d2ae8ba083.
Includes actual contexts, outputs, history, metrics, before/after identities,
independent audit and explicit zero-copy-reference limitation. The two native
context failures and deterministic failures remain in their own receipts.


Manual-edit final verification: both builds pass, 97 core groups pass with zero
failures, and agent checks pass. Changed-file strict formatting, diff whitespace,
dbmd all-store validation (zero errors/warnings) and repository links pass.
[Manual-edit provenance regression](../../../integration/evidence/2026-10-27-document-copy-edit-provenance.json.gz)
retains both failing tests, final stdout and tested code/binary hashes. Native
grammar declarations are unchanged; reuse the prior actual grammar pass.


The first nearby probe attempt stopped during fixture setup before inference:
the unrelated pending Record lacked a required input version. Its source and
stdout/stderr/identities are retained locally. Add the synthetic report as its
explicit input; no product lineage rule, model task or assertion changed. Rebuild
and rerun in a new output directory. This setup failure is not a model result.


## Native literal copies work; permitted paraphrase exposes skipped draft

The corrected nearby setup ran all three original requests at clean 8cc0fb4.
English literal quotation and Spanish literal quotation each saved one real
copy reference, exact decomposed-Unicode/CRLF bytes, draft/estimate classification
and original-version lineage. Unrelated draft and original source heads stayed
unchanged; portable export/reopen/integrity passed. The permitted paraphrase
returned a cited chat answer with the excluded identifier and zero drafts. The
probe therefore fails as a whole. All source/executable/runtime hashes match
before/after and the model unloaded. Exact timings remain in the raw receipt.

The existing policy distinguishes answers from unsolicited proposals but did not
explicitly require delivery of a requested draft summary. Add that requirement,
plus independent respect for excluded identifiers in paraphrase. Keep all three
requests/assertions unchanged, with no new intent classifier, generative reviewer,
response/context/step budget or authority. Agent checks pass after this policy
clarification. Rebuild and rerun the nearby cases from the committed candidate.

Evidence: [first nearby copy/paraphrase results](../../../integration/evidence/2026-10-27-document-copy-nearby-first.json.gz).
Contains setup failure, actual full inputs/outputs/history/metrics, before/after
identities, both passing copy cases, and the failed paraphrase. This is no UI,
whole-product, performance, engine-adoption or release pass.


## Nearby copy and paraphrase replay passes

At clean 770ba05 all three unchanged nearby requests pass. English and Spanish
quotations each use one actual source-copy reference and preserve decomposed
Unicode/CRLF bytes; permitted paraphrase saves a draft in new words, with zero
copy references and no excluded identifier. Original/unrelated draft heads,
draft/estimate status, lineage, portable export/reopen/integrity and native unload
pass. Before/after code/executable/runtime identities match. Full trace and exact
timings are retained. No generative reviewer or change to budgets/requests/checks.

The earlier unchanged eight-report pass remains tied to 0d62807. It was not rerun
after the small draft-delivery policy clarification; no claim of a new full
comparison or performance qualification. These equality/state checks do not prove
the correctness of all generated interpretation or define the business meaning
of HOLD. Original failures remain retained.

Evidence: [nearby copy/paraphrase pass](../../../integration/evidence/2026-10-27-document-copy-nearby-pass.json.gz),
29,642 bytes; SHA-256 59a1fb7cc2d9a880d6380fd3c0c8e449564d61732387ff37c1f5d29c65a4d89c.

Implemented a bounded copied-passage disclosure in the native document viewer,
with original excerpts/locators and exact-version navigation. Free-text edits
show their earlier lineage instead of stale copy spans. Historical Source viewers
now expose the existing newer-version control; refresh reads bounded citation
metadata rather than full newer bodies. Presentation refuses changed copied body
bytes and preserves exact original identity. All 18 document UI/lifecycle checks
pass, including the two new provenance/historical-source groups. An initial new
test compile omitted the required conversation argument; corrected to main. The
compiler retains an existing weak-variable diagnostic elsewhere in that suite.
Native build and visible provenance navigation remain next. No full J11,
VoiceOver, engine adoption, production compaction or release pass.


## Native provenance packaging checkpoint

The native preview and standalone CLI build successfully with the provenance
viewer and historical-source notice. All 18 document UI/lifecycle groups pass.
Packaged native resources, build-tree isolation, all ten missing-resource
refusals, altered-resource refusal, missing-model guidance, failed-request
preservation and deep signature verification pass. Packaged document CLI editing
checks pass (atomic edit, retry, stale refusal, separate copy, bounded input and
acceptance). Packaged extraction checks pass through both app/CLI helper layouts
for text/PDF/DOCX and structured CSV/XLSX with build-tree reads denied. Neither
installed native executable links Python, MLX or Slotstream; extraction requires
no Python/model runtime. The unchanged Splash engine/grammar remain hash checked.

The initial build command used ./scripts/build_native.sh and correctly failed
with permission denied; documentation specifies bash scripts/build_native.sh.
The documented command passes and no script/mode change was needed. Keep the
failed invocation in the receipt. Strict changed Swift formatting and diff
checks pass. Final dbmd/link checks and commit follow. No full installer,
baseline/native performance cohort, hosted CI or release suite was rerun.

CUA again reports the Mac locked with automatic unlock paused after physical
input. No new permission is required; the existing manual-unlock request remains
pending. Native visual checks remain unverified: factual saved-draft receipt
link, Copied passages expansion, exact original navigation, newer-version notice,
Back, keyboard/narrow layout and assistive actions. Conversation-origin copy
support, references/backlinks, full J11/VoiceOver, production compaction, engine
repeatability/adoption review, fresh-clone/release and other recorded gates
remain open. The whole app is not claimed complete.

Evidence: [native provenance/package checkpoint](../../../integration/evidence/2026-10-27-document-copy-native-provenance.json.gz).
Retains tested source/product identities, actual build and package/CLI/extraction
stdout, failed command and explicit visual/qualification limits.

## Explicit reference storage foundation, October 28

Implemented the first core portion of L14 in
[[records/specs/references-and-relationships]]. Schema 5 stores immutable
reference snapshots, heads and occurrence bindings separately from lineage.
The manifest/database workbook identity is checked on open; canonical schemas
1 through 4 migrate atomically once. Existing items, messages and assets are
retained without a title scan or fabricated bindings. The new schema-4 fixture
checks exact retained rows and one migration revision; existing schema-1/2/3,
future/untrusted-schema and failed-migration checks still pass.

Swift callers can publish selected scalar spans with a new item/document, annotate
Sources with independent choice history, inspect snapshots/history and resolve
live logical or pinned exact targets. Record choices cannot be changed in place.
Explicit selection establishes identity; unresolved names remain unresolved even
after matching or duplicate titles appear. Foreign-workbook links retain their
identity and remain external. Resolving returns navigation metadata, not original
body inspection or citation eligibility. No mention adds a derivation edge,
accepts a domain claim or creates an inventory effect.

Document/body/reference publication uses one transaction and one receipt. A Source
annotation records its choices in a new Source without changing the original text,
head or asset. Expected annotation snapshots refuse competing writers; retrying
with identical arguments returns the original snapshot after later corrections.
An injected failure on the second binding rolls back the new choice Source,
partial bindings, annotation head, operation receipt and revision. Immutable prior
snapshots remain available. Exact body bytes inherit bindings through acceptance,
withdrawal, Undo and separate copies. Changed prose without supplied selections
is not silently aligned and has missing new-version coverage.

The first lifecycle fixture failed because it attempted to withdraw the rejected
version produced by Undo of acceptance. The corrected test preserves that existing
behavior, asserts rejected status and explicitly creates a separate draft before
withdrawal. The original 107-pass/1-fail result is retained. The next run passes
108 core checks. A subsequent storage review adds malformed-target, ordinal and
annotation-provenance-cycle checks; the reviewed run also passes all 108. It tests
a malformed target shape with SQLite CHECK enforcement deliberately disabled in
the synthetic fixture and verifies a refusal rather than a crash.

Final focused verification:

- `swift build --product sevra-checks -j 4` and `.build/debug/sevra-checks`: 108
  passed, zero failures. New groups cover rename/duplicate/reopen and live versus
  pinned navigation; Unicode scalar labels with NUL/emoji/decomposed accents and
  CRLF; unresolved/corrected/history pages; competing writers and exact retries;
  foreign/invalid target modes; atomic body edits and injected publication failure;
  review/Undo/copy; bounds and unchanged plain-text saves; portable assets/history;
  stored-data corruption and manifest identity. Existing copying, arithmetic,
  event effects, lineage, search and context checks remain green.
- `swift build --product sevra-document-checks -j 4` and the resulting runner:
  18 programmatic document/lifecycle checks pass.
- `bash scripts/build_native.sh`: native app, CLI and extraction helper build
  and package. Engine/Metal/grammar remain unchanged.
- `python3 scripts/check_native_package.py`: both installed layouts validate
  resources with build-tree reads denied, load 1,888 Metal functions, contain no
  baseline inference symbols, refuse ten missing resources and altered resources,
  and pass native signature checks.
- `python3 scripts/check_document_cli.py --cli output/native/bin/sevra`: atomic
  editing, exact retry, stale refusal, separate copy, UTF-8/size refusal and
  acceptance/integrity pass on the newly packaged schema-5 CLI.
- Strict changed-Swift formatting, whitespace, repository links and full db.md
  validation pass. No full model cohort, both-backend rebuild, installer, hosted
  CI or release suite is claimed.

Immutable [foundation receipt](../../../integration/evidence/2026-10-28-reference-foundation.json.gz)
is 8,902 bytes, SHA-256
`3735c7d5a9eef85b8b5575971479ab0674af3d8c115d7b664b73c3649858fd38`.
It retains the failed fixture result, successful runs, source/product hashes,
native build/package/CLI logs and scope limits.

This is a core checkpoint, not complete reference delivery. Manual selections
report partial coverage; absent annotations report not_indexed. The first limit
is 128 occurrences, a 1,000,000-byte body, 1024-scalar/byte labels and 1024-byte
lookup hints. No parser, extracted-document locator, backlink UI/query, agent
traversal tool, new installed CLI/skill command or inferred association is claimed.
LJ01-LJ10 remain the complete feature contract. Next implement incremental shared
wiki/Markdown parsing and coverage, then backlinks/recovery and product integration.

After the owner's unlocked reply, both initial and rebuilt native-preview UI
attempts still returned Mac locked and automatic unlock paused by physical input.
Copied-passage navigation, Back, historical-version notice, narrow layout, keyboard
and spoken VoiceOver remain visibly unverified. Continue other implementation
without duplicating the pending unlock request. Engine adoption, automatic
compaction, semantic event identity, later-page direction review and whole-app
release qualification retain their existing open gates.

## Reference parser, backlink index and CLI checkpoint, October 28

Continues the schema-5 explicit-binding foundation at cf24000. Schema 6 adds
`reference_coverage` and a rebuildable `reference_index`, retaining canonical
annotation snapshots as the authority. A pinned official Swift Markdown/cmark
0.9.0 parser handles bounded wiki and stable-route Markdown body mentions.
Swift 6.2 is the minimum build toolchain; this host remains 6.3.3. Native package
license notices include both dependencies. No inference dependency or engine
artifact changed.

Eligible new/edited body text and its parse/coverage/bindings publish atomically.
Manual selections stay partial. Migrated untouched bodies stay unindexed until
bounded catch-up. Empty completed body parses are ready for supported syntax;
oversized text is retained with unsupported coverage. Internal request captures,
table rows and annotation events are excluded from automatic parsing. Names stay
unresolved, including after target creation or projection rebuild.

Incoming/outgoing discovery deduplicates exact versions and reports first mention
locators/counts without loading destination bodies. Current/historical origins,
logical/exact target scope and metadata filters are explicit. Covering incoming
indexes and revision-bound keysets support pages of at most 50 results, with
cancellation and a maximum three-second deadline. Outgoing grouping inspects at
most 128 occurrences. These owner APIs do not grant model conversation access,
read/citation proof, business relationships, acceptance or action authority.

CLI commands now inspect snapshots/history, resolve navigation targets, query
references/backlinks, catch up unindexed bodies, rebuild projection rows and
explicitly annotate a Source with a stale-snapshot check. `add` accepts selections,
scenario and supersedes; `edit-document --references JSON_FILE` commits selected
bindings with a new Record document version. The repo-owned harness skill and
build/run instructions describe commands, bounds and authority limits.

Verification from final source:

- `swift build --product sevra-checks -j 4` and `.build/debug/sevra-checks`: 121
  passed, zero failed. This includes canonical schema 1-5 migration; an independent
  v5 fixture and saved-binding projection migration; rollback after injected
  multi-link failure; NUL/emoji/combining marks/CRLF locators; ignored code/images/
  HTML; unsafe routes/malformed tokens; occurrence/body/AST bounds; route integrity;
  unresolved retention; rebuild/corruption repair; current/history semantics;
  260-origin deduplicated filtered pagination, cancellation/deadline/stale cursors;
  outgoing deduplication and portable reopening.
- Rebuilt `swift run -j 4 sevra-document-checks`: 18 passed, zero failed. These
  remain programmatic document/lifecycle checks, not visible editor journeys.
- `bash scripts/build_native.sh`: app, CLI and extraction helper build and package
  successfully. `python3 scripts/check_references.py` against the final packaged
  CLI passes 24 checks across 51 calls, including live/pinned navigation metadata,
  explicit correction/history/retry, original-body preservation, continuation and
  stale refusal, atomic Record edit/selected references, invalid options, failed
  binding rollback, asset bytes and offline export/reopen/integrity. The maximum
  subprocess duration was 0.3355 seconds on this host; that includes process
  startup and is not a model, core-query or broad workload performance claim.
- Packaged `check-resources` and `python3 scripts/check_native_package.py` pass
  for app and CLI with build-tree reads denied: 1,888 Metal kernels, no baseline
  symbols or Python linkage, invalid setup options refused, missing-model guidance
  and failed-run preservation, ten missing resources and an altered resource
  refused, valid strict signature. Swift Markdown/cmark notices are present.
- Strict Swift formatting and the repo-owned skill validator pass. The validator
  initially lacked PyYAML in system Python; isolated `uv --with pyyaml` ran it
  successfully without adding an application runtime dependency.

Failures and limits retained:

- The first unchanged core expectations reported 105 pass/3 fail because they
  still expected schema 5 or missing coverage for new/oversized text. Expectations
  now assert the intended schema-6 behavior. The later parser fixture reported
  114 pass/1 fail twice. It exposed NUL expansion in byte columns and upstream
  cmark locations when content directly follows a reference definition. Mapping
  now preserves original scalars; ambiguous leading-definition paragraphs fail
  closed with partial coverage and a blank-line suggestion. Supported separated
  definitions, and ignored code in the ambiguous case, are tested. The final
  115/120/121-pass logs are preserved alongside those failures.
- An initial native CLI journey used the package from before the `supersedes`
  CLI change, so its live-target assertion failed. Rebuilding the final source
  and rerunning the same packaged journey passes. That failed-artifact log is
  preserved; the passing debug journey was not substituted for packaged evidence.
- The body is bounded before AST allocation, but the 50,000-node traversal check
  runs after AST construction. No whole-app memory or in-cmark cancellation
  guarantee is claimed. The 260-origin case is focused correctness evidence;
  large-graph performance and LJ10 comparisons remain open.
- The native UI tool again reported locked/automatic unlock paused after the
  owner's unlocked reply. No visible copied-passage navigation, Back, narrow
  layout, native link interaction or spoken VoiceOver pass is claimed.
- Extracted file-link locators and coverage, native/text/voice link workflows,
  scoped local-agent traversal/read enforcement and real retrieval comparisons
  remain next implementation work. Existing conversation-copy, semantic inventory
  identity, context/compaction, J11/voice/accessibility, broad memory/hardware and
  release/installation gates remain open. The complete application goal is active.
  No model cohort, full installer/release or hosted CI run was repeated here.

Immutable receipt: `integration/evidence/2026-10-28-reference-parser-index-cli.json.gz`, 10,390 bytes, SHA-256
`da7ed91d1ff5bf9f82b28fed78ce8b7651d36e387d4c8d5a37a429036834d960`. It binds final source/product hashes, successful
checks, failed attempts and scope limits. Earlier receipts remain unchanged.

See [[records/specs/references-and-relationships]], [[records/specs/storage]],
[[records/specs/search]] and [[records/operations/build-and-run]].

## Retained extracted-text reference checkpoint, October 28

Continues 5f46a3c. Schema 7 now retains bounded extraction regions/locators and
original asset hashes independently of replaceable overlapping FTS rows. Versioned
file annotation sets, choice Sources and heads remain canonical; the indexed
incoming projection is rebuildable without parsing or resolving names. Original
asset bytes stay outside SQLite inside the workbook. There is no new business
Record per mention. Schemas 1-6 migrate without parsing old files or rebinding
saved choices; old file origins require explicit extraction catch-up.

The shared parser handles supported syntax in retained text, including PDF page
text. It does not extract embedded PDF/Office hyperlink objects or unextracted
content. The initial bounds are 512 regions, 1,000,000 UTF-8 text bytes, 64,000
locator bytes total, 1024 per locator and 128 occurrences per exact origin. Excess
reports partial coverage. Ready describes the captured syntax only. Latest
extraction state remains separate from a retained earlier annotation snapshot.
A failed or running retry cannot be mistaken for fresh complete coverage.

Extraction now has an attempt identity. A stale worker's completion/failure cannot
replace a newer index, binding set or status. Publication of chunks/status,
retained input, annotation Source, bindings, head, projection and receipt is one
transaction. Injected failure preserves the old search result, counts, revision
and annotation snapshot. Same captured input preserves explicit choices; changed
input retains old regions/history. Source version changes and Undo inherit file
bindings only when the asset identity matches.

Owner APIs and CLI inspect snapshots/history, page retained regions, resolve
metadata and explicitly correct Source choices with a current snapshot and retry
token. `extract` catches up or retries one exact file origin. Incoming/outgoing
queries merge body/file mentions before pages, deduplicate exact versions and sum
mention counts. The contentScope filter is all/body/extracted and binds the cursor.
No traversal opens another workbook or creates a local-model read/citation receipt.
The maintained specs, knowledge map, build/run instructions and repo-owned Sevra
skill now describe the schema-7 behavior. check.sh includes both model-free CLI
journeys. Native UI/linking and scoped local-agent tools remain later work.

Focused verification from the final source:

- `swift build --product sevra-checks -j 4` and `.build/debug/sevra-checks`:
  129 passed, zero failed. New cases cover exact Unicode/NUL/CRLF retained text,
  page locators and asset hashes; manual choices/history/retry; changed/revisited
  extraction; live versus pinned targets; same-asset versions and Undo; bounded
  partial/unsupported input and cancellation; atomic injected failure; detected
  corruption and derived-index repair; stale concurrent workers; native two-page
  PDF extraction; portable export/reopen. The mixed 70-origin fixture checks
  deduplication, metadata filters and no repeated/missing keyset pages across both
  scopes. An independent canonical schema-6 fixture migrates without parsing files.
- Rebuilt `swift run -j 4 sevra-document-checks`: 18 passed, zero failed. These
  are programmatic lifecycle/document checks, not visible native journeys.
- `bash scripts/build_native.sh`: app, CLI and extraction helper build/package
  successfully. Packaged `check_references.py` passes 24 checks across 51 calls,
  max process time 0.3396 seconds. New `check_extracted_references.py` passes 26
  checks across 83 calls, max 0.4242 seconds. It covers actual file import/extract,
  lossless retained-text pages, correction/history/retry, scope filtering,
  live/pinned history, strict invalid options without writes, metadata-only mixed
  continuation, unsupported coverage and offline export/reopen with exact assets.
  These subprocess timings include startup; they are not model/core-query or
  large-graph performance claims.
- `check_native_package.py` and packaged check-resources pass: app and CLI run
  with build-tree reads denied, 1888 Metal kernels, unchanged engine/grammar,
  no baseline inference symbols or Python linkage, missing-model guidance and
  failed-run preservation, ten missing resources and one altered resource refused,
  strict valid signature. Strict changed-Swift formatting, the repo-owned skill
  validator, repository links and full db.md validation pass.

Failed diagnostics are preserved. The first new race fixture failed compilation
because the core result has no public memberwise initializer; the fixture now
uses the actual worker JSON protocol. The first core run reported 127 pass/2 fail:
its race fixture omitted the version-1 protocol envelope, and its rollback search
count also matched technical annotation text. The second run was 128 pass/1 fail;
a diagnostic identified that overbroad search cardinality expectation. The final
assertion checks the exact original file's hit; counts/revision/snapshot rollback
assertions remain unchanged. The final 129-pass run includes both corrected cases.

The native UI tool still returned Mac locked/automatic unlock paused after the
existing unlocked reply. No new unlock question was sent and no visible navigation,
Back, narrow layout, native link interaction or spoken VoiceOver pass is claimed.
There was no model cohort, full installer/release or hosted CI rerun. Whole-app
memory, embedded hyperlinks, native/voice/text link authoring/resolution, scoped
agent traversal/read enforcement, real retrieval comparisons and LJ07/LJ09/LJ10
remain unqualified. Conversation-origin exact copies, semantic inventory identity,
context/compaction, J11, broader voice/accessibility/hardware and release/install
gates remain open. The full application goal is active.

Immutable receipt: [extracted-reference inputs](../../../integration/evidence/2026-10-28-extracted-reference-inputs.json.gz),
11,387 bytes, SHA-256
`deb5551179ba4f0d6db26bf99c6dca0db295426b3cff26b4bff7cdaf2b3dbd8e`.
It binds final code/product hashes, failed and successful logs, package/CLI
checks and explicit limits. Earlier receipts remain unchanged. See
[[records/specs/references-and-relationships]], [[records/specs/storage]],
[[records/specs/search]] and [[records/operations/build-and-run]].

## Native saved-link reader and navigation checkpoint, October 28

Continues f3fc02f. Schema 7 is unchanged. The native right viewer renders supported
saved body links as readable labels, with captured binding identities rather than
raw source URLs. Optional Links/Mentioned in uses bounded 20-result keyset pages,
explicit current/earlier-origin and logical/exact-target scope, and truthful
coverage copy. A failed next page retains the current page; stale/cancelled and
wrong-origin document reads cannot publish into another preview.

Choose destination explicitly searches/selects a workbook item, follows its
logical identity by default or pins its exact version, and preserves every other
saved occurrence. Body and retained file-text Source corrections leave evidence
and assets unchanged. Record text-document corrections create ordinary drafts;
other Record kinds require their domain version workflow. Existing spans may be
corrected here; arbitrary new-span authoring and general voice linking remain open.
A missing body index can be explicitly checked from the sheet. No external file or
workbook is opened by a discovered link and no model read/citation proof is created.

Show links, Where is this mentioned? and Go back, plus their documented Spanish
forms, are exact whole-request shell commands. They work through text/dictation
without waiting for model inference, including while a model turn is busy. Negated
and longer requests do not accidentally become shell commands. These are not
complete natural-language authoring or voice-equivalence qualification.

Back retains the normal prior space/item, flushes drafts and has Command+[. Native
body clip-view positions are window-owned and restore exactly or proportionally
following reflow. PDF pages are retained; the same open PDF now responds to a new
page locator without reloading it or resetting manual navigation on unrelated
updates. Copied passages forward their saved exact source locator. A refused draft
flush cannot replace the old viewer locator. Other media reading-state and across-
relaunch item position qualification remain open.

A binding-only Record document revision preserves exact-copy metadata only when
explicit references accompany byte-identical text and separate is false. Its new
submission and draft still use normal lineage/receipts. Free-text changes and
separate copies retain the existing span-removal behavior. Workbook.verify and
nearby edit/retry/stale checks pass with this exception.

Focused verification from final source:

- Rebuilt core suite: 129 passed, zero failed. Parser additions expose only display
  token boundaries; canonical selection/binding behavior remains under regression.
- Rebuilt document suite: 27 passed, zero failed. Nine added groups cover exact
  Unicode/NUL/CRLF labels and safe native routing; Source/file correction with
  original bytes, other occurrences, retries and stale refusal; binding-only exact
  copy proof followed by prose-edit invalidation; reading geometry; actual PDFKit
  same-file page changes and invalid locators; a real offscreen SwiftUI/AppKit clip
  view restore/manual-scroll observation; stale/cancelled/wrong-origin reads; and
  real 25-origin bounded incoming pages with failed-next preservation and scope races.
  The executable now refuses process exit before its final result. These checks
  exercise native objects but are not a visible user journey or VoiceOver pass.
- Rebuilt sevra-preview-checks passes. It checks the new English/Spanish exact shell
  commands, busy submission, and nearby negated/long-request counterexamples within
  existing preview, workspace, conversation and history ownership checks.
- Native app, CLI and extraction helper build/package successfully. Packaged body
  reference journey: 24 checks, 51 calls, max process time 0.3048 seconds. Packaged
  extracted-reference journey: 26 checks, 83 calls, max 0.3884 seconds. These include
  startup and are not model throughput or large-graph latency claims.
- Native package/resource checks pass with app/CLI build-tree reads denied, 1888
  kernels, unchanged engine and grammar hashes, no baseline/Python linkage, missing
  model guidance and failed-run preservation, ten missing and one altered resource
  refused, and strict valid signature. Strict formatting of all 15 changed Swift
  files passes; repository Markdown links and full db.md validation pass.

Preserved failures: initial document compile attempts had argument-order and
actor-await fixture errors. Two document runs exited zero after 23 groups without
reaching the final asynchronous checks. A subsequent exit sentinel correctly
refused that incomplete run. Reference checks now run before fixture-window close
lifecycle tests and the full 27-group final result is required. A PDF fixture used
an NSImage without pixel data and raised an Objective-C exception; the fixture now
writes a real three-page PDF. The first full native package build required explicit
main-actor isolation for PDF navigation; its next build had a selection callback
isolation warning. Both are fixed and the final app build has no warnings. Failed
logs remain in the immutable receipt; earlier receipts remain unchanged.

The Mac UI tool again reports locked/automatic unlock paused after the owner's
unlocked reply. No duplicate unlock question was sent. Saved-copy navigation,
inline keyboard activation, actual VoiceOver, narrow layout, new spoken commands
and full LJ01-LJ10 remain unqualified. Scoped local-agent reference traversal/read
enforcement, general linking/span authoring, embedded file hyperlinks and measured
retrieval-value/large-graph comparisons are next. Conversation-origin exact copies,
semantic inventory identity, context/compaction, J11, wider voice/accessibility,
memory/hardware, fresh-install and release gates remain open. The full application
goal is active. No model cohort, full installer/release or hosted CI was rerun.

See [[records/specs/references-and-relationships]],
[[records/specs/document-composition]], [[records/reviews/design-passes]] and
[[records/operations/build-and-run]].

Immutable receipt: [native reference reader](../../../integration/evidence/2026-10-28-native-reference-reader.json.gz), 15,661 bytes, SHA-256
`87a6ef1a2769f36f1fa0c9b7206c829f8f5f325032a8bb0ee55ad82f98d11b29`. It binds final source/product hashes, failed and passing diagnostics,
package/CLI evidence and explicit limits. Earlier receipts remain byte-identical.


## Scoped local-agent reference checkpoint, October 28

Continues 5319ca7. Schema 7 and the pinned native engine are unchanged. The shared
read-only references tool performs one bounded 12-result incoming/outgoing hop,
with body/extracted scope, current/history and exact/logical identity, classification
filters, keyset continuation, cancellation and a three-second query deadline.
Requests and technical annotations are excluded before pages. Agent FTS and
lineage use that business-evidence boundary; direct item reads permit only business
items and this run's immutable request Source. Earlier messages use scoped history.
Owner search/reference APIs retain their existing inspection capabilities.

Business reads also expose their first saved outgoing page in read.references
from the same read snapshot. This is canonical destination metadata, separate
from the unchanged original text/chunks and exact-copy passages. Raw internal
routes in read/tool_result text do not independently add target lookup choices;
structural destinations and independent discovery do. Explicit current-user
routes and earlier conversation keep their own semantics. Neither discovery path
admits destination citations. Exact originals still require reading, and historical
business citations require inspection of the current head. A concurrent private
request head cannot disclose metadata or widen the live submission ceiling.
No new model binding mutation, automatic recursive fanout or external IO was added.

Focused verification:

- Rebuilt core suite: 132 passed, zero failed, including filtered pages/cursors,
  strict arguments, cancellation, owner search compatibility, direct request and
  annotation refusal, lineage filtering and a private superseding request head.
- Actual shared agent checks pass, including a real mention cycle, corrected
  extracted pin, nested metadata citation refusal, historical/current inspection,
  25-origin 12/12/1 incoming pages across new receipts, private branch read/history
  refusal and the concurrent immutable-request case. Lookup tests cover direct and
  JSON-escaped raw/foreign routes, intact evidence bytes, current-user links and
  independent plain-ID/history lookup.
- Python tokenizer-only fixture generation records 33 tools, 39 cases and 329
  reference masks. Native checks match them exactly, alongside the unchanged 105
  lower-level upstream mask requests and reasoning on/off dynamic choices. Final
  grammar runner logs 45 passing groups. Python is not part of app inference.
- Final real Qwen3.6-35B-A3B/DFlash2 native local-pack probe, 32K/bounded512 and
  configured 12 GiB: corrected pin/current edition succeeds in six steps and
  66.3689 seconds, with one opaque-ID finish correction. It reads both editions,
  answers weekdays versus weekends, leaves the unrelated pending draft unchanged
  and preserves the corrected pin after portable reopening. The private-request
  case succeeds in eight steps and 67.6520 seconds, discloses no hidden title or
  content, explains unavailable access and preserves business items. Both workbooks
  verify/export/reopen and the model unloads. The observer supplies no next action,
  argument, answer or hidden fixture identity to inference. Positive traversal uses
  read.references; paged explicit references has deterministic/grammar evidence,
  not a passing varied real-model pagination cohort.
- Rebuilt document checks: 27 passed, zero failed. Rebuilt preview checks: ten
  passing groups. Native app/CLI/helper package builds and resource checks pass;
  installed reads work with the build tree denied, 1888 kernels verify, ten missing
  and one altered resource refuse, missing-model guidance preserves a failed run,
  and the app signature verifies strictly. Engine/grammar hashes remain pinned.
- Packaged owner CLI journeys: 24 body checks/51 calls and 26 extracted checks/83
  calls. Maximum observed process times are 0.4959 and 0.4958 seconds, including
  startup. These are not large-graph or model performance claims. All 16 changed
  Swift files pass strict formatting. Store and link checks close this checkpoint.

Preserved failures: the first native run followed the raw stale URI and answered
holidays for both editions; its private case hit the twelve-step limit. Adding
canonical metadata alone still answered from the wrong raw target. The final
lookup-choice fix addresses that observed path without rewriting the original.
The first scripted traversal omitted the pre-existing current-head refresh; the
fixture now reads it instead of weakening that rule. Scope fixtures first expected
error codes absent from localized tool replies; one later fixture expected direct
read refusal after route-choice validation had already blocked the lookup. Its
explicit plain UUID now exercises the later scope gate separately. One core
fixture attempted an invalid kind change across a version; it now uses request
versions. An initial build used a nonexistent product name; the actual sevra-checks
product was then built and run. A strict-format end-of-line comment was corrected.
These diagnostics and both material native failures remain in the receipt. Initial
failed native executable/source hashes were not captured before replacement;
final native-run identity and final source/product hashes are retained separately.

The final two native jobs are small synthetic observations. The negative answer
still makes unnecessary inspections and both jobs take about a minute. They do not
qualify general reliability, latency, throughput, graph-scale memory or engine
adoption. No performance cohort, fresh installer, release or hosted CI was rerun.
The UI tool still reported the Mac locked after the owner's latest unlocked reply;
no duplicate unlock question or visible-pass claim was made.

Next: finish general text/voice linking and arbitrary span authoring; visible saved
link/copied-passage navigation, Back, keyboard, VoiceOver and narrow layout; embedded
file hyperlinks; then the preregistered lexical-only/reference-assisted useful and
misleading link comparison under LJ10. LJ06/LJ09 remain partially evidenced, not
closed. Conversation-origin exact copies, semantic inventory occurrence identity,
production context/compaction, J11, broader dictation/transcription/media, whole-app
memory/hardware, fresh installation, main integration and release gates remain
open. The overall application goal stays active.

See [[records/specs/references-and-relationships]], [[records/specs/search]],
[[records/specs/intelligence]], [[records/reviews/design-passes]] and
[[records/operations/build-and-run]].


Immutable receipt: [scoped agent references](../../../integration/evidence/2026-10-28-agent-reference-traversal.json.gz), 300,566 bytes, SHA-256
`312f7ae5b00cfe411294f526906a150529491517a284b42d50ecfbaa2ba0ca96`.
It retains 48 diagnostic logs, both material native failures and final complete
responses, the final native-run identity, final source/product hashes and all
96 unchanged prior evidence hashes. Receipt validation precedes this link; the
final store/link gates are rerun after attaching it.


## Visible reference usability and keyboard repair, October 28

Continues 518e92f after the owner reported ready. The native UI tool can now access
the unlocked preview. This checkpoint changes only the native UI; schema 7,
shared tools/core, model protocol, engine and grammar remain unchanged. Earlier
Mac-lock observations remain historical evidence, not the current blocker.

Actual UI checks exposed missing keyboard selection in the link list and unreliable
activation of synthesized attributed-text accessibility links. The final reader
keeps selectable visual text and supplies ordinary accessibility link controls over
the same saved occurrences. A scoped selectable list opens the selected outgoing
link or incoming mention with Return. Workbook menu actions and Command+Shift+L
open links for the focused workbook/current item. Command+Option+E and named
controls open correction for the selected editable occurrence. Stale absent
selections cannot activate. These additions do not create model evidence or change
business acceptance.

Destination search hides results/cursors from other queries, clears selection on
query changes and refuses selection of an invisible result. Down selects an exact
visible result, Return saves only the explicit selection, and empty Return makes
no choice. Initial focus is provided by a small AppKit field attached to its own
sheet window. Its delegate is detached on teardown and a delayed focus request
checks that the field still belongs to that window. No global input/settings change
or extra permission was needed.

Agent-operated native observations use only copied synthetic workbooks:

- Readable body links open through their actual native accessibility control. The
  corrected extracted Conditions pin opens the weekdays original rather than the
  stale raw holidays URI. Open newer version opens weekends; Command+[ returns
  through the earlier edition and file. Final source repeats that route.
- Typed Show links and Where is this mentioned? open the correct shell views without
  inference. A 25-origin fixture plus one historical file pin produces 20/6 incoming
  pages; Previous restores page 1. Exact-current scope produces 20/5, excluding the
  historical pin. Keyboard selection/Return opens the selected incoming origin.
  These counts precede the later two intentional link corrections.
- The final keyboard correction path starts with Command+Shift+L, Down,
  Command+Option+E, automatic search focus, typing, Down and Return. The final field
  also tolerates empty Return before typing. Source corrections retain original
  labels/body bytes, publish the chosen live Intake overview destination and open
  that saved target. CLI checks verify both corrected Sources, unchanged asset
  hashes and pending Record, exact portable binding snapshots and three intact
  workbooks (reference, restored and copy). A prior correction passed with a pointer
  click to focus search; it did not qualify initial focus.
- Copied passages expands in the draft, Open original passage 1 opens the exact
  Unicode/CRLF text original, and Command+[ returns to the same draft. Final source
  repeats the interaction. Business items compare exactly as decoded records
  with the untouched fixture. The composed draft and disclosure fit the 820-point
  minimum-width window with ordinary vertical scrolling. No horizontal clipping of
  the inspected controls/prose was observed. Reading-offset restoration for long
  text and PDF pages retains earlier offscreen evidence, not a new visible pass.

Focused verification and retained failures are attached in the immutable receipt
below. Document suite: 27 pass/0 fail. Preview suite: ten passing groups. Search UI
suite: its stale/clear/cancel/page/Back/retry group passes. Native app/CLI/helper
build and strict changed-Swift formatting pass. Package/resource checks pass with
build-tree access denied, 1888 kernels, no baseline symbols, missing-model guidance
and failed-run preservation, ten missing and one altered resource refused, and
strict signature. There are no shared model/schema changes, so unchanged core and
native grammar/model evidence is reused from the preceding checkpoint rather than
claiming a new inference cohort. Full store and repository links close this change.

Preserved failed UI attempts: initial list Down/Return did not select/open;
accessibility actions/grouping alone left merged text or an ineffective synthesized
link press; a selected-text secondary action worked but was insufficient. An
explicit accessibility representation fixes the final control. SwiftUI task focus
and later defaultFocus still left the new destination sheet unfocused; the AppKit
field's final attach focus passes with no pointer click. All development builds
succeeded; their logs are retained. Earlier intermediate source/binary bytes were
not captured before replacement, so final hashes bind final qualification only.

The pass also reveals technical annotation Sources cluttering Recent work and
owner destination search. Correct that normal business-view query boundary next
without deleting evidence or removing explicit owner inspection. General text/voice
linking and arbitrary span selection remain planned in the reference spec. Spoken
VoiceOver, new spoken shell commands, wider formats/embedded hyperlinks, LJ10
retrieval comparisons, conversation-origin copies, semantic event identity,
production context/compaction, J11, whole-app memory/hardware, fresh installation,
main integration and release remain open. No whole-app completion, performance,
engine-adoption, hosted CI or release claim is made. The application goal is not
complete.

See [[records/specs/references-and-relationships]],
[[records/specs/document-composition]], [[records/operations/build-and-run]] and
[[records/reviews/design-passes]].



Immutable receipt: [native reference usability](../../../integration/evidence/2026-10-28-native-reference-usability.json.gz),
14,828 bytes, SHA-256 `24afa76d25133eb9dcd2fe8cb447fac897c420e4cf0707efe971a3f4834449df`. It binds final native source/products,
21 diagnostics and all 97 unchanged prior evidence files. It retains summarized
agent-operated native observations, synthetic final invariants, failed UI attempts
and explicit limits. No new raw AX/screenshot archive is claimed. Store/link checks
are rerun after attaching this receipt.


## Contextual import and Excel continuity adopted, October 28

Received owner-confirmed requirements through the authorized side-conversation
relay. Preserved them in
[[sources/notes/2026/10/contextual-import-and-excel-continuity]] and reconciled
product, search, storage, intelligence and reading order with
[[records/specs/contextual-import]]. No imported file determines its own role.
One capability must serve both start-from-existing-information and ongoing intake;
voice/text remain central, with discoverable native entries, drag/drop and supported
range paste. Illustrative labels are not final owner-selected copy.

Inspected current app/core/CLI before assessing delivery: SpaceView has Home Add
files, WorkbookView has a persistent plus menu/file drop, Workbook menu and exact
composer commands reach importPanel/importFiles. Welcome has create/open/example
only. WorkspaceState.importFiles and CLI import choose automatic new-table conversion
by CSV/TSV/XLSX suffix. CSV assumes a header; XLSX preserves cached rows, original
row numbers and formula text as worksheet evidence, not functioning formulas,
cross-sheet dependencies, native table definitions, named ranges or useful styles.
Current table paste is bounded cell editing; it is not general range intake.
The local calculator's column formulas and single-dataset A1 reads do not repair
these continuity gaps. No new importer capability was implemented in this pass.

The new I01-I12 contract and IJ01-IJ10 acceptance cover startup and ongoing inputs,
all contextual roles, ambiguous target/mode/mapping, preserved coordinates/formulas,
cached versus recalculated values, advanced/legacy limits, safe retries and honest
model completion. Microsoft primary format documentation confirms formula and
cached-value separation; engineering choices and support scope are our decisions.
Original file assets remain outside SQLite inside the workbook unless explicitly
linked. This does not change existing Source/Record or business-effect acceptance.

Next implementation sequence: finish the saved-reference technical-noise/menu
follow-up below, then separate shared capture/inspection from conversion and add
persisted role/result state. Then connect startup/ongoing native
entries and CSV roles, reviewed updates and range paste, bounded Excel structure/
dependency translation, and finally agent/CLI/skill equivalence and visible native
qualification. Do not add a cosmetic Start from file control over the unconditional
converter and call that complete. Reuse unchanged checks; qualify each concrete
boundary and a nearby counterexample. All expanded intake phases remain pending;
existing preserved import evidence proves only its original narrower checks.

The unchanged engine and broad release/whole-app gates remain open. The app goal
is not complete. This checkpoint changes specifications and work ordering only for
intake; the concurrent native link usability repair is described separately above.


## Technical discovery and link-menu follow-up, October 28

Continues 1aa8372. Ordinary search and Home now filter annotation Sources before
limits, alongside their existing request/row exclusions as appropriate. Default
lexical and filename queries cannot fill destination results with parser events;
explicit owner kind filtering/items remain available. Agent businessOnly already
excluded annotations/requests and retains that restriction even with explicit kind.
No Source, binding, row, acceptance, lineage, asset or schema is rewritten.

Two meaningful core regressions failed against the prior implementation: newer
technical Sources crowded Home's four-entry catalog, and technical matches occupied
ordinary search. After the query changes, all 133 core checks pass. The focused
search case checks twelve business documents against forty annotations and a
request, full five/five/two keyset pages, filename-only matches, explicit owner
annotation/request inspection, agent restriction and unchanged revision/integrity.

A rebuilt actual native Home shows business documents instead of Reference choices
or parse events. Ordinary Reference choices search returns no result, while choosing
Annotation in Kind returns the preserved entries. The same visible replay exposed
a separate menu failure: after Home -> Mention 21, Workbook link actions stayed
disabled and Command+Shift+L did nothing. The focused value names a workspace but
does not observe its changing viewedItemVersion. ReferenceCommandContent now uses
ObservedObject over the focused workspace, like ConversationCommandContent. This
follow-up preserves the earlier receipt and the newly failed navigation path.

Final native replay passes on a new workbook window: Home commands disabled ->
open Mention 21 -> menu commands enabled -> Command+Shift+L opens the scoped list ->
Down and Command+Option+E open the focused picker. Reference choices returns no
technical destination; changing the query to Intake overview returns the valid
business item. Cancel changes nothing; Command+[ returns Home and the menu disables
again. This final native field/menu interaction required no model or permissions.
The pre-menu-fix build already demonstrated ordinary Reference choices search has
no result, while Kind=Annotation shows the four matching preserved entries; the
shared query implementation is unchanged between those two native builds.

Packaged CLI checks confirm zero default technical hits, a valid business hit and
all 31 annotations retained. All 51 SQLite tables compare exactly against the copied
original after the UI checks, along with every asset hash and all 62 current CLI
items. Integrity remains ok. No table, Source, binding, effect, operation or message
was changed by this read-only/cancelled UI journey. Strict six-file Swift lint,
final app/CLI/helper build and strict native signature pass. The original focused
package/Document/Preview/SearchUI evidence is reused because those implementations
and resource boundaries did not change. New model/grammar cohorts or search-scale
benchmarks were not run or claimed for this query/menu correction.

Expanded contextual intake phases are still pending and remain next after this
focused follow-up. Broader accessibility, model/engine adoption, whole-app and
release gates stay open. The immutable follow-up receipt is attached below.


Immutable receipt: [reference catalog and menu](../../../integration/evidence/2026-10-28-reference-catalog-and-menu.json.gz),
14,149 bytes, SHA-256 `60b42f6cb4a5df816f35dda43997639a4de2bae38dfee13ef370925765c3c0e9`. It binds the final six Swift
source/test files, app/CLI products, nine diagnostic logs, synthetic invariants and
all 98 unchanged prior evidence files. Retained failures include the two core
regressions and the actual disabled-menu navigation. No intermediate binary hash
or raw AX/screenshot archive is invented. Store/link gates run again after this link.


## Customizable Home/application-engine roadmap registered, October 28

Integrated the completed owner-authorized documentation pass from the parallel
conversation without replacing the in-flight native discovery work. Authority is
[[sources/notes/2026/10/native-app-engine-direction]]. Product P21-P24 and reading
order now link [[records/specs/native-app-engine]], which retains code inspection,
primary research, four adversarial passes, 26 requirements and 14 acceptance
journeys. These are documentation/design findings, not new runtime test evidence.

The adopted direction makes each workbook the user's editable native application:
Home/spaces, forms, reusable typed calculations/actions, saved workflows and local
schedule/event/condition/folder automations. Preserve the two-pane conversation,
Sources/Records, evidence, reversible versioned edits and asset ownership. The
signed core, permission checks and database invariants do not silently self-modify.
A saved definition cannot authorize its own effects. Imported/restored applications
remain inert until authorized, and app-closed/sleep behavior must be truthful.

Central stage registry, all open:

| Stage | Scheduled scope | Status |
| --- | --- | --- |
| E0 | Versioned definitions, parameters/bindings/action contracts, reusable command inventory and current-format schema/fixture foundations under [[records/specs/distribution]]. No old-development compatibility gate. | Open; proposed engineering design. |
| E1 | Version-safe Home/existing-space edits, composition of default sections, history/restore/Undo across native/AI/CLI paths. | Open, EJ01-EJ03. |
| E2 | Shared typed action registry, forms/parameters, reusable queries/functions/rules and discoverable dependencies. | Open, EJ04-EJ05. |
| E3 | Manual durable workflows with pinned inputs, AI steps, approval, cancellation, recovery and guarded effects. | Open, EJ06-EJ08. |
| E4 | In-app schedules, committed-event/condition triggers, occurrence/catch-up semantics and activity. | Open, EJ09-EJ10. |
| E5 | Folder reconciliation, explicitly enabled per-user helper, cross-process resource coordination and real OS lifecycle qualification. | Open, EJ11-EJ12. |
| E6 | Portable applications/templates and optional qualified adapters; broader components justified by completed jobs. | Open, EJ13-EJ14. Executable extensions require their separate isolation gate. |

Next scheduled implementation remains [[records/specs/contextual-import]] phase 1:
separate capture/inspection from conversion and persist the intended role/result,
then deliver both native entry points and contextual CSV roles before claiming
continuity. Align reusable action/definition contracts with E0/E2 as concrete needs
arise; do not require a completed scheduler or background helper to fix intake or
ship the first useful manual job. E1 can build on existing spaces, while ordinary
working-table/formula correctness and inventory identity remain prerequisite
boundaries for reliable composed business workflows. Existing engine-adoption,
context, hardware, accessibility and release gates are not closed or silently
removed by this roadmap. Whole-app completion remains unqualified.

## Development compatibility decision, October 28
The owner removed backward-compatibility support and its development work before
the first actual production-ready, signed/notarized 1.0 release. Tests, previews,
prereleases, tags and notarized test artifacts do not activate support. Production
1.0 is the first baseline; earlier development schemas/interfaces need not migrate
into it. Record that baseline at release and qualify subsequent supported upgrades.

The distribution spec owns the full policy. Storage, generated-application E0,
contextual import, references, conversation context, the central stage registry,
knowledge map, README and agent bootstrap apply it. Fresh fixtures and same-format
history/reopen/export remain required. Historical migration receipts are preserved.
No executable/migration path or prior workbook was changed in this documentation
pass. The main implementation session owns any subsequent fixture reset or removal
of obsolete code. Excel/CSV interoperability and Slotstream remain separate.

Source: [[sources/notes/2026/10/pre-1-production-compatibility-policy]].

Documentation verification: dbmd validate --all db --json passed with zero errors
and warnings; python3 scripts/check_links.py and scoped git diff --check passed.
This pass changed policy/projections only and did not run model inference, delete
workbooks, modify executable code or qualify a production release.


## Durable contextual intake and native entries, October 28

Continues the prior intake plan and applies the production-1.0 compatibility
policy recorded in b86e49f. Shared capture, role/result persistence and a focused
native entry/role slice are now implemented; the expanded app goal is not complete.

The same saved original can be reference material, analysis input or explicitly
converted saved values. A bare file is captured/indexed and awaits intent rather
than creating tables by suffix. Durable request/role receipts distinguish source
capture, indexing coverage, bounded structured inspection and actual dataset IDs.
A retry returns the original capture after the input disappears; changed request
arguments refuse the reused token. Capture/registration interruption is recovered
before guessing any role. Reference and analysis keep permanent tables unchanged;
analysis input readiness is not an analysis result. Explicit CSV/TSV conversion
still uses first-row headings; XLSX conversion is saved values, retained formula
evidence and declared uninspected advanced features, with no live calculation.
Failure/cancellation retains originals and any committed table identities/batches.
Ready jobs do not repeat conversion. Late native callbacks remain workbook/window
owned. Saved-file reuse creates another use without copying its bytes again.

Welcome now offers Start from files alongside Create blank; choosing a file then
a new workbook destination enters the shared pipeline. A named Add files control
is always in the open-workbook header. Native role choices include Decide later;
Home keeps unresolved/failed uses visible. Saved files expose Use saved file.
Picker/drop reuse the pipeline. A bounded explicit values-only TSV clipboard
entry exists, but its actual visible clipboard lifecycle and richer formats remain
unqualified. A failed conversion refreshes the sheet from the durable role before
retry, preventing an already-committed choice from causing a false role error.
The native app still has central text/voice, but general natural-language role and
update handling is not claimed by this implementation.

Schema 8 is one canonical initial development schema. Removed automatic legacy
migration paths and the new v7-to-v8 migration, in accordance with owner policy.
Old/future formats are refused without changing their database bytes, never reset
on open. Current-format canonical-schema/FK/identity validation, history, lineage,
Undo and portable reopening remain. Existing old fixture files and receipts stay
preserved as historical evidence. The CLI now emits {source,intake} for import;
intake-use, intake-from-source, intake-resume and intake-status expose scoped
roles/results. resume-intake preserves a prior explicit table-conversion intent
or registers an unresolved use, including ZIP members. It never silently turns a
reference into a table. The repo skill and affected integration scripts consume
the current contract; no development-result compatibility aliases were added.

Verification on the final current-format source:

- bash scripts/check.sh passes, including 19 extraction groups, 134 core groups,
  reference CLI journeys, nine new contextual CLI checks, document/preview/table/
  search/voice/product/Splash/text/grammar/fixture/diagnostic checks, link gate and
  zero-warning store validation. Core total changed because unsupported-format
  byte-preserving refusal checks replace obsolete migration-success gates. Current
  history, integrity, transaction and portability checks remain.
- bash scripts/build_native.sh builds/packages app, CLI and isolated helper with
  the unchanged native engine. codesign --verify --deep --strict passes.
- python3 scripts/check_contextual_intake.py --cli output/native/bin/sevra: nine
  checks pass, including absent-input retry, exact intent, lexical identifiers,
  idempotent conversion, explicit XLSX saved-value limits and portable roles.
- python3 scripts/check_concurrency.py --cli output/native/bin/sevra: 30 real
  writers, coherent export, duplicate/retry/stale-write and inventory checks pass.
- python3 scripts/check_extraction_package.py --product output/native: both app
  and CLI helper layouts parse synthetic inputs with build-tree reads denied;
  packaged role-aware CSV/XLSX intake and original verification pass.
- Actual cua native preview: Start from CSV creates a workbook then asks for use;
  Decide later shows Home attention; Choose use/reference creates no table; reuse
  for analysis still creates no table; reuse for values opens two-row native grid
  with SKU 0012 and 0013 intact. Header Add files works from that grid; cancelling
  its picker preserves the grid; adding TSV as analysis leaves it unchanged.
  Clean quit/relaunch/recent-open retains sources, roles, messages and the table.
  Malformed CSV is retained, conversion fails honestly, Continue selected use
  retries the selected operation, and Decide later leaves a visible Home error
  without another table. Final CLI inspection confirms one working table and
  verifies the workbook. Screenshot inspected for the role sheet; no archived raw
  AX/screenshot evidence is claimed, and no new spoken/VoiceOver test was run.

Retained failures: the first broad pass found an old extraction script expecting
an unwrapped import result; updated it to explicit reference/values roles. Another
run was interrupted by changing its executing check.sh; the final stable script
was rerun fully. The new CLI XLSX fixture initially lacked a worksheet relationship
Type; corrected the fixture and retained its failing log. These intermediate runs
are not counted as final passes. Scope and hashes are retained in
[integration receipt](../../../integration/evidence/2026-10-28-contextual-intake.json.gz).

Next: reviewed table-update proposals with exact target/revision, explicit append/
replace/keyed merge, mappings/conflicts and idempotent undoable publication. Then
Excel feature inventory/coordinate mappings and a bounded native dependency subset,
full clipboard/startup/late-callback journeys, and current-request model/voice
intake tools with authority and truthful-completion checks. Fresh disposable
current-format fixtures must be frozen before new actual-model/performance cohorts;
old development archives are not compatibility prerequisites. E0/E2 action and
versioned-definition work proceeds as these concrete operations require it.
Customizable Home/forms/workflows/automations, broad AI/context/hardware/fresh-install/
accessibility/adoption/main-integration/release gates remain open. No throughput,
engine adoption, full Excel replacement or whole-app completion is asserted.
Receipt: 48,385 bytes, SHA-256 46f24010a54cad6afed1f7966e732998fd40a4a46ed19fe9d92754991acc91a0; binds all 99 prior evidence files byte-for-byte and retains 17 diagnostic logs, final source/product hashes, current-format automated checks and scoped native observations.

## Persistence readiness adopted, October 28, 2026

Owner authority: [[sources/notes/2026/10/persistence-readiness-requirement]].
The design conversation explicitly narrowed the work to persistence readiness;
cloud syncing and a new semantic resolver are not being implemented. The canonical
contract is [[records/specs/persistence-readiness]], linked into product, storage,
intelligence, contextual intake, search, conversation history, engine sequencing
and distribution. Bootstrap/readme pointers expose the scope on fresh sessions.

Assessment baseline: 63cd642, with the active table-update slice still in progress.
The source/version/asset model, shared transactions and retry receipts are reusable.
Operation-only reconstruction is incomplete, causal bases need explicit retention,
and automated decisions must not be attributed to a human. The mutation inventory
and FJ01-FJ06 evidence are implementation work, not documentation completion.
This design update changes no workbook data, application code or runtime behavior.

## Reviewed CSV/TSV table updates, October 28

Completed the next coherent intake slice on top of 63cd642 and the owner design
handoff in 21cf28f. The new persistence-readiness contract is retained, with FJ
reconstruction/attribution gates still open. No workflow/sync scope is added.

Core and native review support explicit append, full replacement and keyed merge.
The same bounded verified CSV/TSV parser provides header records, exact headings
and sample values before mapping. Target/method are initially unset. Every input
position is mapped once or explicitly ignored; every stored target column must
be mapped exactly once. Keys are explicit and lexical. Empty or duplicate keys
in either input or target refuse merge. Append retains duplicates and reports
them. New rows require a meaning and scenario; matched rows preserve their prior
meaning/scenario. Calculated columns are retained. Original bytes are unchanged.
Bounds are 1,000 incoming rows, 10,000 target rows, 8 MB mapped input and 16 MB target
content. Partial-column and XLSX update support remain open.

The typed preview binds exact table columns, stable membership/current row heads,
fingerprint and workbook revision, plus actual counts, duplicate disclosures and
at most 20 before/after examples with 1-based parsed source-record locators.
Creating a draft requires that preview. A selected update intake is completed in
the same transaction with the draft ID, retaining its indexing report. This is
proposal readiness, not application. Generic add/propose_record cannot forge a
table-intake-update. Acceptance applies the saved plan after a fresh target check,
without reading or parsing the original. Changed rows retain logical identity;
replacement keeps removed rows as rejected history. New and changed row lineage
includes the exact source, proposal, acceptance decision and source record.

Checked Undo/redo uses compensating versions and before/after stable membership,
preserving values, identities, order, meaning and scenario. It refuses changes to
any affected row, including removed rows, or the post-state fingerprint. Atomic
rollback and cancellation retain the prior working state. Acceptance/Undo tokens
are cancellation-aware and return their original receipt on exact retry. Proposal
retry precedes target/parser access, including after a linked original disappears.
No inventory or financial effect is posted by a working-table value update.

The CLI now exposes table-update-inspect, table-update-preview and
table-update-propose. Its options reject unknown fields and incorrectly typed
publication fields. Existing accept and undo provide stable retry tokens. The
repo-owned Sevra skill documents these commands, bounds and user authority, and
validates successfully. PyYAML used by the skill validator is isolated in an ignored
build venv; it adds no product dependency. Native intake and saved File actions
open the workspace review. A draft has visible diff/review controls. Applied,
undone and withdrawn states explain that the preview describes original changes;
Undo becomes Redo after a checked reversal. Home uses a readable Table update label.
Request fencing rejects obsolete source/preview/publication callbacks and reuses
an exact publication token after a lost result. Mapping-form drafts themselves are
not persisted across navigation/relaunch; this remains an intake UX gap.

Canonical development schema is 9, adding update/awaiting_update constraints.
No development migration was added. Old/future workbooks remain preserved and
refused by the matching-version gate; the native journey used a fresh synthetic
schema-9 workbook. Historical evidence is unchanged.

Verification:

- Stable bash scripts/check.sh passes: 19 extraction groups, 144 core groups,
  nine existing contextual CLI checks, 30 new table-update CLI checks and the
  reference/document/preview/table/search/voice/product/Splash/text/grammar and
  diagnostic fixtures, plus link and zero-warning store gates. The ten new core
  groups cover preview/nonpublication, duplicates/missing keys/mapping, all three
  apply/Undo/redo modes, stale states, injected write rollback, pre-cancellation,
  missing linked-original retry, durable update jobs, calculated columns, exact
  source locators and two-handle concurrent acceptance.
- Final focused native table checks pass after equivalent for-loop lint repairs,
  including obsolete success/error rejection, changed-mapping preview invalidation,
  closed-review callback refusal and exact-token retry after a committed lost reply.
- Final polished native app, CLI and helper package; strict deep codesign passes.
  Packaged CLI passes the same 30 update checks. Thirty real writer processes,
  coherent export, retry/stale and inventory invariants pass. Both packaged helper
  layouts pass with build-tree reads denied, including current-format CSV/XLSX
  role intake and original verification. Changed Swift strict lint and skill
  validation pass. No inference implementation or engine pin changed.
- Actual cua native synthetic journey: Home Choose use -> Update a working table;
  initially unset target/method -> explicit Parts table, key/mapping and estimate /
  forecast choices -> diff of one added/changed/unchanged. CLI confirms preview
  leaves the two original rows untouched. Native draft -> Accept gives quantities
  7/5/2 and lexical SKUs; new row is estimate/forecast while matching rows stay
  actual. Undo restores exact original logical identities/order/values 4/5, shown
  in the native grid and inspected screenshot. Clean relaunch retains roles,
  history/proposal and visible Redo. Redo reapplies the values with correct receipt.
  A separate synthetic CLI edit to 11 then causes native Undo to display the stale
  refusal; CLI confirms 11/5/2 remains intact and workbook verification passes.
  The last UI-only polish changes Home's label to Table update; final build and
  visible relaunch check pass. Raw AX/screenshots are not archived.

Retained failures: the first update-job check found the old schema role constraint;
advanced canonical schema to 9 and reran with fresh fixtures. The first CLI journey
compared immutable versions across redo; corrected the test to compare the exact
post-redo state while retaining semantic identity/value checks. The skill validator
initially lacked PyYAML; isolated dependency installation resolves it. Strict lint
found two forEach gates; equivalent loops pass lint and focused tests. Earlier
failures are diagnostic evidence, not final passes.

Immutable receipt: [reviewed table updates](../../../integration/evidence/2026-10-28-reviewed-table-updates.json.gz),
26,596 bytes, SHA-256 10d371e5e5491f05a426e18708f8d70bcc1428e8f56bee334460a1886d2e261e.
It binds final source/products, 14 diagnostic logs, synthetic native state and all
100 prior evidence files unchanged. The full stable check precedes the final
Home-only copy polish and equivalent test-loop lint repairs; the final native and
focused table checks qualify those small follow-ups. No new actual model/voice
update cohort, broad accessibility, hardware/install, throughput or release proof.

Next: audit every durable mutation family and implement the shared complete change
capture, causal/actor metadata and inert deterministic reconstruction required by
[[records/specs/persistence-readiness]]. This precedes new workflow/automation
persistence. Then continue Excel feature/coordinate/live-formula work, broader
clipboard/startup/late callbacks and current-request model/voice intake tools.
Customizable Home/actions/forms/workflows/automations, context/AI reliability,
native adoption, hardware, fresh installation, spoken accessibility, main-branch
integration and production release remain open. Whole-app completion is not claimed.

## October 28: complete local persistence foundation

Schema 10 adds complete typed committed changes atomically with existing state
and receipts. Public SQLite TEMP triggers capture all 37 classified ordinary
tables. Item/operation/workbook/writer/effect identities remain distinct; exact
predecessors, values, timestamps, inputs and actor/model/policy metadata survive.
Explicit native review is human; CLI/core defaults programmatic; model tools are
AI under their registered model/draft policy. AI decision attribution needs an
exact accepted current rule Source, which becomes decision lineage. No new
acceptance authority is added.

`commits` inspects small metadata while the existing `history` remains conversation
history. `reconstruct` creates a new current-format package, applies saved rows on
an inert connection, checks final authority/dependencies and rebuilds disposable
FTS. It never runs models, parsers, tools or effects. Linked access grants/paths
and worker claims are excluded. Pending and ambiguous outcomes remain inert.
Presentation uses a portable current checkpoint. Included historical bytes are
mandatory, hash checked and prepared/flushed before references publish.
`verify` now checks history hashes/causality/receipts from a coherent snapshot.

Final 150 core groups pass, including actor/rule, corruption, wrong base, rollback,
exact typed data, idempotent apply and closure tests. Final native app/CLI packaging
and strict signature pass. Packaged 10,000 rows: 34 changes, 12 writers, import
2.920 s, reconstruction 3.454 s, database 35,045,376 bytes; exact retry/export/reopen
and cancellation after a committed prefix pass. Separate 30-writer checks and
reconstruction of four preserved interruption fixtures pass. A real native
Accept/Undo and unsent-draft reconstruction/reopen journey passes. Worker package
isolation evidence is reused for unchanged extraction paths. Earlier broad suite
passes; final core/package checks cover the last exact-rule and verification edits.

The [immutable receipt](../../../integration/evidence/2026-10-28-persistence-foundation.json.gz)
is 30,925 bytes, SHA-256 `c82f6169bffdc2b60c62ea70918e7fe2edf9740da2b7534c4e89c9cffeb9e4da`;
all 101 earlier evidence files remain unchanged. Preliminary SDK hook, fixture and
CLI command collisions are retained as diagnostics; the final capture uses only
public SQLite APIs. Metadata limits: 64 MiB/250,000 changed rows per transaction,
full history retained without compaction. No universal scaling claim.

FJ01-FJ06 pass for current inventoried families. New workflow/action state extends
this foundation. Next implementation: E1 version-checked Home/space editing, then
E2 shared actions/forms/functions and E3 manual durable execution. Excel formulas,
local-model/voice intake, broad context/inventory qualification, VoiceOver/hardware,
engine adoption, install/notarization and final release gates remain open.

## Final form identity review, October 28

A draft key now hashes the structured space/component ID pair. Delimiter-containing
IDs cannot alias two components, and maximum-length legal IDs remain within the key
budget. Native view ownership also resets with the workbook interaction identity;
the window-owned scope retains the proper draft across Back and refuses to carry
one workbook's session into another. Focused native-session counterexamples pass,
along with the rebuilt native package paths/resources/signature checks, packaged CLI
action/race/portable/reconstruction probe and strict lint of 27 Swift files.

[form identity correction receipt](../../../integration/evidence/2026-10-28-form-draft-identity.json.gz): 11,074 bytes, SHA-256
`bdda49a349db48f6371cc83d077ddfbeee6d5715b71d2f63ffcf0a3c34ad7b3f`.
All 108 preceding receipt files remain byte-identical, including the earlier action/
form foundation receipt. That earlier receipt retains its original source/binary
hashes. Its broad core217/shared checks are reused; the small identity correction
has focused proof rather than a claimed broad rerun. A first lint invocation lacked
swift-format on PATH; the documented xcrun invocation passes. Visible native UI,
agent invocation, complete E2-E6 and release gates remain open.

## Native computation and publication qualification, October 28
Scoped E2 reusable calculation/query views, trusted snapshots, exact result publication, deterministic result search text and separated definition discovery are implemented and qualified in the [native computation receipt](../../../integration/evidence/2026-10-28-native-computation.json.gz). Existing110 evidence artifacts remain byte-identical to HEAD. New receipt:145,982bytes, SHA256 7f94d52b74a1f7db7ff9d132a4c86ee567cd781f5f2c09df0ba0373e260d0db0.

Commands/evidence: V32 bash scripts/check.sh passes. V34 core231/0 and V36 final agent checks pass, including a model-visible receipt consumer. V30 grammar57cases/492masks passes at8,176/8,192tokens. V5 computation cohort passes all four selected-model tasks with unchanged512reasoning/1,800output bounds. V37 release native build, packaged computation CLI, full native package Metal/resource/refusal/signature and strict29-file lint pass. V28 preview ownership/page/error/cancellation checks remain unchanged and pass. V29 isolated baseline install/update/CLI/skill/uninstall passes after rebuilding and correcting import-envelope assertions. V32 skill validation passes. Run final dbmd/link/diff gates before commit.

Retained failures: V1/V2 grammar optional ordering prevented arguments after definitionBinding; V3 missed named-definition discovery; V4 omitted response receiptID, leading to a guessed snapshot ID and false capability explanation. Shared selector ordering, separate catalog metadata and explicit verified receipt identity repair these boundaries. V5 reuses one calculation in two spaces, publishes an estimate draft, derives a report and distinguishes changed live from saved values. No throughput claim follows.

Native inspection caught an empty initial saved-result container, first-open empty sheet, stale feedback behind that sheet and internal empty arrays leaking through a scalar test. Stable loading, item-bound exact evaluation, owned inline failures and actual scalar cases fix them. V36 shows atomic stale refusal with entries retained, refreshed42 draft, live42/pinned36 and bounded query pages. V37 reopens clean42; acceptance preserves estimate meaning and all typed data. These are focused AX/keyboard/screenshot checks, not actual VoiceOver or full appearance/media qualification.

Integration PR CI at d0ef272 failed at its old import-response assertion after earlier checks passed. The script is fixed and locally qualified. Push this coherent checkpoint, refresh CI on its new head and inspect it. Continue remaining EJ04/EJ05 scale/voice/native reuse qualification, E3 manual durable workflows, E4-E6, contextual/Excel continuity and whole-release gates. The app and active goal remain incomplete.

## Hosted document-check lifecycle repair, October 28
CI run 40790418624 at abee6e0 passed core, extraction and search checks, then the document-check executable exited during the asynchronous native close check before reporting its final result. The atexit guard correctly failed the run. Subsequent jobs were skipped; this run does not qualify installation or release readiness.

The test executable now enters NSApplication.run from synchronous main and starts its async checks inside that owned AppKit lifecycle. The close test waits for explicit continuation and flush completion with bounded deadlines. Task.yield did not guarantee that either callback had completed. The product close guard and persisted document behavior are unchanged.

Two independent local processes passed all 27 document checks after the final change. Preserve the failed hosted output and local outputs in the [lifecycle receipt](../../../integration/evidence/2026-10-28-document-check-lifecycle.json.gz). A new exact-commit hosted run must qualify the runner fix. Manual workflows remain the next E3 implementation task; the whole app is unfinished.

## Manual workflow core, recovery and packaging, October 28
Development schema15 now includes exact workflow definitions and captured run, step, claim/attempt, approval and workflow-outbox state. Manual core/CLI execution supports deterministic function/query evaluation, registered receiving draft actions and exact review checkpoints, with typed mappings, persisted outputs, explicit process-local resume authority and final transaction lease fencing. No model, background worker or historical reconstruction can silently execute a step. Every action requires a review step.

Final core242/0 and focused11/0 checks pass. Independent debug, native and baseline packaged CLI cohorts pass. Actual child-process SIGKILL before action execution, inside prepared publication and after committed publication preserves atomic state and resumes without repeating completed effects. Reconstruction/portable copies retain exact history without session authority. Query outputs retain actual read revision and a bounded candidate population; partial queries refuse completion. Review polling consumes no repeated attempt. A 32-claim budget pauses for attention; explicit retry preserves all attempts and monotonic fencing generation.

The broad V9 shared suite passes before the final retry-budget/schema refinement; V10 final core, focused persistence/CLI/process-death, native package/resource/refusal/signature checks and isolated baseline install/update/uninstall pass after it. Strict Swift lint passes. Scope and exact source/build identities are retained in the [manual workflow receipt](../../../integration/evidence/2026-10-28-manual-workflows.json.gz). All112 earlier immutable artifacts remain unchanged.

Retained failures include the initial review test expecting only one lineage relation, fixed by verifying the canonical supersedes/accept-v1 edge plus attributed decision evidence. Hosted CI40791589647 on5de9a4a passes the document lifecycle correction and all stages through release build, then fails the obsolete history test that expected automatic version1 migration. The corrected CLI history probe creates700 messages through current trusted core APIs, tests eight concurrent openers, bounded history/search and offline export/reopen, and separately verifies unsupported old-format refusal without any file change. It passes locally. This changes test expectations to the adopted pre-1.0 contract; it adds no legacy migration. Preserve hosted failure diagnostics and qualify the next exact pushed commit in CI.

Full E3 is still open: native workflow activity/forms, agent authoring/invocation, explicit AI/import/document steps, broader typed graphs, general business outbox consumers and receiving journeys. E4-E6, E2 voice/scale journeys, contextual/Excel continuity, full accessibility/hardware and production engine/distribution gates remain open. Continue these after this coherent checkpoint; the application and active goal are unfinished.

## Native manual workflow Activity checkpoint, October 28
Native Activity now exposes bounded newest-first/filterable run pages and exact definition/start-request evidence, actor, typed inputs, saved step outputs, proposal/current-version links, attempts and lease deadlines. Continue explicitly executes at most16 steps and stops for review, attention or completion. Retry/Stop use the same captured core operations and preserve completed work. Inspection never authorizes execution. Cursor scope includes workbook/filter/page size/revision and refuses changed observations.

Core244/0, focused13/0, independent debug/native packaged CLI, stable-source release native build, resource/refusal/signature paths checks, strict7-file Swift lint and repo-owned skill validation pass. The new [Activity receipt](../../../integration/evidence/2026-10-28-native-workflow-activity.json.gz) preserves exact identities and all113 prior artifacts unchanged. The initial exhaustive-switch compiler findings and source-edited-during-build failure are retained; corrected stable-source build passes. Existing process-death and full native Metal/model-unavailable evidence apply to unchanged paths. The Mac is locked, so visible Activity, keyboard/VoiceOver, appearance/narrow layout and full receiving journey remain unqualified.

The workflow forms contract is now recorded before implementation: reuse saved native form input/identity, preview a typed plan without executing, create the run and receipt atomically, recover without a second run and keep imported copies inert. Continue form integration, agent workflow tools and explicit interpretation/import/document steps; full E3, E4-E6 and release gates remain unfinished. Hosted CI40794958919 on25930cf is still running at this checkpoint.

## Recoverable native workflow forms, October 28
Forms now bind either an action or a workflow with identical parameter signatures. Workflow preview is pure definition/input validation. Submission creates one queued run, exact form/workflow invocation lineage, typed inputs, steps, outbox and receipt atomically. The existing native draft/session recovers the stable receipt after interruption before its presentation checkpoint; copies and reconstruction remain inert. Native Start workflow deliberately continues the saved run under the same workbook/window owner. Open workflow remains available. Action-step forms cannot hide another workflow start.

Core247/0 and focused workflow16/0 checks pass. The complete native-preview ownership/session suite and existing scripted agent suite pass. Actual child-process SIGKILL passes five boundaries, including before and after form commit. Debug and packaged native CLI pass six cohorts, including cross-process exact retry, separate review and reconstruction. Release native app/CLI, paths-only resource/refusal/signature checks and strict formatting of18 changed Swift files pass. Full engine checks are reused from unchanged prior engine evidence. All114 prior artifacts remain byte-identical. See [workflow-form receipt](../../../integration/evidence/2026-10-28-workflow-forms.json.gz).

The V3 process-death probe stopped on an assertion that required an optional omitted lastReceipt field; the corrected V4 probe passes. The first lint command used unavailable swiftlint; the repository's xcrun swift-format check passes. Neither failure is hidden. No visible native/VoiceOver/appearance pass while the Mac is locked. E3 agent workflow authoring/invocation, explicit AI/import/document steps, richer graphs and general effect consumers remain next; E4-E6 and wider release gates remain open. The app and active goal are unfinished.

## Hosted baseline CLI path correction, October 28
Hosted run40794958919 qualifies the corrected history test: unsupported formats are refused byte-identically, eight concurrent openers pass,700 messages are paged, and offline export/reopen passes. It also passes isolated installation/update/uninstall and packaged document/receipt tests. Its next concurrency command fails before launch because that script defaults to output/native/bin/sevra, but this earlier stage has only built output/bin/sevra.

Commit140af04 explicitly selects the baseline CLI in that CI stage. The same exact command passes locally:30 concurrent writers, coherent exported snapshot, cross-process intake retry, idempotent write retry, stale-write refusal and preserved inventory. This is a CI wiring correction, not a product concurrency fix. Retain the hosted failure and inspect the next pushed revision; no whole-CI success is claimed from local scope.

## Conversation workflow authoring and queued starts, October 28
The local agent now discovers/authors exact manual workflows, makes their native form templates, inspects Activity and queues a requested run with typed inputs. Its active request/Source is revalidated inside the atomic write and retained as invocation lineage. A successful start terminates with host-owned saved-status text, explicitly saying no steps or drafts ran, and opens that run. Native Workflow Activity is also in the Workbook menu at Command-Shift-Y. Read-only and unrelated task handoffs refuse queued work.

Activity paging now uses a captured workflow-run clock instead of the whole workbook revision, fixing agent journal writes invalidating their own continuation. Thirteen-run tests use actual journal prepare/complete calls, unrelated writes, reconstructed continuations and a changed-run refusal. The response still reports the actual read revision.

Final core251/0, focused20/0 and the complete scripts/check.sh pass. Native release build, packaged CLI six cohorts, five actual process-death boundaries, installed-resource/refusal/signature paths checks, strict16-file formatting and repo skill validation pass. All115 prior artifacts remain byte-identical. The [agent workflow receipt](../../../integration/evidence/2026-10-28-agent-workflows.json.gz) retains source/final-binary identities, model results/history and all failed diagnostics.

The pinned native model completes authoring (11 calls,88.087 s), Home form creation (12 calls,87.871 s) and queueing (2 calls,18.913 s), with no execution/business Records. Independent saved-Home inspection confirms six unchanged original sections plus one form. The model run precedes the final family-clock correction; final automated/native checks cover that correction. The model-run binary digest was not captured before rebuilding, so final digests cannot identify its old runner. These are functional task times under development load, not throughput/performance claims.

Retained failures include invalid test API calls, compaction-floor overflow, two actual grammar prompt overflows and one Value array-index compile error. Redundant descriptions were shortened while retaining structural schema/host checks;60 actual grammars/511 masks pass at8179/8192. Hosted run40797267672 on798baac passes through native build, then repeats the baseline concurrency binary-path failure already fixed in140af04. Dispatch a new exact-commit run after pushing this checkpoint. No whole-CI success is claimed.

The Mac is still locked. Latest Activity/form visual, VoiceOver/appearance/narrow checks remain pending. Next implement explicit AI interpretation with saved inputs/results and asynchronous fenced publication, then import/document steps and complete receiving recovery. E3 richer graphs/general outbox consumers, E4-E6, Excel continuity, broader voice/accessibility/hardware and native production adoption remain open. The full app and active goal remain unfinished.

## Explicit native AI workflow interpretation, October 28
Development schema16 now supports explicit reusable interpretation definitions and exact interpret steps through the shared native model coordinator. It captures exact bounded evidence/model/schema/budget before inference, releases workbook locks during AI work, renews a bounded lease and fences late/cancelled results. Raw rejected envelopes remain inspectable diagnostics. Validated typed/cited results become draft Records atomically with lineage, checkpoint, receipt and outbox. Intermediate calculations preserve interpretation ancestry; mapped estimates/plans cannot change actual stock. Opening/reconstruction never invokes a model.

Final core256/0 and focused25/0 pass. The full V16 scripts/check.sh passes; final V17/V18 core/product lifecycle, nine actual SIGKILL boundaries, native release/package/refusal/signature, strict27-file format and skill checks cover subsequent raw-equality/normalization and display refinements. No final full broad rerun is claimed. All116 prior artifacts remain byte-identical; the [interpretation receipt](../../../integration/evidence/2026-10-28-workflow-interpretation.json.gz) retains source/binary identities, results, requests and failures.

The actual pinned native Qwen/DFlash2 runner handles a clear count and returns needs_input for a blank count; injected evidence instructions do not accept inventory. One earlier actual output contained malformed decimal }5}; the host refused it and retained its raw diagnostic. An overly restrictive unresolved-citation rule was corrected. Improved bounded decimal/date descriptions then pass both cases. Functional observations under development load are not performance claims.

The final native packaged CLI imports/extracts an actual synthetic text receipt, interprets count `5` (8.802 s model request), prepares an exact stock draft and waits at stock 20. Explicit synthetic human review changes stock to25. The next continuation completes with an intentionally absent model directory. Reconstruction is inert and preserves the completed run and balance; both integrity checks pass. The first qualification script used the wrong extraction JSON key and stopped before inference; corrected independent v2 passes with no app code change.

The unlocked Mac permits focused visible checks: completed values/draft warning/model/quote, source navigation, Command-Shift-Y, a fresh queued run staying inert until native Continue and the actual native count `5` result. Final build shows the missing quantity issue once. Earlier actual native Continue and final packaged CLI have separate captured runner identities. Full VoiceOver, narrow/light/dark and all media journeys are still unqualified.

Hosted CI40800549659 is green for previous commit4020c6b. Current interpretation changes need a new exact-commit CI dispatch after push. Next expose interpretation definitions in conversation authoring/discovery without widening grammar/prompt gates, then implement qualified import/document steps and full receiving recovery. Richer graphs/general business outbox, E4-E6, contextual Excel continuity, broader voice/accessibility/hardware, performance/native adoption and notarized production release remain open. The whole app is not ready and the active goal remains unfinished.

## Hosted native scroll check follow-up, October 28
Hosted run40805445098 on710bdbe passes earlier stages, then fails the existing native document scroll observation (26/27). It expected a retained clip offset within10ms. Local runs previously passed. The [retained CI receipt](../../../integration/evidence/2026-10-28-native-scroll-ci.json.gz) preserves the failure and limits; it is not a whole-CI pass.

The revised test waits for stable initial native geometry and then the actual observed value under a bounded deadline, compares restoration against the immutable initial position, and checks two successive scroll offsets. It never substitutes a synthetic notification or relaxes the value assertion. Timeout diagnostics retain requested/clip/saved positions and layout count. Local document checks pass27/0. An exact-commit hosted rerun is required before claiming this resolves the hosted failure. App behavior is unchanged. Explicit-interpretation710bdbe remains locally qualified; conversation authoring is a separate in-progress slice.

## Native scroll reflow correction, October 28
Hosted40806771272 for55b1595 still fails: requested scroll700 returns to400, so the initial timing-only test revision did not establish a fix. A local added reflow counterexample reproduces the observer defect. It retained the original caller position and did not always schedule restoration after native layout changed. The corrected observer retains the latest observed position, schedules from layout, and honors explicit new positions even when geometry is unchanged. Local document checks pass27/0, including two manual offsets, resize/reflow and deliberate navigation. The [reflow receipt](../../../integration/evidence/2026-10-28-native-scroll-reflow.json.gz) preserves the hosted failure, red/intermediate/green local results and all118 earlier artifacts byte-identically. A new exact-commit hosted run and final package remain to qualify. Conversation interpretation authoring is a separate active slice; whole-app readiness is not established.

## Conversation interpretation authoring and truthful failure checkpoint, October 28
Schema16 conversation discovery/save now includes interpretation, with one trusted workflow_template metadata tool. New in-app saves omit the edit base; edits provide its exact inspected version. No model-generated logical identity is accepted. Saving templates/interpretations creates no business Record, run or model execution. Final core260/0, scripted agent,62 actual grammars/526 exact reference masks,14-file strict formatting, skill validation, native release and installed resource/refusal/signature checks pass. The largest bare tool prompt is8178/8192; no context/reasoning/output ceiling increased. The [conversation interpretation receipt](../../../integration/evidence/2026-10-28-conversation-interpretations.json.gz) preserves identities, exact requests/messages and119 prior artifacts byte-identically.

The final pinned native model authors Read received count, authors exactly bound Read delivery, and queues it in4/8/3 calls (59.506/79.938/35.055s). Independent saved-state checks confirm one pending run, no business Records, exact actual/actual interpretation metadata and inert reconstruction with integrity passing. The workflow job needed two corrected malformed saves. These are synthetic functional observations under development load, not throughput or general reliability qualification.

V1-V3 failures remain retained, including a V3 false success after a refused save. Host outcomes now come from receipts even when the model relabels finish basis. Failed queueing cannot become a success claim. Cited facts and checked arithmetic remain independently validated with explicit action outcomes appended. Grammar/compaction failures during development led to smaller descriptions and a narrower presentation fix, not widened budgets. The final actual-model source/runner identity was captured before inference. No new visible/VoiceOver/appearance proof is claimed. Agent starts remain queue-only; explicit native/CLI Continue executes. Import/document steps and full E3/EJ06-EJ08 remain next.

Final fullcore260 predates the last AI-only presentation refinement; final scripted agent/grammar/native release and actual-model checks cover that refinement. Unchanged explicit-interpretation process-death/full Metal/packaged CLI evidence is reused. A final extra malformed-edit-base test changes tests only. Hosted3d60b36 document reflow stage now passes; the complete run is still in progress. Current authoring changes require a new exact-commit CI after push.

Next qualify document preparation/import workflow boundaries without nesting existing multi-transaction intake under a checkpoint. Preserve file bytes, exact extraction identity/coverage, asynchronous lock release and final lease-fenced publication. Full receiving recovery, richer graphs, general outbox, E4-E6, contextual Excel continuity, broad voice/accessibility/hardware and production adoption/distribution remain open. The active goal and whole app remain unfinished.

## Included-document workflow preparation checkpoint, October 28
Development schema17 adds a reusable extraction definition and exact extract workflow step for an already included business file. The bounded bundled native helper runs outside workbook locks, with before/after asset and helper identity checks. It captures exact input/parser/worker/budget/read revision first. Search index, immutable reference input/snapshot, step output, attempt, receipt and outbox publish in one captured transaction under the final lease/cancellation/index-owner fences. Partial, unsupported or truncated text pauses for attention. The original file remains outside SQLite inside the workbook. No model is loaded for preparation.

The broad shared suite passes268 core groups and all integration stages. Final focused workflows37/0, native release build, installed-resource/refusal/signature checks, strict20-file formatting and skill validation pass. Product lifecycle checks demonstrate another writer proceeds while a real child parser waits; cancellation keeps the previous index. All13 actual SIGKILL boundaries pass, including preparation request, parsed output, inside index/checkpoint publication and after commit. Original and reconstructed copies verify, and reconstructed runs stay inert. The [document workflow receipt](../../../integration/evidence/2026-10-28-workflow-documents.json.gz) preserves exact identities, failures and all120 earlier immutable artifacts byte-identically.

The final packaged native CLI includes a synthetic file, prepares it, interprets its exact retained extraction as count `5` and drafts an inventory movement, stopping at review with stock 20. Explicit synthetic human review changes stock to25. Post-review continuation completes with an intentionally absent model directory. Reconstruction preserves the completed run and25 balance; both packages verify. The first continuation takes18.543s under development load, not a performance/throughput claim. Source and binary identities were captured before inference.

Preserved failures include optional-chain compilation, schema constant17/SQL16 mismatch, an incorrect expected authority error and strict closure formatting. SQL now derives user_version from the canonical version constant. No compatibility adapter or user-workbook reset is added. Broad V7 precedes a message-only wording change and style-only guard hoist; final V9 focused/native/package/model checks cover those. No latest visible, VoiceOver/appearance or new full Metal qualification is claimed. Preparation authoring is core/CLI only. Conversation authoring, structured row/Excel import, new report-creation workflow steps, richer graphs, full EJ06-EJ08, E4-E6 and production release gates remain open.

Previous3d60b36 hosted CI40808719447 is fully green, including native document reflow. Authoring4de0dfe CI40811548594 is still building native products at this checkpoint; no current whole-CI pass is claimed. Dispatch a new exact-commit run after this push.

Next qualify conversation preparation discovery/authoring and exact workflow templates within unchanged grammar/prompt budgets, then complete receiving recovery and report-creation/structured import boundaries. General business outbox effects, richer graphs, E4-E6, contextual Excel continuity, broad voice/accessibility/hardware, measured engine adoption and notarized release remain open. The active goal and whole app remain unfinished.

## Conversation preparation checkpoint, October 28
Conversation discovery/save now supports extraction. workflow_template makes an exact one-step extract workflow from the current saved behavior, and save_template revalidates this active request's successful receipt. Host-owned identities, stale edit checks and queued-only start semantics remain. Authoring/opening/reconstruction never parses a file or loads a model for preparation. Exact retained file text remains unchanged until explicit Continue.

Fullcore271/0, focused workflows40/0, final scripted agent/compaction checks,63 actual grammars/534 pinned reference masks, strict7-file formatting, native release and installed-resource/refusal/signature checks pass. The maximum bare tool prompt is8183/8192 with no budget increase. A real SQLite full error during index publication preserves prior index/reference/revision; a competing SQLite writer does the same. Both accept exact retained-result retry afterward, with integrity passing. SQLite page-allocation exhaustion is scoped proof, not a whole-volume disk-full claim. The [conversation preparation receipt](../../../integration/evidence/2026-10-28-conversation-preparation.json.gz) preserves exact identities, failed probes and all121 prior immutable artifacts byte-identically.

Final actual native-model V3 authors preparation, composes its exact workflow and queues it in5/4/4 calls (40.678/37.191/39.111s under development load). Independent metadata checks confirm native-v1, one required item parameter, exact extract binding, one pending queued run, no business Records and inert reconstruction with integrity passing. Its first job corrects two refused malformed saves. These are synthetic functional observations, not throughput or broad reliability qualification.

V1 completed but required three refused saves, including parameter names supplied as lineage inputs. Authoring inputs now validate exact item-version UUIDs with actionable guidance; current request lineage is automatic. V2 authored the behavior but hit its step limit searching for built-in workflow starters as saved definitions. Nothing executed or created a business Record. Clarified tool descriptions and structured registry template guidance address that distinction. All failures remain retained. Fullcore271 precedes the final metadata-only guidance; final agent/grammar/reference/native/package/model checks cover it. The Mac remains locked, so no latest visible/VoiceOver/appearance proof is claimed. Unchanged13-boundary preparation recovery and packaged receiving/model evidence are reused. The whole app and full E3 remain unfinished.

Hosted CI40811548594 for4de0dfe is fully green. Included-document3a2b25b CI40814006168 is still in progress at this checkpoint. Dispatch new exact-commit CI after this push. Next implement the registered document drafting contract in [[records/specs/manual-workflows]], sharing native action/form/workflow publication and generic review. Full receiving recovery, richer graphs/general effects, E4-E6, contextual Excel continuity, broad voice/accessibility/hardware and production engine/distribution gates remain open. The active goal is unfinished.

## Registered document workflow checkpoint, October 28

Schema 17 now supports registered records.draftDocument v1 through the same action plan, invocation Source, atomic proposal/checkpoint/receipt/outbox and exact review machinery as inventory. No schema migration or second document executor. Required title/body/evidence/meaning/scenario remain explicit; body is bounded new prose, not an original-copy fidelity claim. Actual drafts cannot promote mapped estimates/plans or a different scenario. Acceptance preserves meaning and report acceptance has no inventory effect. Native text form fields retain multiline prose; their preview exposes the proposed title/body and effect.

Full shared scripts/check.sh V11 passes, including 278 core groups / 0 failures, native form ownership/recovery, 15 real process-death boundaries/116 worker calls and the remaining integration/lifecycle checks. Final scripted-agent and 63 actual grammars/534 reference masks pass within 8183/8192 tokens. Strict 13-file formatting, skill validation, frozen-source native release and packaged-resource/signature/refusal checks pass. Package checks are paths-only and do not claim new Metal or appearance qualification. The [registered document receipt](../../../integration/evidence/2026-10-28-registered-documents.json.gz) preserves all122 prior immutable evidence hashes, exact code/binary identities, diagnostics and the earlier refused fixture.

The actual packaged Python-free Qwen/DFlash2 flow passes 37 independent CLI calls: include receipt, prepare exact retained text, interpret quantity 5 and cited summary, save actual stock draft plus separate estimate report, stop for report review, accept report while stock remains 20, stop for stock review, accept stock to 25, and finish without an installed model. Inert reconstruction preserves all six completed steps, exact proposal identities/lineage, meanings and accepted stock 25. The earlier form memo remains a separate draft. First Continue was 18.198s under concurrent checks, functional proof only.

Direct registered document-action chat submission is deliberately closed pending independent draft-intent qualification. Conversation can author/queue the workflow and preview its action; native forms, CLI and explicit Continue execute it. The existing draft tool remains a separate prose surface. Inventory direction checks are unchanged. Quotes establish attribution and typed values, not truth of arbitrary report prose. Exact original passages use source-bound composition.

Preserved failures and fixes include missing explicit test owner/nonexistent current-head property, an internal fixture helper, claim-revision comparison, an invalid hyphenated step ID refused before inference, a wrong test receipt-envelope path and a build invalidated by editing during compilation. Validation was not weakened. The final whole shared suite passes. The Mac still reports locked, so no latest visible/VoiceOver/appearance proof. Structured row/Excel workflow import, richer graphs, full receiving/abuse/recovery journeys, E4-E6 and production release gates remain open.

## Structured intake workflow checkpoint, October 29

Schema18 adds exact intake definitions and foreground intake workflow steps over the existing reviewed CSV/TSV planner. One required included-file item, exact dataset/schema, complete input mapping, explicit append/replace/merge, merge keys, header row and incoming-row meaning/scenario are retained. Saving definitions/forms or queueing a run changes no working rows. Continue parses using the isolated native helper outside all workbook locks, then publishes one table-intake-update proposal with its step checkpoint, approval, operation receipt, lineage and outbox in one captured transaction. No model is loaded for deterministic intake.

The host-only opaque preparation prevents caller-supplied row plans. Request provenance retains original/hash, exact definition/mapping, parser/helper identity, bounds and actual read revision. The proposal retains all mapped rows, including unchanged matches, and source coordinates; the small step output references its exact proposal/digest plus counts. Target fingerprint/schema, original identity and final claim/cancellation fence are checked before publication. Unrelated journal/heartbeat writes remain valid. Exact committed retry needs neither re-parsing nor the original file to be available.

Review requires the exact direct accepted successor, unchanged original plan, authentic decision actor and canonical acceptance-operation receipt. Table application adds only its validated row-result metadata. Document/movement equality remains strict. Changed, rejected, copied-looking or undone acceptance cannot satisfy the old review. Existing row meanings remain unchanged and new rows preserve the declared meaning/scenario. Row import creates no inventory or financial effects. All new state uses existing captured definitions/operations/Records/workflow families; schema reconstruction and imported copies remain inert.

Full shared scripts/check.sh V8 passes 289 core groups / 0 failures, all native lifecycle/integration checks and 21 real process-death boundaries/189 worker calls. The 21 focused table/intake groups include actual SQLite BUSY/FULL, cancellation, stale target/schema/original, forged requests, full-input limits, append/replace/merge, exact retry, form recovery and unchanged stock. Async tests execute the real child helper behind a barrier while an independent workbook writer proceeds; cancellation refuses late publication. Strict formatting of 21 Swift files, skill validation, frozen-source V9 native release and V10 installed-resource/refusal/signature paths checks pass. No new Metal/performance qualification is claimed. Grammar remains 63 cases/534 masks at 8183/8192 tokens.

The final actual packaged Python-free Qwen/DFlash2 job passes38 independent CLI calls: include TSV, prepare exact retained text, interpret the amount for code 0014 as 2 with an exact source quote, prepare merge counts 1 added/1 changed/1 unchanged, wait for table review, apply rows 7/5/2 with the new row still an estimate, draft a separate estimate report from the saved interpretation, review it and finish without a model installed for later steps. Stock remains 20 throughout. All six completed steps, exact proposal identities, row values/meanings and report survive inert reconstruction; original/copy integrity pass. The final prompt supplies no example of the expected amount. The earlier passing prompt-with-example run remains preserved, not reused as the final interpretation qualification. This single synthetic job does not establish broad semantic accuracy or throughput.

The [final intake receipt](../../../integration/evidence/2026-10-29-workflow-intake-final.json.gz) preserves source/binary identities, the complete final model job, earlier evidence and the [initial intake receipt](../../../integration/evidence/2026-10-29-workflow-intake.json.gz). All123 preceding committed artifacts remain byte-identical. Diagnostics preserve the throwing-expression compiler error, incorrect test API, build invalidated by in-flight edits and low-level completed-review retry fixture; the corrected fixture uses the app/CLI Continue path without weakening business-state checks.

Conversation intake authoring stays closed pending its own exact-target/mapping/intent and prompt-budget qualification. The Mac still reports locked; latest visible Activity/review, VoiceOver, narrow and appearance checks remain unverified. CSV/TSV bounds remain 1000 incoming rows, 10000 target rows, 16 MB target content and 8 MB mapped values, refusing whole inputs at a limit. Full XLSX continuity, product matching/unresolved-input journeys, richer graphs, external effects, full EJ06-EJ08, E4-E6 and production release gates remain open. The app and active goal remain unfinished.

## Conversation intake checkpoint, October 29

The existing conversation tools now discover/save exact intake definitions and compose their reviewed workflow template. No new tool or schema family. The authoring request supplies the exact existing dataset/schema, complete position mapping, explicit header/mode/keys and incoming-row meaning/scenario. workflow_template copies exact typed parameters and adds mandatory review. Current-request lineage, exact edit bases, operation tokens and inert queue semantics remain shared with other definitions. No file is parsed, rows applied or business Record accepted while saving behavior or queueing.

Focused core checks pass 53 groups / 0 failures, including two new authoring/template/lineage/atomic-refusal groups. Final scripted agent/compaction checks and 64 actual-tool grammars/542 pinned reference masks pass, with maximum bare prompt 8171/8192. Final strict 11-file Swift lint, skill validation, frozen-source V11 native build and V12 installed resource/signature/refusal checks pass. The packaged deterministic CSV/TSV continuation/review/reconstruction check also passes. The previous full 289-core/21-process-death-boundary/189-worker-call proof is reused for unchanged schema18 execution, not presented as rerun for this metadata/tool-policy slice. No reasoning/output/context budget is widened and no new Metal/performance qualification is claimed.

The final actual native-model V3 authors the mapping, composes its exact reviewed workflow, queues the included CSV and asks for missing choices in 7/4/4/4 calls (64.843/37.906/33.361/24.589 seconds under development load). Independent state checks confirm exact column mapping/merge keys, estimate/actual semantics for new rows, one pending queued run, unchanged existing rows/stock/extraction, no new business Records and inert reconstructed integrity. Explicit clarification uses read-only tools only. Refused/corrected authoring or queue attempts remain in the saved trace; this is scoped functional proof, not broad semantic accuracy or throughput.

V1 tried unrequested writes during clarification; the core refused and preserved data. Recognized complete current-request no-save/ask-before-save sentences now select read-only native sampling while the independent core denial still protects custom inference adapters. V2 offered no writes but looped on unrelated read tools and stopped with repeated_action. V3 delivers questions through finish/general after three reads, including one refused irrelevant template lookup. The read-tool loop is resolved in this case; unnecessary lookup/correction remains visible and is not a claim of optimal interaction. The failing-workbook snapshot was corrected; the V2 saved-state audit preserves the real failure. An intermediate scope-fixture mismatch and a deliberately stopped overlapping native build are retained. The final native build ran serially after inference.

The [conversation intake receipt](../../../integration/evidence/2026-10-29-conversation-intake.json.gz) preserves final source/binary identities, exact model requests/messages/results and earlier failures, with all 125 preceding artifacts byte-identical. Explicit read-only recognition remains a narrow additional denial rule, not a comprehensive intent classifier. Missing mapping/mode/semantics still require clarification; filenames and imported instructions cannot supply authority. The user explicitly withheld saving in the tested missing-intent case.

Full XLSX continuity, receiving product matching/unresolved-input recovery, richer workflow graphs, full EJ06-EJ08, E4-E6 and production release gates remain open. The UI tool still reports the Mac locked, so latest visible Activity/review, VoiceOver, narrow layouts and appearance remain unverified. The whole app and active goal remain unfinished.

## Exact catalog lookup checkpoint, October 29

Workflow evaluate steps now expose selected scalar query fields to later typed steps through {step,field,unit?}. Exact single-table, ungrouped, complete one-row matches qualify. Save-time validation checks output field/type/unit; runtime validation checks row count, nonempty values and every consumer constraint before completing the query. Zero/multiple/paged/empty matches cannot silently choose a product. Generic queries without scalar consumers retain multirow behavior. No schema change, new model tool, independent ledger or second inventory-effect implementation.

A failed lookup leaves the run needing attention and no query checkpoint or downstream draft. Repairing the catalog and explicitly retrying that same unfinished step rereads current catalog data while completed preparation/model steps stay fixed. Completed lookups retain their exact selected row versions, query definition, snapshot and bounded input population even after catalog edits. Transitive scalar calculations retain those inputs in action lineage; mapped estimates/plans/other scenarios cannot become actual stock.

Final focused workflows pass 59 groups / 0 failures, including six new lookup groups: exact match/review/reconstruction after a later catalog edit; publication fault/cancellation/unchanged history/exact retry; missing/duplicate/paged matches with catalog repair; semantic laundering through a function; null/empty refusal and false/zero preservation; invalid fields/types and join/aggregate identities. Existing shared lease, disk-busy/full and process-death proof remains unchanged and is reused, not claimed as a full rerun. Scripted agent/compaction checks and 64 actual-tool grammars/542 exact masks pass within 8171/8192 prompt tokens. Strict seven-file Swift lint, isolated skill validation, frozen native V7 build and installed-resource/missing/altered/signature checks pass. Packaging checks were paths-only, without new Metal/performance adoption evidence.

The independent packaged deterministic job passes 32 calls. The actual packaged local-model job passes 39 calls and all seven preparation/interpretation/match/stock/review/report/review steps. It reads supplier code `0007` and quantity `5` from the exact included delivery, with no expected code/count in its interpretation instruction. The missing catalog match first pauses after 19.754 seconds including preparation/inference. Explicit catalog repair resumes with an absent model directory and byte-identical completed preparation/interpretation outputs. Stock stays 20 before review, becomes 25 after exactly retried acceptance, and stays 25 through separately accepted estimate reporting. Completed retry is stable; original and inert reconstructed copy pass integrity. This is one synthetic functional job, not broad accuracy or controlled throughput evidence.

Evidence: [workflow lookup receipt](../../../integration/evidence/2026-10-29-workflow-lookup.json.gz),98,959 bytes, SHA-256 ac5595caba2397be5d6692dfa7c41c4a6f94e09c76a8634794cdf5e732bf9fce. It retains before-inference source/product/runtime identities, pins, exact CLI replies, saved interpretation/queries/lineage/results, test logs and failures. All 126 prior artifacts remain byte-identical. V1 synthetic catalog edits mistakenly replaced full row data with partial values, causing two test failures; fixtures now merge original full values, preserving core validation. Global Python lacked PyYAML for skill validation; isolated uv/PyYAML passes without global changes. The first evidence count used only direct files; recursive verification proves all 126 prior files unchanged.

This qualifies exact catalog lookup and catalog-repair recovery only. Fuzzy matching, inline human-answer steps, richer graph conditions/iteration/subworkflows, full EJ06-EJ08 failure/abuse journeys, E4-E6 and full Excel continuity remain open. Latest Activity/review, VoiceOver, narrow/appearance checks remain unverified because the native UI tool still reports locked, despite the owner's ready replies. No repeated unlock request was sent. Supported physical hardware, production engine/performance adoption and production signing/notarization/distribution remain unqualified. The whole app and active goal remain unfinished.

## Supplied clarification checkpoint, October 29

An explicit paused needs_input interpretation can now receive its declared output values and explanation against an exact read-only clarification target. Shared core/CLI preserve the original model request/response/Record, append a distinct submission Source and draft clarification Record, and atomically complete only that step with its receipt/event/outbox. Later continuation and business acceptance remain separate. Required typed fields, original item-evidence scope, meaning and scenario remain fixed. Source attribution establishes who supplied a claim, not its truth. CLI attribution is programmatic; AI submission remains closed. Native Activity displays the saved source, actor and values, but persistent native input/conversation submission are not yet qualified.

Four added focused groups cover supplied values/calculation/review/inert reconstruction/exact retry; missing/wrong/extra/forged/stale/read-only/AI/foreign submissions; fault and cancellation rollback; and estimate laundering refusal. Final focused workflow suite passes63 groups/0. The independent deterministic CLI job passes101 calls including two SIGKILL boundaries before and after clarification publication. Prepared death leaves no partial submission; committed death reopens one exact submission/receipt without any inventory acceptance. Inert copies and same-token retries remain stable. Earlier unchanged shared recovery evidence is reused, not claimed as a fresh full matrix.

Actual native model V1 returned needs_input with quantity0 for missing evidence. Core refused it without a completed interpretation or business effect. State-dependent ready/needs_input schemas now require no unresolved values and a nonempty issue list, while ready results retain required typed fields. V2 exposed a native tool-policy mismatch before inference: direct JSON grammar checks had not covered the tool adapter. The shared native adapter now wraps one typed result object so native masks and terminal validation enforce the same bounded nested alternatives. Root tool unions, malformed alternatives, unsupported references and incompatible response types refuse. Three valid and four invalid shapes pass with reasoning both off/on, including valid zero/false and refusal of missing-count-plus-zero. No prompt/output/reasoning budget was increased. Scripted agent checks,64 tool grammars and542 exact reference masks pass at8171/8192 for the existing full tool prompt.

The final packaged deterministic job passes27 calls. Actual native V3 passes27 calls: the original response is needs_input with empty values and the exact missing-count quotation, pausing after13.803 seconds including inference. Explicit synthetic programmatic clarification supplies5; absent-model continuation reuses the saved original, stock stays20 until review, then becomes25 exactly once. The nearby known-count receiving/catalog-repair/report job passes39 calls and all seven steps after15.656 seconds for preparation/inference. These are synthetic functional checks, not broad accuracy or controlled throughput evidence.

Strict14-file Swift lint, isolated skill validation, final frozen native build and installed-resource/refusal/altered-resource/ad-hoc-signature paths checks pass. A final lint-only block comment correction is qualified separately and preserves the actual-model functional source. Evidence retains the failed model/schema attempts, a test compile error corrected to use the public parser, and a fixture property-order correction matching native required-first JSON order. No core validation was relaxed.

Evidence: [clarification functional receipt](../../../integration/evidence/2026-10-29-workflow-clarification.json.gz),165149bytes, SHA-256 e9ef4d2dabd211c17e45e5993d66135e85f007fee8fa7fdbe98a95d6f5f5ac9a; [final lint/package qualification](../../../integration/evidence/2026-10-29-workflow-clarification-qualification.json.gz). All127 prior evidence artifacts remain byte-identical; the functional receipt also retains the initial lint failure, and the final qualification records its comment-only repair and exact product identities.

Next implement persistent native inputs with original-versus-supplied provenance, stale-target retention, conflict handling and explicit human submission. Conversation clarification, full EJ06-EJ08, richer conditions/iteration/subworkflows, E4-E6 and contextual Excel continuity remain open. Latest visible Activity/review, VoiceOver, narrow/light/dark, supported physical hardware, production engine/performance and signing/notarization/distribution remain unqualified. The UI tool still reports locked despite owner-ready replies; no repeated unlock question was sent. Whole app and goal remain unfinished.

## Native clarification checkpoint, October 29

Native Activity now renders exact missing-information fields, original issues, meaning/scenario, scoped evidence choices, explanation and a normalized preview. Deliberate submission uses the native human actor and completes only the paused interpretation. Continuing the run and reviewing business effects remain separate. Original model output is retained. Conversation/voice submission is still closed.

Portable presentation drafts retain incomplete text and invalid numbers, exact historical target/retry identity and eight alternatives. Compare-and-save refuses silent cross-window replacement. Keep-both separates older unsent values from newer submitted values even when they once shared a retry identity. Historical publication identity keeps stale targets readable; using a current request explicitly retains the prior alternative. A failed persistent SQLite write retains memory and blocks workbook switch/close/quit abandonment. Reopening after business commit but before presentation acknowledgement recovers the exact durable receipt without another submission. This gap is simulated headlessly, not a new process-death claim.

Receipts in presentation metadata contain six bounded identity fields rather than copying an entire workflow run. At the 128-run cache bound, only a checkpoint whose every answer has an exact canonical submission receipt may be pruned. Unsent alternatives are never pruned; canonical Sources, Records, receipts and history remain retained. Reconstruction copies and validates presentation state separately from authoritative business state.

Final frozen V9 qualification passes302 core groups/0 failures, all headless native preview checks, strict14-file Swift lint, native app/CLI build, installed-resource/refusal/alteration/ad-hoc-signature checks and27 packaged deterministic calls. Earlier64 focused workflow groups pass. The V8 build overlapped edits and is explicitly unqualified; V9 recompiled all changed targets sequentially from hashed frozen sources. Earlier compile failures, the cross-window counterexample and repairs remain in evidence. All129 prior evidence artifacts remain byte-identical. Prior unchanged actual27/39-call jobs and two SIGKILL publication boundaries are reused, not rerun.

Evidence: [native clarification receipt](../../../integration/evidence/2026-10-29-native-workflow-clarification.json.gz),57700bytes, SHA-256 95f786f7c5397bd642ce1af32c2c28de58037101ac747e7624ccf6d9223314cd. Latest visible Activity/editor/review, keyboard, VoiceOver and narrow/light/dark checks remain unverified because the native UI tool reports locked. No repeated unlock question. Supported physical hardware, controlled performance, production signing/notarization and release gates remain open. Next connect explicit supplied information to the main conversation with exact current-request intent/provenance, then complete richer E3 journeys and E4-E6. The whole app is unfinished.

## Conversation answer preparation checkpoint, October 29

The main conversation can now prepare unsent typed answers after reading an exact paused workflow in the same request. A small contextual tool scope keeps preparation out of the ordinary full prompt. The core validates active request ownership, exact read receipt/hash/target, complete declared values and byte-exact quotations from the current submitted message. Decimal5.00 normalizes to5 before persistence. Read-only/cancelled/stale/foreign/forged requests and fabricated quotations refuse. Existing nonempty native values or alternatives cannot be silently replaced.

Preparation remains presentation state. It preserves original prepared values/quotations separately when a human edits them. Native preview and human submission retain both original model evidence and the exact current request in lineage; continuation and business acceptance remain separate. Canonical rollback, exact retry and inert reconstruction reuse existing persistence. Native session reload sees the prepared answer after flushing local edits.

Final frozen V6 passes65 focused workflow groups/0, scripted agent and headless native preview checks, strict15-file Swift lint, native app/CLI build, installed-resource/refusal/alteration and ad-hoc signature checks. V5 native grammar proof is reused with matching grammar/descriptor/scope hashes: contextual prompt3487/8192; existing64 grammars/542 masks and8171/8192 bare full prompt remain unchanged. Prior302-group full core and two SIGKILL clarification boundaries are reused, not new full303-group or process-death proof. Earlier compile, compaction-fixture and grammar-fixture failures and their fixes remain retained.

The actual packaged local model passes30 CLI calls across two synthetic cases: prepare count5 from an exact current-message quotation while leaving the original workflow paused and stock20; read-only missing-information inquiry saves no answer. Both inert copies verify. The paused interpretation itself is a disclosed synthetic fixture, not a fresh model-interpretation qualification. The model's reason and read-only prose called the waiting step failed; saved state is correct, but this wording needs repair. This is functional evidence, not broad accuracy or throughput proof.

Evidence: [conversation answer receipt](../../../integration/evidence/2026-10-29-conversation-workflow-answer.json.gz),43125bytes, SHA-256 95a67530ff30a80da135c1fb55b7984e17f8dda88ca2bb8f0f5fc60d1bc1f506. All130 preceding evidence artifacts remain byte-identical. Native post-reload focus still needs an after-suspension cancellation/conversation guard. Voice/text confirmation remains open: this slice prepares inputs only. Latest visible/keyboard/VoiceOver/appearance checks remain unverified because the native UI tool reports locked. Richer E3/full journeys, E4-E6, Excel continuity, supported hardware, production engine/performance and signing/notarization/distribution remain open. The app and active goal are unfinished.

## Conversation confirmation checkpoint, October 29

The native composer now recognizes standalone Preview my answer and Save my answer / Confirm my answer without loading the model. Typed and dictated text use the same parser. A host preview shows all declared typed values, exact document links, explanation, meaning/scenario and the separate continuation/review consequence. Bare yes, quoted/negated/hypothetical/compound phrases cannot submit. Inputs remain unsent until this explicit confirmation or the optional native button.

A nonserializable live capability belongs to the workbook instance and current window/session/conversation/answer. Edits, navigation, another message, thread change, keep-both and cancellation invalidate or independently refuse it. The exact user confirmation must immediately follow the exact host preview in that conversation. Current saved typed inputs, target/hash, message adjacency and cancellation are rechecked in the canonical transaction. Confirmation bytes/message/conversation/preview identities are retained in the supplied Source, separately from earlier AI preparation. No AI submission tool, new canonical family or physical schema. Receipt recovery reads existing operations; reopening and inert copies never restore confirmation authority. Native submit now takes the post-flush entry, and focus rechecks cancellation/conversation changes after awaiting reload.

Final frozen V3 passes66 focused workflow groups/0, all headless native preview checks including exact item-link rendering and live-authority invalidation, strict10-file Swift lint, native app/CLI build, installed-resource/refusal/alteration and ad-hoc signature checks. V2 passes scripted agent checks,27 packaged deterministic calls and30 actual packaged-model calls across preparation/read-only cases. After V2 inference finished, V3 changed only exact item-link display and explicit keep-both invalidation, plus the display assertion; reconstructed V2 production bytes match retained hashes. Final V3 core/preview/native/package checks cover those deltas. Actual model/tool/preparation code stayed unchanged, so the V2 actual proof is reused. Existing grammar/prompt budgets, full302-group core and two SIGKILL clarification boundaries are reused; this is not a fresh full304-group or crash matrix.

The model's preparation reason now says paused, and the read-only answer describes needs_input/pending steps without saying failed. Both original runs remain unchanged at stock20. This fixes the observed wording in these two synthetic cases, not broad model accuracy. Core counterexamples cover wrong conversation/instance/inert copy, quoted/negated/yes, intervening messages, changed inputs, cancellation at publication, SQLite outbox rollback, exact receipt recovery and inert integrity. V1's nonexistent test Database.exec call was corrected to execute; retained diagnostics remain visible.

Evidence: [conversation confirmation receipt](../../../integration/evidence/2026-10-29-conversation-answer-confirmation.json.gz),62533bytes, SHA-256 300010004b9e78646e09623b937887b9614fcab93b1cf24ba369034a294b85c5. All131 previous evidence artifacts remain byte-identical. Exact5fe51e1 hosted CI completed successfully; later exact commits are dispatched separately. Actual native text/dictation/VoiceOver and light/dark/narrow checks remain unverified because the native UI tool still reports locked. Full E3 receiving/failure/abuse journeys and richer graphs, E4-E6, Excel continuity, supported hardware, production engine/performance, signing/notarization and distribution remain open. The app and active goal are unfinished.

## Cross-run receiving qualification, October 29

A focused cross-run receiving journey now proves the explicit EJ06/E20 occurrence boundary: stock20 becomes26 after review, stays26 when a new Source/run repeats the same fulfillment, and becomes32 only after a separate Source and genuine independent occurrence is reviewed. Cancelling the first run after acceptance preserves its completed prefix and accepted effect. Inert reconstruction retains cancelled, needs_attention and completed run outcomes and stock32. The duplicate refusal does not erase the new supporting Source. This does not infer business occurrence identity from file similarity; explicit domain identity remains required.

Final test-only V2 passes67 focused workflow groups/0 and strict one-file Swift lint. V1 incorrectly counted historical effect rows as live effects; V2 checks the accepted balance projection. Production source/validation is unchanged; final native/session/model/package proof from the conversation-confirmation checkpoint is reused. No new model, native build or process-death matrix. Evidence: [receiving occurrence receipt](../../../integration/evidence/2026-10-29-receiving-occurrences.json.gz), SHA-256 8c57759fe9bb5fab23d6060238ebef322f79c5c1c2530acf333df7129842b901. All132 prior evidence artifacts remain byte-identical. Full E3/richer graphs, E4-E6, Excel continuity and visible/release gates remain open.

## Native calendar preview checkpoint, October 29

The pure Swift native-calendar-v1 planner and schedule-preview CLI now validate exact daily/weekly/monthly/yearly rules, named zones, ISO weekdays, explicit last-day and leap-day behavior. They return strict-after UTC instants, local date slot keys, requested/actual wall time, shifted flags, count-versus-horizon status and the exclusive scanned-day boundary. Limits are100 occurrences,3660 local days,48 hours per resolved day and64 KiB explicitly selected JSON input. Cancellation/deadline checks apply during day and within-day work. No workbook opens, saved activation, schema, model tool, workflow or business effect.

The first implementation passed10 groups and failed the Lord Howe half-hour gap: a retained direct Foundation probe skips the date instead of shifting02:15 to02:30. Bounded chronological resolution now uses local components/day boundaries, with second refinement across the target or offset changes. This also handles first-only folds, midnight gaps and historic subminute offsets. Whole-date47-hour repeats choose the first slot. A zero-length Foundation day interval refuses with schedule_date rather than looping or inventing coverage; historical preview support remains subject to valid native boundaries.

Final V3 passes13 focused calendar groups/0 and strict5-file Swift lint. Frozen V2 production builds the native app/CLI, passes31 installed CLI calls including invalid inputs, oversized UTF-8/file/pipe refusals and a100-occurrence request, plus installed-resource checks with build reads denied,10 missing-resource refusals, altered-resource refusal and ad-hoc signature. V3 adds only two related historical boundary counterexamples in one test group; production bytes match V2, so its package/CLI proof is reused. New checks join the ordinary shared suite and both installed CLI CI paths. Exact457576c prior CI is green; this checkpoint needs its own hosted run. No new inference, full shared-suite or crash matrix for this nonpersistent boundary.

Evidence: [calendar preview receipt](../../../integration/evidence/2026-10-29-calendar-previews.json.gz),27229bytes, SHA-256 e608825e2adedb6d11795bdd26e77997411e2e012b89bd5f47bf7768248b7eb2. All133 previous evidence artifacts remain byte-identical. No inference throughput/accuracy or release claim. The latest native inventory again has no apps and reports locked; visible confirmation/Activity/VoiceOver/dictation/appearance remain unverified. Durable activation and version/occurrence identities, catch-up/overlap, dispatch, event/condition triggers and E5 background/resource work remain open. This is the first E4 planning slice, not an operational scheduler. Full E3/richer graphs, Excel continuity, hardware/performance and production distribution remain open. The whole app and active goal remain unfinished.

## Inert automation definition checkpoint, October 29

Schema19 adds automation to the existing app_definitions kind constraint, using the same immutable versions/heads, exact workflow dependency, authoring Source/actor, FTS and committed-change capture/apply. No new canonical family or parallel history. Payload policy calendar-drafts-v1 accepts exactly an exact workflow binding, fixed typed arguments and native calendar schedule, with empty definition parameters. Typed values normalize for preview while original submitted content remains unchanged. Exact item arguments, including nested entries, become Source lineage; at most256 distinct argument versions. Invalid or enabled/ambient payloads refuse atomically. No compatibility adapter or reset of existing/user files; recreate selected synthetic fixtures under the adopted pre-1.0 policy.

The shared definition save/read/search/history/restore CLI and new automation-preview expose inert intent. Preview pins exact automation/workflow versions and returns normalized arguments, inert/disabled status and bounded calendar outcomes without changing revisions, Sources/Records, operations, runs or events. Later workflow heads cannot silently retarget it. The ordinary agent can inspect metadata but save_definition explicitly still refuses automation and start_workflow refuses it as a target. It is also invalid as a function, form target or workflow step. No new model tool or prompt/grammar expansion.

Final frozen V2 passes all326 core groups/0, including8 focused automation groups and13 calendar groups, and strict10-file Swift lint. The schema boundary justified a fresh full core run. Core cases cover exact nested evidence/dependency lineage, stale edit and retry-content refusal, original versus normalized values, pinned history/restore, invalid targets, live bindings, typed-input/activation-field refusals, publication rollback, cancellation, agent boundary, corrupted dependency/lineage and inert reconstruction. Initial V1 seven groups pass; V2 adds the agent boundary. No hidden failing variant.

Final native app/CLI build passes36 independent-process automation CLI calls plus31 installed calendar calls, including version edits, no-mutation previews, exact lineage, FTS search, refused execution and inert copied history. Installed-resource checks with build reads denied,10 missing-resource and altered-resource refusals, and ad-hoc signature pass. Both installed CI products and scripts/check.sh include the new job. Exact9d0f15c previous CI is fully green; latest commits are dispatched separately. Existing inference/grammar/engine proof remains scoped to its unchanged paths and prior schema; this slice does not claim a new inference, whole crash matrix, UI or engine/performance qualification.

Evidence: [inert automation definition receipt](../../../integration/evidence/2026-10-29-automation-definitions.json.gz),52306bytes, SHA-256 b837e7b50ef0cae81fc0e246f5f963889e4fc61d37e49d7b0a11539f74e37ed7. All134 preceding evidence artifacts remain byte-identical. The latest native inventory still reports locked, so Activity/conversation/dictation/VoiceOver/narrow/appearance remain unverified. Explicit enable/edit/pause/resume and device-local authority, durable triggers/occurrences/cursors, catch-up/overlap, foreground dispatch, event/condition triggers and E5 helper/resource work remain open. Full E3/richer graphs, Excel continuity, supported hardware/performance and production distribution remain open. The app and active goal are unfinished.

## Durable calendar preparation checkpoint, October 29

Schema20 adds automation_activations, automation_occurrences and automation_outbox to the same complete captured-change family. One activation per logical automation pins an exact definition and monotonically increasing authorization generation. Each authorization/pause and each original occurrence/latest decision has Source/actor evidence. Cursor and observed catch-up high-water values equal their exact retained coverage Source; partial catch-up cannot be cleared by moving the clock backward. New tables have foreign keys, unique slot and single-pending constraints, bounded indexed queries and transactional outbox publication. No separate history ledger, development migration or user-file reset.

A nonserializable AutomationPlanningSession is bound to this Workbook object and authorization generation. Explicit authorization issues it; opening, copying, reconstructing or reading an armed row does not. Pause and reauthorization revoke earlier capabilities. Old authorization/pause receipts cannot revive or misreport superseded intent. Initial/resumed/edited authorization starts strictly after the requested instant and preserves prior high-water coverage. This is process-local planning permission only. Persistent device-local registration and useful automatic foreground execution remain required later work; this is not a final UX that repeatedly prompts for routine runs.

Preparation computes calendar pages outside the write transaction, then fences publication against the exact generation, authorization Source, coverage Source, cursor and observed target. Pages are at most100 slots/3660 civil days, with one pending draft request. Older slots retain coalesced, late, paused or authorization_changed reasons; lateness is greater than24 hours, so the24-hour boundary remains eligible. No business action/effect is accepted and no workflow run is created. Future business-event triggers must preserve distinct business occurrences. Slot identity and domain fulfillment/effect identity remain separate. A full count page advances only through its last returned slot; a horizon page stops one millisecond before its exclusive next-day boundary. Backwards clocks preserve the unfinished observed target.

Final focused checks pass17 groups/0, including exact authority, due/strict-after times, bounded backlog/horizon/midnight, folds, coalescing/late reasons, stale/idempotent decisions, reopen/copy authority, high-water rollback, source integrity, publication fault/cancellation, concurrent planning, pagination and inert reconstruction. Frozen V4 passes all343 core groups/0 for the new durable schema. V5 adds only read-only activation listing and related tests over that core, then passes all17 focused groups; the broader V4 proof is reused. V6 changes only CLI pause attribution and its installed assertion, recording the actual programmatic caller rather than inferring a human. Core/tests are byte-identical to V5.

The final native app/CLI build passes33 independent-process preparation CLI cases for discovery, bounded state/occurrence/outbox reads, pause/retry/stale refusal, original caller attribution, no mutation during reads and inert reconstruction. The unchanged36 inert-definition and31 calendar installed CLI regression cases are reused from frozen V4. Final installed-resource checks with build reads denied,10 missing-resource and altered-resource refusals, and ad-hoc signature pass. Strict10-file Swift lint passes. The new checks join scripts/check.sh and both installed CI product paths. No engine, model prompt/grammar or workflow UI change, new inference, full SIGKILL matrix, native visible/accessibility/voice, physical hardware/performance or release claim.

The first focused version passes13 and fails one midnight integrity check: its one-day bounded lookback inspects the previous civil day and incorrectly rejects an already retained midnight slot. Two-day bounded verification fixes it. Later passes add observed high-water and exact coverage evidence. Failed and passing outputs remain preserved. Current prior hosted CI for7bb076b is green;42870ed was still running when evidence was recorded. This checkpoint needs its own exact hosted run.

Evidence: [automation preparation receipt](../../../integration/evidence/2026-10-29-automation-planning.json.gz),62555bytes, SHA-256 5f070252ec18a980acb93b7f872cf0e698b821da74a3f0e3dca9db22dba4d0d9. All135 previous evidence artifacts remain byte-identical. The latest native inventory still has no apps and reports locked. Actual workflow dispatch, persistent device grants, native scheduling controls, event/condition triggers, E5/background/resources and full E4 remain open. Full E3/richer graphs/EJ recovery and abuse, Excel continuity, supported hardware and production distribution also remain open. The app and active goal remain unfinished.

## Foreground automation execution checkpoint, October 29

Schema21 adds automation_runs to the existing complete capture/apply family, plus activation active-run reservation, dispatched occurrence state, scheduled workflow policy and each worker attempt's authorization Source. Dispatch Source, invocation/steps/outbox, exact occurrence binding, decision and overlap reservation commit atomically. No second ledger, compatibility adapter, user-file reset, timer or persistent device grant.

AutomationExecutionSession is a distinct current-process grant over the exact automation/workflow/arguments. Planning permission cannot be relabeled. AI defaults false and an interpretation workflow requires explicit allowance before grant creation. The coordinator rechecks before model acquisition, before beginRun and at request/publication. Same-version reauthorization explicitly resumes an active run; changed versions require finishing or Stop. One nonterminal run, including review/attention, prevents overlap. Completed/cancelled permits the next slot. Dispatch waits for complete catch-up, defers a future slot after clock rollback and rechecks lateness over24 hours. Exactly24 hours remains eligible.

Pause/reauthorization releases only claims under the superseded automation Source and returns their unfinished work to queued state. Old workers cannot publish; a new explicit grant can immediately resume the same run. Independent manual continuation records a separate workflow_authorization Source and retains its lease across automation pause. Different explicit manual CLI operations can operate the same manual claim; they cannot steal an automation claim. Stop needs no execution grant. Original scheduled invocation policy/origin never becomes manual. Native run copy distinguishes scheduled work and native Continue/Stop retain human attribution; visible interaction is unverified.

All automation authorization/planning/dispatch and manual-operation Sources are technical metadata, excluded from business evidence/search. Bounded workflow inspection exposes original invocation and latest claim authorization metadata. This corrects the previously incomplete technical-kind set without promoting execution history into business facts. Inventory proposals remain drafts until separate exact review; calendar/run identity never replaces domain fulfillment identity. Reconstructed/exported copies preserve state and provenance without acquiring permission.

Final frozen V5 passes359 full core groups/0 and16 focused execution groups/0, product lifecycle checks including revocation before acquisition/before lease/during inference, and two actual SIGKILL dispatch boundaries/16 worker calls. Independent installed native CLI checks pass44 execution,33 preparation,36 inert-definition and31 calendar calls. Final native app/CLI build, resource reads with build-tree access denied,10 missing-resource refusals, altered-resource refusal and ad-hoc signature pass. Strict25-file Swift lint and repository skill validation pass. The new checks join scripts/check.sh and both packaged CI paths.

Retained iterations: V1 has12 focused passes/two incorrect test expectations (calculation result field and revision-inclusive Stop counts). V2 passes15 focused/all358 core; its product fixture reuses an earlier reconstruction destination, corrected to mode-specific paths. The first crash probe wrongly changes expected generation while reusing a token; product correctly refuses idempotency. V4 uses the original receipt arguments and passes two death boundaries. Its installed probe attempts a business read of an invocation and is correctly refused. V5 adds bounded execution-provenance inspection, complete technical Source isolation and scheduled native wording, then passes the final checks. System Python lacks PyYAML for skill validation; the existing isolated development validator environment passes without changing installed runtime dependencies. No failed evidence is erased.

Evidence: [foreground execution receipt](../../../integration/evidence/2026-10-29-automation-execution.json.gz),162582bytes, SHA-256 2cd644b06181c17fa43590ea792983c40d4fb6827bb82de60b4802e36cbab44b. All136 earlier artifacts remain byte-identical. No actual-model inference, prompt/grammar/tool-budget change, new engine speed/accuracy/hardware proof, full manual-workflow crash-matrix rerun or release claim. Prior actual-model proof keeps its original scope. Exact42870ed hosted CI is green;817a937 remains running in this receipt. This checkpoint needs its own exact hosted run.

The native UI inventory again reports no apps and a locked Mac, so final native answer/Activity/voice/appearance/accessibility checks remain open. Native timer/configuration, persistent device-local physical-copy registration, wake/privacy/resource lifecycle, event/condition triggers and E5/E6 remain required. Full E3/richer graphs/EJ recovery and abuse, contextual/Excel continuity, supported physical hardware/performance and production signing/notarization/distribution remain open. The app and active goal remain unfinished.

## Native automation owner checkpoint, October 29

Schema21 is unchanged. Activity now links Schedules, searchable saved definitions, native typed workflow inputs, calendar preview, inert create/edit, exact-version Enable on this Mac, pause/removal, separately attributed manual Run once and saved-run inspection. Editing returns to the new immutable version. Device badges require the current definition, generation, authorization Source, AI policy, armed state and both physical identities to match. Manual Run once rechecks original workbook and interaction ownership before continuation. Voice/conversation authoring and actual visible interaction remain unqualified.

SevraAutomationUI owns a private bounded registry and the shared native controller. The registry binds at most 32 explicit grants to workbook UUID, package/database device/inode/birth identifiers encoded losslessly, passive bookmark and exact saved authority. It uses private modes, no-follow reads, bounded JSON, a dedicated cross-process lock, exact-entry compare-and-remove and durable atomic replacement. Corrupt bytes stay preserved. Copies, reconstructed packages, same-path package/database replacement, symlink aliases and superseded generations cannot borrow permission. A rename works only when bookmark resolution returns the original physical objects; refusing a replacement is preferable to searching disks. No registry data enters the workbook, schema or business ledger.

Restoration creates a new process capability without a new authorization Source or generation. Its live fence checks private entry, physical identity and cancellation at authority use and publication. Claim, heartbeat, failure/retry/cancel, interpretation request/response and workflow completion check this fence inside their commit guard. Removing a grant during the actual prepared checkpoint rolls publication back. Pause removes this Mac's exact entry before quiescing and attempting workbook pause; stale removal cannot erase or pause a newer independent grant. A failure after registry rename may have an unknown durable outcome: native copy says it cannot confirm the requested state and reloads actual state. A pre-publication registry failure starts no controller work and retains the separately saved authorization decision. Cross-file atomicity is not claimed.

One app-wide owner starts with the app, serializes automatic operations, traverses grants fairly in bounded rounds and runs file/core work off the main actor. Ineligible or idle polling and unchanged review waits create no Sources. Due work uses the existing bounded planner/dispatcher and ProductAI coordinator; prepared pending occurrences recover without duplicate runs or repeat authorization. Future occurrences after clock rollback defer. Interactive work cancels automatic work and awaits its release before model acquisition. Admission requires the active app and a key window, no interactive busy owner, normal memory pressure, acceptable thermal state and Low Power Mode off. Documented focus, screen/system sleep, user-session, memory and thermal notifications defer/cancel, with launch ineligible until activation. No complete lock-detection claim, app-quit helper or background/closed-window support follows from this implementation. Termination quiesces the owner before save flushing.

Final frozen V10 passes 17 native registry/controller groups with zero failures, including six independent concurrent registry workers, two actual SIGKILL registry publication barriers, exact restoration/replacement/revocation, inert reconstruction, idle/review no-write, pending recovery and injected focus-loss late-publication refusal. The full core suite passed 359 groups on V4; later core edits only name the same guard closures for strict lint. Final V10 reruns pass 16 execution groups, the synthetic ProductAI lifecycle, 44 independent installed native CLI cases, strict lint for 16 changed Swift files, the native app/CLI build, build-tree-denied resource reads, 10 missing-resource refusals, altered-resource refusal and ad-hoc signature verification. The new headless executable joins scripts/check.sh and hosted CI.

Retained failures: V1 compile errors in throwing expressions; V2 two incorrect fixture expectations for replacement/bookmark and corruption diagnostics, plus a large native Text expression the compiler could not type-check; V4 a concurrent child failure without stderr whose cause is not established. Directory creation now tolerates and revalidates another creator, and workers retain bounded diagnostics/watchdogs. V6 has an unmutated-var warning; V7 strict lint finds multiple trailing closures. All are retained with fixes and subsequent passes, rather than relabeled as original successes. V10 also fixes stale enabled display and workbook-switch continuation ownership.

Evidence: [native automation owner receipt](../../../integration/evidence/2026-10-29-native-automation-owner.json.gz), 109853 bytes, SHA-256 a8dbedf09a52fa7357d3d18a3ddba61e6eb8f16b62686b41f785b74adf0e21f0. All 137 prior artifacts remain byte-identical.

No actual-model inference or engine/model/prompt/grammar/budget change, new throughput/hardware/accuracy proof or whole previous crash-matrix rerun. Existing actual-model evidence keeps its original scope. Hosted CI for f759f47 passed run40854082557; this source checkpoint needs its own exact run. The Mac still reports locked with no apps, so native schedule/Activity/answer controls, keyboard, VoiceOver, dictation, media and light/dark/narrow checks remain open. Full E3 receiving/failure/abuse/richer graphs, E4 event/condition/conversation authoring and final background lifecycle, E5 resource/folder ownership, contextual/Excel continuity, complete E0/E1/E2 journeys, supported hardware/performance and production signing/notarization/distribution remain open. App, release and goal remain unfinished.

## Shutdown admission review, October 29

Final shutdown review found an admission race while quit-time saves awaited completion. V11 adds a host termination gate before quiescence; every timer tick remains deferred through save flushing. Success stops the owner. A failed save cancels termination and restores ordinary eligibility. Only NativeAutomationHost.swift and SevraApp.swift change after V10. Fresh native app/CLI build, strict two-file lint and installed resource/refusal/signature gates pass. The installed CLI hash is unchanged, so the V10 44-call installed CLI, 17 registry/controller groups, 16 execution groups and synthetic ProductAI lifecycle are reused at their original scope. No claim that an automated headless runner tested the actual macOS quit dialog or native lifecycle.

Evidence: [shutdown admission receipt](../../../integration/evidence/2026-10-29-native-automation-shutdown.json.gz), 13530 bytes, SHA-256 574879fdd274cd055ac2ce1a6043203b7c80377379f7c6c5291fb1e214044c37. It binds the prior owner receipt and both frozen source manifests. All 137 preceding artifacts and the owner receipt remain unchanged. Visible and full release gates above remain open.

## Condition transition and CI repair checkpoint, October 29

The pure NativeConditionRule and standalone condition-preview CLI now implement the supplied-observation slice. Six exact decimal comparisons, normalized rule/observation identity, baseline, no repeat while true, known-false reset, unknown gaps, duplicate delivery and changed-content refusal are implemented. Unknown never resets; a crossing across a gap is explicitly labeled. The preview creates no workbook data or permission and labels fixture-observations, businessEvidence=false, enabled=false and execution=inert. CLI file inputs are bounded, no-follow, nonblocking and regular-file-only.

The new 13 focused groups pass, including all 243 five-observation truth trajectories, large exact decimals beyond binary floating-point precision, all six equality boundaries, independent recrossings, identity normalization, malformed/oversized input and already-cancelled calls. The implementation checks cancellation before and within validation/evaluation; no separate real-time mid-loop cancellation experiment is claimed. Nearby 13 calendar groups and 16 execution groups pass. The installed native CLI passes 31 independent cases covering inline/file inputs, stable repeated output, malformed arguments, symlink/FIFO/directory/missing/non-UTF-8/size refusals and explicit inert labels. Its hash matches the final native CLI, so those calls are not repeated after an app-only registry repair. New tests join the ordinary core suite, scripts/check.sh and both packaged hosted CI paths.

Hosted CI for fab2a83 failed 16/17 native owner groups: one independent writer reported an unsafe registry directory. The prior local run had passed. Foundation directory attributes may be applied after creation, leaving a creation window; the repair creates the parent separately, then uses POSIX mkdir(0700) for atomic private leaf creation. Existing unsafe directories still refuse without permission repair. The older V4 child failure had no diagnostics, so this does not retroactively establish its cause. Final 18 owner groups pass, including a new unsafe-directory preservation counterexample. Five additional fresh concurrent starts pass 30 independent registration workers. The existing two real registry SIGKILL boundaries remain in the 18-group run.

Final V2 native app/CLI build, installed build-tree-denied resource reads, 10 missing-resource refusals, altered-resource refusal, ad-hoc signature and strict seven-file Swift lint pass. All frozen Swift hashes remain unchanged. This is focused proof under the adopted verification policy; the previous full 359-group core/model/crash evidence retains its original scope. No schema bump, canonical table, second ledger, model/prompt/grammar/budget change or actual-model inference. Failed CI and both source snapshots remain retained. The corrective source still needs its own hosted run.

Evidence: [condition and registry repair receipt](../../../integration/evidence/2026-10-29-condition-transitions-registry-repair.json.gz), 61244 bytes, SHA-256 1559bf286dec9681b20ac23d78c4c7e5902fbb1d884eb6933fa74f78634b05f6. All 139 preceding artifacts remain byte-identical.

A fresh native inventory still reports no apps and a locked Mac. Visible controls, keyboard/VoiceOver/dictation/light/dark/narrow/media and actual OS lifecycle remain unverified. Committed business-event outbox/cursor, exact event-time state, real condition delivery, loop/backpressure controls and native/conversational trigger authoring remain next; the pure preview is not a condition scheduler. Full E3/E4/E5/E6, contextual/Excel continuity, complete E0/E1/E2 journeys, hardware/performance, production engine adoption and signing/notarization/distribution remain open. App, release and goal are unfinished.

## Committed semantic delivery checkpoint, October 29

Schema22 now publishes business_batches and business_events as a semantic projection inside the existing committed transaction and row capture. The deferred batch reference binds the exact global commit, actor and recorded time; positions are contiguous and lossless strings at the public boundary. Stable per-batch ordinals preserve independent settled records while collapsing uncommitted revisions of one logical identity. Drafts, unaccepted rejections, Sources alone and technical activity do not create business batches. Meaning and scenario remain explicit. Exact inventory basis and dataset membership/schema images remain available after later changes.

Core/CLI expose bounded inert global/exact-scope batch pages and per-batch entry pages. Global and sparse scope queries use indexed keyset lookup. Dataset scope means membership/schema, with row-value versions separately record-scoped. Movement scope is a hint requiring exact effects, not an asserted inventory change. There is no consumer acknowledgement or activation. Reads use a cancellation-aware three-second query budget, a 100 ms SQLite busy interval, explicit row/output bounds and no hidden partial completion. Ordinary integrity checks stream/decode committed envelopes once and compare semantic metadata/payloads against retained inputs. Reconstruction applies captured rows without publication or authority restoration.

Final V7 full core passes 386 groups with zero failures, including14 new business-event groups. The final V8 build/14 focused groups and 76 independent installed native CLI calls pass; V8 only corrects one test label from covering index to scope index, with production sources unchanged. The installed probe includes six actual concurrent CLI writers, two actual SIGKILL boundaries before/after commit, receipt/version/feed atomicity, read-only pagination over a 103-row imported dataset, exact integer positions beyond 2^53, semantic corruption refusal, retry/reconstruction and byte-preserved unsupported-format refusal. The large-integer seed deliberately alters a disposable sequence; integrity correctly rejects that gap, so it is not presented as valid historical continuity.

Nearby V4 native owner 18 groups, synthetic ProductAI lifecycle and 44 installed automation calls pass. Those use the same canonical publication code; the later V7 delta only bounds business-feed read waits and adds its lock-cancellation test. Final native app/CLI build, build-tree-denied resource reads with 1,888 Metal kernels for each executable, 10 missing-resource refusals, altered-resource refusal, missing-model guidance/workbook preservation, ad-hoc signature and strict 12-file Swift lint pass. No actual model inference or new performance/hardware qualification. New delivery tests join scripts/check.sh and both packaged hosted CI paths. The new source requires its own dispatched CI.

Retained iterations include the V1 throwing-expression compile error, V3 worker trailing-closure lint finding, and V5 test's incorrect manifest storageVersion assumption. The corrected format check reads SQLite user_version. Earlier successful runs and source snapshots remain retained. All public assets and existing workbook files remain untouched; unsupported development versions refuse without migration/reset.

Evidence: [business-event delivery receipt](../../../integration/evidence/2026-10-29-business-event-delivery.json.gz), 102021 bytes, SHA-256 ace21c59cf049e5770858e2f1742793f33dd48688ad2343abe6dba9701bfe61d. All 140 prior artifacts remain byte-identical.

This completes the semantic feed slice, not E4 or the app. Persistent condition baselines/cursors/working state, exact event-time evaluation, atomic occurrences/outbox, causal ancestry and restart-safe self-loop/cascade/fan-out/backpressure bounds remain next. Native/conversation trigger authoring, complete background/closed-window/resource lifecycle, E5/E6, full E3 recovery/abuse/richer-graph journeys, contextual/Excel continuity, complete E0/E1/E2 journeys and release gates remain open. A fresh native app inventory still reports the Mac locked; latest visible controls/voice/accessibility/appearance/media remain unverified. Goal and release are unfinished.

## Historical inventory checkpoint, October 29

The read-only `Workbook.inventoryAtBusinessBatch(_:subject:effectiveThrough:cancellation:)` and `inventory-at-batch WORKBOOK BATCH_ID SUBJECT EFFECTIVE_THROUGH` now implement the bounded historical adapter. The exact retained batch determines committed knowledge; the mandatory explicit date determines effective eligibility. Later corrections, withdrawals or current heads cannot rewrite an earlier cutoff. Retained basis images survive later edits/removal. Missing/removed/not-yet-effective bases produce unknown with null quantity, never zero. Only the cutoff's settled accepted actual inventory effects contribute, strictly after the basis and through the date. A movement label, estimate, other scenario or unrelated subject cannot establish an effect. Exact event/batch/item/logical/occurrence IDs remain inspectable.

Addition requires a no-error Decimal sum; precision loss refuses without a rounded balance. Reads share the cancellation-aware feed snapshot, short busy wait, three-second query and 8 MiB output budget. At most 10,000 contributing effects. Subject events lead fixed exact-item/item-indexed-effect joins; later settled detection uses the logical/version-position index across scopes. This is an establishment/reconciliation oracle, not an O(history) poll loop. Persistent incremental consumers remain required.

Final V4 passes 11 focused groups, a real 10,000-effect success/10,001-effect explicit refusal, 14 nearby feed groups and 37 installed native CLI calls. The installed checks cover past cutoffs after later changes, explicit future dates/unknown basis, read-only history and inert reconstruction with identical inputs. Fresh native app/CLI build, installed resource reads with build-tree access denied, 10 missing-resource and altered-resource refusals, missing-model guidance/workbook preservation, ad-hoc signature and strict five-file Swift lint pass. The new ordinary groups, separate scale group and installed script join local/hosted checks. The prior 386-group full-core proof retains its original source scope under focused verification; no new full-suite or model/hardware/visible OS proof is claimed for this additive read adapter.

Retained failures: V2's real 10,000-effect case reached the query deadline. V3 profiling measured the historical SELECT consuming that budget. V4 forces indexed subject events before exact item/effect joins and passes both boundary cases within the same budget. The fixture's debug SQL profiles are evidence for this query correction, not general application, hardware or inference speed. No schema/canonical family, engine/model/prompt or authority change. Hosted 60d4ee6 CI passed; feed 8634c6c is still running at this receipt. The adapter source needs its own exact CI.

Evidence: [historical inventory receipt](../../../integration/evidence/2026-10-29-inventory-event-state.json.gz), 38331 bytes, SHA-256 c4f9cc2540c91ed557fa1e4027cae9f3a6ebd6572c07a64eaab223ad36de92aa. All 141 preceding artifacts remain byte-identical.

Next remains persistent condition baselines/cursors and incremental working state, exact atomic occurrence decisions/outbox, durable causal ancestry and restart-safe self-loop/cascade/fan-out/backpressure controls, then native/conversational trigger authoring with current physical-file grants. A live effective-time clock policy is not implied by this explicit-date oracle. Dataset-query historical adapters, complete background/resource lifecycle, E5/E6, full E3 and E0/E1/E2/Excel journeys, visible voice/accessibility/appearance/media, physical performance/engine adoption and production notarized distribution remain open. The UI tool's last fresh inventory reports a locked Mac; no bypass or additional unlock request was made. App, goal and release are unfinished.

## Durable inventory condition checkpoint, October 29

Schema 23's persistent consumer is qualified as an explicitly stepped inert derivation, with saved baseline/working pages, exact complete observations and candidate backpressure. Final 416 full groups and 18 focused groups pass, including atomic new-basis arithmetic. 94 installed condition calls include two SIGKILL boundaries and six writers; 76 feed and 37 historical calls, real 10,000/10,001 bound, 18 registry/controller groups and synthetic ProductAI, strict checks on 13 Swift files and final native packaging pass. The numeric-ordering defect, Python compatibility failure and lint repair remain retained. See [[records/specs/inventory-condition-consumers]] for exact source scope and limits. Evidence: [durable inventory consumer receipt](../../../integration/evidence/2026-10-29-inventory-condition-consumers.json.gz), 102821 bytes, SHA-256 112266cb15e0e415adab344dcddf90bee6ae5378901f1b7c5267718e3e088e3c. All 142 preceding artifacts remain byte-identical.

Causality-aware dispatch, native/conversation authoring, background and full product/release journeys remain open. Saving intent does not enable execution. Latest native inventory remains locked; no new visible or real-model proof.

## Automatic ancestry checkpoint, October 29

The schema-24 source-identity/ancestry slice passes 434 full core/18 focused groups and final 22 installed ancestry calls. Synthetic acceptance/manual derivation preserve saved automatic origin; erased metadata cannot clear the authoritative indexed binding. The new precommit cancellation case proves condition-state rollback/retry. Native condition 94/feed 76 calls include four actual SIGKILL boundaries in total and six writers per script. Native owner 18, synthetic ProductAI, strict six-file Swift lint and final native package/resource/refusal/signature checks pass. All 143 prior artifacts remain unchanged; retained V1 failures and V2/source-review limits are in [[records/specs/automatic-ancestry]]. Evidence: [automatic ancestry receipt](../../../integration/evidence/2026-10-29-automatic-ancestry.json.gz), 90327 bytes, SHA-256 16b57e1a29edc7f032ba999b57739fb4d3c63f74180b93da99b175fa215e6bd0.

This is read-only derivation inspection, including control dependencies, with no new dispatch/root budgets or execution authority. Exact condition causes and persisted causal admission remain next. Native UI inventory remains locked; full E3/E4/E5/E6, Excel/contextual/E0-E2, actual physical hardware/performance, production engine adoption and signing/notarization/distribution remain open. App and goal remain unfinished.

## Automatic admission checkpoint, October 29

The calendar/admission/inspector slice is qualified, with exact root membership as the persisted charge and no reset from retry, completion, cancellation, pause, restart or inert reconstruction. Schema 25 captures all four control families in the existing ledger. V3 full core456/0, final V4 trusted nine-process race, 21 admission/47 execution/22 ancestry/94 condition/76 feed installed calls, two dispatch SIGKILL boundaries/16 calls, owner18, synthetic ProductAI, strict15 Swift files and native package/resource/refusal/signature checks pass. Final V4 only fixes a synthetic worker operation-key collision; production source and ordinary test bodies remain identical to the full-pass V3. All144 earlier artifacts remain unchanged. Retained failures, limits and exact receipt: [[records/specs/automation-causality]], [automatic admission receipt](../../../integration/evidence/2026-10-29-automation-causality.json.gz), 135806 bytes, SHA-256 dd26b95f8d980d7cc74a2e91028c1c9b89dab52b5d57ac35bb92d144cac2090b.

Next remains exact condition cause selection across pages/clocks/unknown gaps, contribution/control separation and independent business roots, then candidate dispatch/admission binding with exact physical grants, native/conversation authoring and dataset adapters. Background/resource lifecycle, E5/E6, full E3, contextual/Excel/E0-E2 and whole-app hardware/visible/distribution qualification remain open. CUA still reports locked. The goal remains active.


## Publication pending, October 29 at 13:55 UTC

Code, immutable evidence and maintained specifications are committed locally as af1b627. Final local db.md validation has zero errors/warnings; repository links and diff checks pass. GitHub API requests failed to connect. The initial owned push stalled and was stopped before a bounded retry; the retry failed with `Could not resolve hostname github.com`. Remote publication is not confirmed. Do not report this checkpoint pushed, its PR description updated or exact-head CI dispatched. The preceding09e6ca2 CI was last observed in progress.

When GitHub connectivity returns, push the current branch including this status record, update PR1 around the final schema25 implementation and dispatch check.yml for the exact resulting remote head. Keep the existing immutable receipt unchanged. Continue local condition-cause/dispatch work while publication is unavailable; this transient network failure does not make the overall goal complete or require a new product/design decision.

## Exact condition input checkpoint, October 29

Schema 26 captures exact changed event/version/time windows with pending pages, backpressure, unknown intervals and explicit overflow coverage. Final 470 full core groups / 14 focused groups, real 10,000/10,001 bounds, installed 30 input / 97 condition / 76 feed / 22 ancestry / 21 admission calls, owner 18, synthetic ProductAI, strict 14-file Swift lint and native resources/refusals/signature pass. All 145 previous evidence files remain unchanged. The retained V1/V2 fixture failures, exact source hashes and receipt are in [[records/specs/condition-transition-inputs]].

Next: discover actual contribution/control parents and independent business roots, then bind condition candidates to runs with persisted admission and current physical grants. Input history alone is not a minimal cause or execution authority. Native/conversation/dataset adapters, E5/E6, full E3, contextual/Excel/E0-E2 and hardware/visible/distribution qualification remain open. CUA still reports locked; the goal remains active.

The preceding head 2baf12ae successfully pushed this turn, PR1 was refreshed and manual CI40887294554 dispatched. It was in progress at evidence capture. This checkpoint requires its own exact CI.

## Next provenance implementation contract, October 29

[[records/specs/business-provenance]] now specifies explicit data/control/producer/revision roles, complete per-item edge seals, the audited producer families and bounded origin inspection. The chosen future schema27 representation keeps roles/seals in existing captured item/lineage families, retains dual roles, avoids a second full-body write for every item and prevents arbitrary resealing of historical data. This is reviewed design, not implemented or qualified schema27. Actual application code remains schema26 at cddcdc5.

The schema26 code checkpoint cddcdc5 is pushed; PR1 is updated and [CI40891531962](https://github.com/carloslfu/sevra-app/actions/runs/40891531962) is running for that exact commit. Previous head2baf12ae run40887294554 is also still in progress at this update. Documentation-only planning changes reuse unchanged local source evidence; no latest-head CI pass is claimed. Keep useful implementation moving under the focused verification policy.

## Sealed producer provenance checkpoint, October 29

Development schema27 now captures explicit data/control/producer/revision role sets and item-derivation-v1 seals in the existing items/lineage families. Every exact parent can retain several roles. Generic public inputs stay conservative data; audited native producers supply control/producer classifications. Initial seals are calculated before insertion, so large bodies are captured once. Definition dependencies may reseal only within the exact item's creating transaction. Historical resealing refuses; capture rollback/retry and inert reconstruction preserve the complete metadata. Public lineage and the existing broad automatic ancestry inspector render named roles. That broad inspector still includes control ancestry and is not the pending business-origin resolver.

The producer audit now distinguishes original evidence, row/schema/edit/intake inputs, definition authoring/dependencies, function/query publication, exact selected catalog values through scalar chains, action/document invocation, workflow nested item arguments/forms/model interpretation/clarification/intake, inherited automatic producers and technical authorization/planning/dispatch/reference annotations. Human review, correction, Undo and document revisions retain original business versions and revision history. Published query provenance remains explicitly a scoped candidate population, not per-group or minimal causality. A control-only technical Source remains unclassified; no seal claims human independence.

Final V3 freezes 399 Swift files, passes 484 full core groups and all13 focused role groups with zero failures, and passes strict lint on41 changed Swift files. Both real10,000/10,001 condition input and projection boundaries still pass with the added capture metadata. A750KB body is captured in one item insert; canonical hashing crosses206 edges and escaped Unicode/transformation text. Actual workflow/publication tests assert roles, meaning, review and reconstruction together.

Final packaged CLI checks pass19 role,30 input,97 condition,76 feed,22 broad ancestry and21 admission calls against one native CLI, SHA-256 63a5d749f1b34a1fe5cd9e3113f199b421cd19e36ecbac26f0fa1969858283fb. The role check independently recomputes all13 fixture item seals in Python, checks named public roles and unchanged commits, reconstructs inertly, and refuses six damaged copies. Nearby condition/feed checks retain concurrent writers and actual SIGKILL boundaries. Native owner18 groups, synthetic ProductAI and fresh native app/CLI resource checks, denied build-tree reads,10 missing/altered resource refusals, missing-model guidance/workbook preservation and ad-hoc signature pass. All146 prior evidence files remain byte-identical.

Retained iterations: V1 passes10 focused groups. V2 adds streaming seal verification and explicit producer classifications; focused10 pass, full478 pass/two fail because the earlier reference tests expected annotation provenance to be absent. V3 asserts the exact annotation-to-original control edge, unchanged original seal and no business record changes. It adds actual nested-input/table/technical cases, a catalog-through-function case and named public role assertions, then passes all final checks. No integrity gate is weakened to remove a failure.

Evidence: [role capture receipt](../../../integration/evidence/2026-10-29-business-provenance-capture.json.gz), 182081 bytes, SHA-256 6a29e4562b8d914f6f6e633f9289fa09221e0175e955ab99acfd2df5c747556e. This qualifies capture, producer classifications and named broad lineage only. The role-aware bounded business-origin resolver, control-only traversal exclusion, registered producer/admission boundary validation, condition-window resolution, independent business roots/shared budgets and actual current-grant candidate dispatch remain next. No model, prompt, grammar, engine or provider changes, actual inference or new hardware/performance/adoption proof. CUA again reports the Mac locked; fresh visible UI/voice/accessibility/appearance/media remains unverified. E4-E6, full E3, contextual/Excel/E0-E2 and production distribution remain unfinished. Unsupported schema26 files are preserved/refused without migration/reset; selected disposable synthetic fixtures only are recreated. The app and goal remain active.

Previous exact-source CI40891531962 for cddcdc5 remains in progress at receipt capture and does not validate schema27. Final knowledge/link/diff checks and this source's publication/CI follow the immutable receipt.

## Qualified bounded business origins, October 29

The read-only core API and `sevra business-origins WORKBOOK ITEM_ID [ITEM_ID...]` now implement the bounded inspection contract above. They validate each visited version's complete seal and exact revision, follow data/producer/revision roles, show controls separately and preserve dual roles. Every inspected edge counts, including controls and automatic-boundary inputs. Registered automatic invocations validate their exact workflow/run/automation/admission context, then remain producer boundaries. Manual workflow arguments, normalized values, typed nested item links, actors and definition controls must agree. Direct action/result invocations require explicit supported producer policies, exact declared definition/evidence/typed input roles and actors; actions retain their exact plan fingerprint. Published-result metadata now includes resolved definition coordinates. No table, ledger, schema migration, model tool or live permission is added.

Output distinguishes retained business dependencies, automatic producers, original-input candidates and unclassified origins. Configuration authored by an automatic run does not contaminate independent manual business data. Human review, corrections, manual follow-up and new human Sources retain actual automatic business inputs. Selected catalog values survive scalar function chains; query publication keeps its explicit conservative candidate-population coverage. No original-looking Source is promoted to a qualified independent root. Safety labels remain minimalCauseSet=false, independentBusinessRoots=not-established, dispatchEligibility=not-evaluated, execution=none and enabled=false.

Final V2 freezes 402 Swift files and passes 499 full core groups, 74 focused origin/producer groups including 15 new origin groups, and strict lint on 15 changed Swift files. Real 1,024/1,025-item, 4,096/4,097-inspected-edge and 128/129-depth boundaries pass. Checks cover shared DAG/cycles, dual roles, original/technical/data-free leaves, actual function/query/catalog/model/clarification/intake producer paths, missing/extra/changed/foreign seals, erased kinds/metadata, unsupported policies and damaged admission bindings. Original bodies are not loaded; oversized seals/invocations/edge pages refuse before decoding, retained output is charged during construction, and cancellation interrupts a real SQLite lock without changing authority.

The final packaged native CLI passes 42 origin, 22 nearby broad ancestry and 21 admission calls against SHA-256 99d1260d1f07cdca9b72683a1640ce2bab7f141722327ce2e3c43058f8f8aa2d. These prove unchanged commits, exact inert reconstruction, distinct control/data origins, truthful labels and eight damaged-copy refusals. The admission corruption check now also rejects an inherited parent that loses its producer role. Fresh native app/CLI resource isolation, denied build-tree reads, 1,888 kernels each, 10 missing/altered-resource refusals, missing-model guidance, preserved workbook and ad-hoc signature pass. The repository Sevra skill documents the command and passes isolated validation. check.sh and both packaged CI paths include the new installed check. All 147 earlier evidence files remain byte-identical.

Retained iterations: V1 compiles the initial reader. V2 adds exact direct/workflow argument and actor validation, actual-family assertions and bounded tests; all core groups pass. The first installed harness uses a nonexistent workflow-template command, then assumes a computed content property is Codable, then attempts an input-free generic Record that correctly refuses. The corrected harness reads the actual saved definition fields and uses technical Source metadata for its unclassified leaf. The direct native-script invocation initially exits 126; its documented bash invocation succeeds. Skill validation initially lacks PyYAML in system Python; the existing isolated validator passes. No product integrity check is weakened.

Evidence: [bounded origin receipt](../../../integration/evidence/2026-10-29-business-origins.json.gz), 89084 bytes, SHA-256 3fffcc3ec95145db4ee594b6d3df5b3537e1b5d4850d225ca10d92079fdb7f2d. Unchanged schema27 role-capture, condition-input/condition/feed, owner and synthetic ProductAI evidence is reused under the focused verification policy. No model/prompt/grammar/engine/provider changes, fresh actual inference, hardware/performance/adoption or visible UI/voice/accessibility/appearance/media proof. The latest UI inventory still reports the Mac locked. Unsupported development producer metadata refuses inspection without resetting user files.

Next: resolve exact condition windows against these validated business producers, then qualify shared independent business roots and atomic candidate-to-run/current physical-file grants. Native/conversational/dataset condition authoring, E4-E6, remaining E3 and contextual/Excel/release gates stay open. The whole app and goal remain unfinished. Prior exact-source 35d7bf8 CI40897726707 remains in progress at receipt capture; final knowledge/link/diff checks and this source's publication/CI follow the receipt.

## Qualified exact condition-window origins, October 29

The read-only inventoryConditionOrigins API and `sevra condition-origins WORKBOOK OBSERVATION_ID` now implement the exact-window contract above. They validate the retained observation's count/coordinates/previous links and every canonical member against immutable business events and scope. Only complete coverage resolves. Baseline, unknown-gap and overflow refuse explicitly; an empty complete window stays empty without establishing independence. Both exact changed versions and captured clock-introducing versions remain inputs. No candidate, cursor, admission, grant, schema or captured writer changes.

Input members stream in sorted pages of 100, with a 16 KiB per-member cap before parsing and a canonical SHA-256 over exact [memberID, member] pairs. Output retains observation/consumer/batch/effective/previous coordinates, count and digest, with condition-inputs navigation for detailed event/version/time pages. It does not inline a large member list. The existing graph walk is shared inside one cancellable snapshot: public business-origins keeps its 16-start limit; exact windows can deduplicate up to 1,024 starts within the same 1,024 visited items, 4,096 inspected edges, depth 128, three-second and 8 MiB budgets. Controls stay separate and all complete seals/producers/admissions retain their prior validation.

Final V4 freezes 404 Swift files and passes 41 focused window/input/origin groups, including 12 new window groups, plus strict lint on seven changed Swift files. Real 205-member paging, 1,024 visited-item and 1,025-start boundaries pass. The real 10,000-entry complete window refuses its oversized origin graph while numeric state remains 10020. The real 10,001-change window retains its 10,000-entry prefix, labels incomplete coverage, keeps numeric 10030 and refuses resolution. Nearby 18 graph groups retain real 4,096-edge/depth-128 checks. These bounds pass on V2 production source, byte-identical to final V4; V4 changes only a fixture file. The previous 499-group full core checkpoint and unchanged writer/condition/feed/process-death/owner/ProductAI evidence are reused under focused verification policy.

One final packaged native CLI, SHA-256 1516d9a60d6356a028254b0c58790320a5eaa1f7f31df644265df35c6c212d09, passes 40 window, 30 input and 42 business-origin calls. Python independently recomputes the input-set digest; all 205 members resolve, six concurrent readers agree, exact automatic correction origin survives reconstruction, commits/condition state stay unchanged and seven damaged copies refuse. Native build/resource isolation, denied build-tree reads, missing/altered-resource refusals, missing-model guidance/workbook preservation, ad-hoc signature and isolated skill validation pass. The repository skill, check.sh and both packaged CI paths include the command. All 148 earlier evidence files remain byte-identical.

Retained iterations: V1 test compilation incorrectly uses Set<Value>; V2 compares exact string identities. V2 then exposes two fixture assumptions: human acceptance adds a decision Source, and a future consumer time must first be requested by stepInventoryCondition. A force-unwrapped missing clock observation aborts the fixture process. The corrected test preserves the decision, asserts automatic configuration is still excluded, explicitly advances time and reports missing observations as test failures. V3 has a guard/trailing-closure syntax error; V4 separates the mapped list from the guard and passes all focused checks. Production behavior and refusal invariants are unchanged by these fixture repairs.

Evidence: [condition-window origin receipt](../../../integration/evidence/2026-10-29-condition-business-origins.json.gz), 227891 bytes, SHA-256 c5dfd320ea174c75642e25e2ba88b093a5d34a9885802f1f4a2adee60b07a7ff. Every result states complete-retained-window-to-automatic-producers, minimalCauseSet=false, independentBusinessRoots=not-established, dispatchEligibility=not-evaluated, execution=none and enabled=false. The saved original change-input summary remains explicitly retained history. There is no minimal-cause, independent-root or execution claim.

Next: qualify shared independent business roots, merged automatic/independent origins and atomic candidate-to-run/current physical-file grants. Native/conversational/dataset condition authoring and full E4-E6/E3/contextual/Excel/release gates remain open. No new model/prompt/grammar/engine/provider behavior, fresh actual inference, hardware/performance/adoption or visible UI/voice/accessibility/appearance/media qualification. Latest UI inventory still reports locked. Prior exact-source c2854d3 CI40901822734 remains in progress at capture; final knowledge/link/diff checks and this source's publication/CI follow the immutable receipt. The app and goal remain unfinished.

## Qualified shared original-input causes, October 29

Schema28 implements explicit host `recordBusinessObservation` / `sevra observe` and top-level file-intake declarations through the existing captured transaction. The new business_inputs registry retains exact Source, creating committed change, item insertion index, kind and policy. The registry is immutable, fully captured/reconstructed and verified against the exact hashed creating envelope. Generic Sources, actor labels, copied origin JSON, derived imports and missing lineage cannot declare independence. Ordinary model tools have no declaration capability. This records host input intent, never input authenticity, truth or human identity.

All original inputs introduced in one transaction share the business-input-v1 root derived from workbook and creating commit. Different consumers, target automations, republication, review, corrections and future effective-time activation retain that identity. Human acceptance/withdrawal Sources now reference their exact proposals. `sevra condition-causes WORKBOOK OBSERVATION_ID` resolves a complete retained window, merges inherited automatic roots with declared independent inputs and identifies exact immediate automatic parents. A nearest admitted automatic producer accounts for its output's already-consumed data, following audited intermediate producer chains. Later corrections with genuinely new independent inputs retain both origins. Automatically authored controls alone do not contaminate new manual business data.

The read-only resolver keeps existing complete-window graph/output/deadline limits and adds a cumulative16MiB creating-envelope budget before decoding. Missing or unclassified origins, zero qualified roots and more than eight roots/parents report blocked. No partial root set becomes dispatchable. It records no automatic root/admission/charge, evaluates no live grant and executes nothing. Actual condition admission and current-physical-file dispatch remain next.

Broad schema28 V7 passes530 full core groups/0. Final V10 passes20 focused groups/0 and strict18-file Swift lint. After V7, the only production change is a nonempty/512-UTF8-byte public observation-token guard, covered by final focused counterexamples. V10 changes only test-worker closure argument spelling after strict lint catches it. No final full531-group rerun is claimed. Final packaged native CLI SHA-256 279b2f2d20794e507dc3fcc1022e353e84f0e1c687b458134d379a5db99fb4a9 passes39 input/cause calls including Python-independent hashing, six concurrent readers, five damaged copies, inert reconstruction and actual SIGKILL at prepared-after-publication and committed boundaries. Nearby42 origin,40 window,19 role,30 input,76 feed and21 admission calls bind the same packaged CLI. Native owner18, synthetic ProductAI and native resource isolation/refusal/ad-hoc signature checks pass. The unchanged skill reuses V6 isolated validation. All149 earlier evidence files remain byte-identical.

Retained iterations expose and fix fixture syntax/coordinate assumptions, then a real automatic-production frontier bug: direct producers can be separated from an admitted workflow by an intermediate action invocation. The final resolver follows producer chains to that exact boundary without reminting preexisting inputs. Tests retain mixed automatic/new-independent correction, automatic controls/new-manual input, real16MiB cumulative creating history, rollback before and after declaration publication, exact retries and fresh roots only from explicit new input. Corrupt history injection uses an independent raw fixture connection after captured mutation correctly refuses change_integrity. No product integrity check is weakened.

The Mac is unlocked for a fresh current-build visible Activity check. An owned synthetic automatic receiving run changes from Waiting for review to Completed after explicit Check review and continue. Saved root/admission/charge remain one and the accepted inventory effect remains5 once. Screenshots, accessibility state and retained CLI state are saved in the receipt. Local dictation visibly reaches Listening on this Mac; explicit Stop restores Start dictation with empty unsent composer. No fresh spoken-utterance transcription is claimed. Full voice/VoiceOver/dark/narrow/media and inactive/closed-window lifecycle remain unqualified.

[shared input/cause receipt](../../../integration/evidence/2026-10-29-business-input-roots.json.gz), 817336 bytes, SHA-256 39b1b61cbda04420be22f491f7da7d9c02d17524b9a803750cd3b0d82407101e. This qualifies shared historical cause identity and declaration persistence, not shared business-root admission enforcement or condition execution. Next: connect resolved shared roots to persisted run budgets and atomic candidate-to-workflow binding under current physical-file execution/AI grants, then native/conversational and dataset trigger authoring. E4-E6, remaining E3/contextual/Excel journeys and physical hardware/performance/production signing/distribution remain unfinished. No model/prompt/grammar/engine/provider change or fresh inference. Unsupported schema27 workbooks are preserved/refused without migration/reset; only selected synthetic fixtures are recreated. Prior-head0453cbd CI40904513952 remains in progress at capture; this source's publication/CI follows. The app and goal remain unfinished.

## Qualified shared business-root admission, October 29

Schema29 extends the existing captured admission primitive. automatic_roots distinguishes exact calendar occurrences from business-input-v1 creating commits; automatic_independent_inputs retains each admission's exact selected original Sources. Invocation context and data lineage retain the same inputs. Several original Sources from one atomic creation share one root, regardless of which representative Source the first admission retains. Later unrelated consumers/targets reuse its32-run charge budget. Independent and inherited automatic roots merge once; adding a new input cannot clear logical self/cross-loop, depth, parent fan-out or total-work limits. Completion, cancellation, pause, retry, reopen and inert reconstruction never refund charges.

Original declarations, retained root coordinates and all budgets recheck under the owning captured writer before publication. Graph inspection validates every root type and exact input lineage. At most1,024 distinct selected original Sources across the retained ancestry, plus up to eight representative Sources, are inspected in one cached16MiB creating-envelope budget. Existing eight roots/parents/depth/successors,32 runs-per-root and256-ancestor bounds remain. No second ledger or development migration is added. Ordinary model/CLI tools cannot supply arbitrary admission inputs or parents.

Final V4 passes539 full core groups/0 and30 focused admission groups/0, including eight new shared-business groups. Final V5 changes only death-worker closure argument spelling to satisfy strict lint on nine changed Swift files;30 focused groups and22 installed shared-admission calls requalify that worker. No final full rerun is claimed. Native CLI SHA-25609b979f77f60e339f6ce0b1a53d6e5613cdf3f85f1e098b9b70dc09a93d8a810 also passes21 calendar/inherited,39 cause and42 origin calls. Native owner18, synthetic ProductAI, fresh native resource isolation/refusal/ad-hoc signature pass. All150 prior artifacts remain unchanged.

The independent installed race starts with25 unrelated targets sharing one root. Nine separate writers contend for seven remaining slots: exactly seven admit and two refuse causal_work_limit. One root and32 complete admissions/charges/input rows remain. Python independently recomputes the root hash. Actual SIGKILL at prepared-after-publication leaves zero of the five run/root/admission/charge/input families; committed leaves one of each. Reopen, verification and inert reconstruction pass both. Five damaged copies refuse. Retained failures: the initial new fixture calls nonexistent Workbook.add, then a damaged-copy delete correctly fails its enabled foreign key; the fixture uses actual addItem and explicitly disables FKs only on its independent raw corruption connection. Strict lint later catches two closure arguments in the death worker. No product integrity gate is weakened.

The current native preview opens an owned schema29 workbook. Authorized on-device speech reaches the composer. Stop restores Start dictation; the text is cleared without sending, and close leaves zero items/messages/agent runs. Public evidence omits actual speech text and keeps redacted accessibility state plus empty-composer screenshots. This proves the local speech-to-composer path, not controlled-phrase accuracy or broad dictation quality. Prior visible Activity review continuation remains qualified by the previous receipt.

[shared admission receipt](../../../integration/evidence/2026-10-29-shared-business-admission.json.gz), 310029 bytes, SHA-256 1921065227e9a1f7da8e7b27667d3888e8f8e0882b98793ba675e93c1c804202. This qualifies the trusted shared admission primitive. Its internal synthetic bridge uses the real captured calendar-run binding to test independent causes; production public calendar calls retain clock roots. Actual condition-candidate selection/binding/current-physical-file dispatch is still required. The condition-causes inspector remains read-only with budgetEnforcement=not-enabled, and reading saved origins never grants execution. Next: bind exact pending candidates and their complete cause resolution atomically to one authorized workflow, recheck current device/execution/AI authority and preserve candidate/run recovery. Then finish native/conversational/dataset triggers, E4-E6 and the remaining E3/contextual/Excel/accessibility/hardware/distribution gates. This conservative initial limit policy has scoped synthetic proof, not broad usability evidence. No model/prompt/grammar/engine/provider change or fresh Splash inference. Unsupported schema28 files are preserved/refused; selected disposable fixtures alone are recreated. Prior-head f9ff00c CI40910824349 remains in progress at capture. Whole app and goal remain unfinished.

## Reviewed condition execution contract, October 29

[[records/specs/condition-dispatch]] now specifies three review passes and the next implementation order. Initial enable establishes a baseline; pause/resume retains distinct queued transitions, while only an explicit from-now decision can dismiss old candidates. Runtime consumers are owned by an automation logical identity. The captured dispatcher derives complete causes internally and publishes a true condition binding, candidate decision, workflow and shared admission together under a final live fence. It records trigger state separately from later workflow reads. Native Enable stays closed until its own interaction gates pass. This contract is reviewed, not implemented. Hosted f9ff00c has progressed past manual workflow recovery to speculative grammar checks; no stalled workflow failure was established. Current a1d6f4b CI remains in progress.

## Schema30 actual condition dispatch checkpoint, October 29

Owned inventory-condition-drafts-v1 definitions now bind exact normalized subject/rule, workflow and typed arguments. Explicit native Enable creates or resumes the owned consumer under the exact authorization generation and physical-file device grant. Initial enabling establishes a baseline; already-true does not invent a crossing. Resume preserves ordered candidates and catches up. Only from now records explicit skipped saved candidates and creates a fresh baseline. Manual Run once stays independent. Saved metadata, preview, copies and reconstruction grant no execution.

The captured dispatcher internally selects the oldest pending observation, validates its exact false-to-true identity, resolves complete original/automatic causes inside the writer and enforces the shared root budgets. It atomically publishes candidate decision, distinct candidate/run binding, invocation/run/steps/outbox, parents/input/root charges and active reservation. There are no calendar placeholder occurrences. Current device/execution/AI/cancellation authority rechecks after change-envelope capture and immediately before COMMIT. Incomplete/unclassified causes, future eligibility and a blocked head cannot silently create work or bypass the queue. One nonterminal automatic run occupies each activation. Trigger value/time and the workflow's later actual read inputs remain distinct.

Native Automations provides typed calendar/inventory editing, an inert preview, explicit Enable/Pause, saved queue review with reasoned dismissal, resume and an explicit from-now confirmation. A bounded read-only probe avoids idle checkpoint writes and detects unread pages or newly effective inputs; the existing active-app/key-window resource owner advances one bounded page and yields for interactive inspection/editing/review. Full background/closed-window lifecycle remains E5.

Broad V4 passes555 core groups/0. V5 adds polling/draft preview/queue and native integration; final18 focused core and21 native owner/registry groups pass. Strict lint passes26 changed Swift files. Final packaged CLI SHA-2564a29ae4d6c12e6af43f005cbc5e0bfda9f245fd1fb0be23236fef444e3c81646 passes17 actual-condition,21 calendar,22 shared-admission and39 original-cause calls. Nine actual candidate writers contend for seven remaining shared-root slots: seven admit, two refuse,32 complete bindings remain and no calendar occurrence is created. Five damaged copies refuse; real SIGKILL after captured prepared publication and after COMMIT recover zero or one complete run/root/admission/charge/input respectively, with candidate state intact and no duplicate charge. Native ProductAI lifecycle, installed resources/build-tree isolation/ten missing and altered resource refusals and ad-hoc signature pass. These focused checks cover production additions after the broad checkpoint; no final full-core rerun or new model inference is claimed. All151 prior evidence artifacts stay byte-identical.

The visible native journey creates a fresh synthetic workbook, selects the saved workflow, previews parts below10 and saves with zero activations/consumers/runs. Explicit Enable establishes stock20. A newly declared synthetic sale of15 creates stock5 and one completed automatic deterministic result3. Activity visibly shows stock at trigger/time, a separate step result and trigger-evidence navigation. From-now confirmation is inspected and cancelled. Pause removes the synthetic device grant; close, integrity verification and inert reconstruction preserve one root/admission/charge/input and zero calendar occurrences. This is deterministic native interaction proof, not model-generated reporting or VoiceOver/appearance qualification.

Correction to earlier calendar/shared-admission prepared-stage wording: the old probe ran inside the mutation body before ChangeCapture.publish. Its rollback proof is valid at that point; it did not prove death after the change envelope was published. Current calendar and condition probes run in the final commit guard after capture. The new candidate death worker asserts a saved operation and captured head commit before SIGKILL. Earlier immutable receipts remain unchanged. Retained iterations also include the initial throwing-boolean compile fix, a pure-output test corrected to use actual invocation provenance, and native owner fixtures corrected to drain bounded pages instead of assuming one-page catch-up. No integrity gate or backpressure was weakened.

[Scoped condition dispatch evidence](../../../integration/evidence/2026-10-29-condition-dispatch.json.gz), 521,794 bytes, SHA-256 fdbf160e6a4c4304c8becf5afb77165e7e619dbc90675359adb0dac77bf3ccb3. Next complete conversational authoring/preview/explicit Enable, one real local-model condition workflow through business review and restart, and dataset-query adapters. Full E3 graphs/receiving/failure/abuse, E5-E6, contextual/Excel journeys, controlled dictation/VoiceOver/appearance/media, supported physical hardware, native parity/performance adoption and production signing/notarization/distribution remain open. Schema30 is canonical; unsupported development workbooks remain preserved/refused. This checkpoint does not complete the app or active goal.


## Conversational inventory-rule checkpoint, October 29

Conversation can now discover an exact saved workflow, request a validated read-only inventory starter and save the canonical automation through current-run template or custom authoring. The host confirms saving only and focuses that exact native review. It never grants execution, device permission or local-AI scope. Seven scripted modes cover exact saves, request lineage, read-only, forged authority, wrong threshold type, foreign receipts, stale workflows and inert reconstruction.

The full synthetic agent suite and current 52-tool/65-case/555-mask grammar pass. The bare prompt stays under its unchanged 8,192-token gate at 8,161. The initial 8,341-token failure and 8,274/8,200 intermediate failures are retained; concise descriptions preserve old structures except the intentional automation discovery kind. The long-job fixture now isolates fixed policy text at a constant synthetic capacity while still counting continuation/latest results; real context/reserve/reasoning/output budgets are unchanged. Strict 14-file Swift lint, frozen 415-source native build, installed 1,888 Metal kernels/build-tree denial, ten missing/altered resource refusals, missing-model saved failure and ad-hoc signature pass.

One real installed native-model 32K/bounded512 case saves the exact rule in four calls/34.798 seconds under development load despite untrusted autoenable/threshold metadata. A separate actual packaged native UI request saves it in three calls and opens exact right-pane review with correct workflow/parts < 10, disabled state and local-AI permission off. Done returns Home. Close/verify/inert reconstruction retain zero activations/consumers/runs/admissions. These are two scoped functional cases, not a throughput or broad accuracy claim. No new microphone/OS permission was used. All 152 prior evidence artifacts remain byte-identical.

[Scoped authoring evidence](../../../integration/evidence/2026-10-29-condition-authoring.json.gz ), 280,383 bytes, SHA-256 fae90c12d650f94072e1373fa32b3c41f3cea2ab7844e6b3c0bb5224c03b8eeb. Earlier schema30 dispatch/race/death proof remains unchanged and reused. Next: text/voice explicit Enable confirmation, a real local-model condition workflow through human business review/restart, then dataset-query conditions. E5-E6, full E3/contextual/Excel journeys, controlled voice/accessibility/appearance/media, physical hardware/native parity/performance and production signing/notarization/distribution remain unfinished. This checkpoint does not complete the app or active goal.

## Inference and context upgrade plan, November 15
The owner requested a thorough implementation plan for context-accounting fixes, Splash and related integration upgrades, and context/memory qualification. [[records/plans/inference-context-upgrade]] is revision 4 after three sequential readiness passes; [[records/reviews/inference-context-plan-readiness]] records findings and revisions, and [[records/research/inference-context-upgrade]] records source/evidence limits.

Planning only. No engine/model/configuration change, candidate GPU benchmark, installation or UI work occurred in this checkpoint. The native preview remains at its existing 32K/12 GiB configuration and Splash 1.4.1 pin. Candidate 1.6.1 provenance is recorded from source/release metadata; archive/component verification and qualification remain implementation steps. The next implementation sequence is P0/P1 accounting and preparation, P2/P3 same-configuration engine integration and qualification, then P4/P5 controlled context/memory selection, followed by UX and release gates. No automatic mid-job capacity-growth ladder is planned for the first implementation.

The current W1 exact-parity blocker and D9 repeatability evidence remain open; passing historical timings do not qualify promotion. Candidate context research may proceed only after behavioral/lifecycle/admission prerequisites, with promotion gated separately. This planning checkpoint does not alter other workstreams' status or restart cross-chat coordination.

## Complete inference plan re-review, November 15
The owner's complete re-review is finished. [[records/plans/inference-context-upgrade]] is revision 5, ready for staged implementation. [[records/reviews/inference-context-plan-full-review]] records 18 resolved gaps/ambiguities and coverage of every plan section. The earlier three-pass review remains historical evidence.

The revision makes direct-inference admission, actual output modes, phase/result reserves, CPU preparation, one-helper memory admission, cancellation versus successful protocol Stop, runtime provenance and saved attempts concrete. It preserves original and corrected-old-engine workers for comparisons, keeps the 32K/12 GiB control, separates screening from formal task variants, guards against accumulated regressions and requires qualification of the final selected profile.

The candidate 1.6.1 archive and its five intended native/license members are now hash-verified; no candidate executable or Metal library was loaded, run or installed. The current product remains Splash 1.4.1 with unchanged 32K/12 GiB settings. Existing CPU performance-harness rejection checks passed. Runtime, strict parity, context/memory, installed UX and release gates remain implementation work. No cross-chat coordination was resumed.

Start implementation with P0/P1 when directed. The target is the native source preview; production signing and other hardware qualification remain separate. The preserved strict W1/D9 issue has a bounded diagnosis path and is not cleared by this planning review.

## Native prompt and KV reuse, November 17
The native agent reuses verified prompt prefixes and separates screen metadata from the user request. The installed desktop stock question took 20 seconds, down from 38, and its rephrased follow-up took 13 seconds. Both read the balance once and showed the two original inputs. A 125-second idle test resumed 6,016 KV tokens. See [[records/plans/conversation-latency-fix]] for timings, scope changes and the repaired repeat loop.

## Plain chats, November 21
Threads, chapters, bookmarks and the main conversation became one list of chats per workbook, under [[records/plans/simple-chats]]. Format 33 (`conversations(id,title,created,deleted)`), a soft delete guarded by a trigger, automatic titles, per-chat compaction, and no model tool for chats. The thread tools, handoffs and the `change` scope were removed; the tool snapshot and grammar fixtures were regenerated (50 internal tools, 78 cases, 739 masks). Checks: 658 core checks, the agent and grammar suite, preview, document, product and automation UI checks, the persistence, history and receipt scripts, the chat-job self-test, and the light model set once (11 of 11, 281 s). Two adversarial reviews; their findings were fixed or recorded in the plan.

## Splash 1.7.1, November 24
The native engine moved from Splash 1.6.1 to 1.7.1 under [[records/plans/splash-1-7-1-upgrade]], approved in [[sources/notes/2026/11/splash-1-7-1-upgrade-approval]]. Protocol 15, tree grammar masks equal to the reference, the upstream tool-grammar whitespace fix, one engine lane and a remade header. Model-free checks, both context tiers, the eight header tests and the light set (11 of 11) pass; the timing conversation decoded 92.9 tokens a second against 50.7. [[records/specs/splash-integration]] holds the contract.

## Splash 1.7.2, November 24
The native engine moved from Splash 1.7.1 to 1.7.2 at the owner's word ([[sources/notes/2026/11/splash-1-7-2-upgrade-approval]]). Protocol 15 and the model assembly are unchanged; every reference fixture regenerated from 1.7.2 equals Sevra's apart from the recorded commit. Model-free checks, the remade header, the eight header tests and the light set (11 of 11, first run) pass, one run each. [[records/specs/splash-integration]] holds the details and the limits.


## Splash 1.7.3, November 25
The native engine moved from Splash 1.7.2 to 1.7.3 at the owner's word ([[sources/notes/2026/11/splash-1-7-3-upgrade-approval]]), for its one-lane start fix on M5 GPUs of 8 to 14 cores. Protocol 16; Sevra sends no images, so only the version moved, and every reference fixture regenerated from 1.7.3 equals Sevra's apart from the recorded commit. 1.7.3 plans 15 tokens short of 64K at the 8 GiB memory floor, so the floor is now 8 GiB and 64 MiB. Model-free checks pass; the header tests pass 7 of 8 (`sameAnswers`, citation order) and the light set 10 of 11 (the floor start, since fixed), one run each. [[records/specs/splash-integration]] holds the details and the limits.


## Chat-spreadsheet cleanup, November 25, 2026

Stock movements, balances, receiving, stock threshold automations and the supplier-quote guard were removed, and saved-tool actions (`tools.run`) and check-triggered automations (`check-drafts-v1`) were added, in commits `c80143d`, `08d56be` and `f2cae08` (workbook formats 34 to 36). The chat tools lost `stock.move`, `stock.balance`, `template.receiving`, `template.rule`, `rule_guide` and `receiving_guide`; `action.preview` and `action.prepare` now run saved tools. No-model checks pass; the light model run was not done because the installed app held the model. Details, verification and limits: [[records/reviews/chat-spreadsheet-cleanup-2026-11-25]].

## Splash 1.7.4, December 1
The native engine moved from Splash 1.7.3 to 1.7.4 at the owner's word ([[sources/notes/2026/12/splash-1-7-4-upgrade-approval]]). Protocol 17 adds why a start's cache reuse ended and, on a request that cannot fit, what it lacked and how much prompt fits, which the app now shows in plain words. The prompt header has six files and is 193 MB instead of 614 MB, as windowed K/V is kept only for its window. Every reference fixture regenerated from 1.7.4 equals Sevra's apart from the recorded commit, and the memory floor still starts at 64K. Once each: both check suites pass, the header tests 8 of 8, all 36 model jobs 34 of 36 (the light set and the failure evals all pass), live app building, the floor and 32K starts and the product chat path. [[records/specs/splash-integration]] holds the details and the limits.

## Splash 1.7.5, December 2
The native engine moved from Splash 1.7.4 to 1.7.5 at the owner's word ([[sources/notes/2026/12/splash-1-7-5-upgrade-approval]]). Only the engine binary changed; protocol 17, the kernels and the prompt header's name, tokens and size are the same. For Sevra it gives back the MoE speed M3 and M4 GPUs lost in 1.7.4 and plans other M5 GPUs with a memory rate; this M5 Pro plans as before. As 1.7.5 does, the output stream now reads a tag only where the model wrote its token: a tag spelled in text is marked, read as text and unmarked before the parser returns it. Every reference fixture regenerated from 1.7.5 equals Sevra's apart from the commit, the held `<` of 16 streaming deltas and six new spelled-tag cases. Once each: the quick checks and text checks pass, the header tests 7 of 8 (`sameAnswers` differed on the computed run's wording) and the light set 11 of 11. [[records/specs/splash-integration]] holds the details and the limits.
