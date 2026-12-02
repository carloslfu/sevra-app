---
type: review
id: 01m8n9kxyq9yfc0c3cctjztrs4
created: 2026-11-30T03:57:43.255310+00:00
updated: 2026-11-30T06:10:36.633153+00:00
summary: What the ten-pass review of November 29 found, what was fixed for each finding and which limits stay.
title: Whole-app review fixes
---
# Whole-app review fixes, November 29, 2026

Authority: [[sources/notes/2026/11/fix-everything-from-the-review]]. The review itself was ten read-only passes over the app on Inkling 2 Mini, asked for in [[sources/notes/2026/11/whole-app-review-and-percentage-fix]]. This page lists what each pass found, what was changed and what stays a limit. The percentage fix that came first is in [[records/plans/general-chat-tools]] under "Percentage falls, November 29, 2026".

Every change was checked with the suites that need no model after its group: the core checks (254, 173 and 170 in three shares), the 81 agent checks, the sql and run tool checks, the extraction, automation, table, product, document, search, preview and Splash checks, the import journeys and the model-job self-test. How the installed build was checked is under "Build and model check" at the end.

## Tables and sql

- **A failed computed cell no longer skews queries.** A formula cell that could not be worked out reads as NULL in sql instead of the text "#ERROR", so averages, counts and filters leave it out.
- **The percent formula in the chat instructions** multiplies before it divides, so whole numbers no longer give 0.
- **Written numbers in a CSV are numbers.** `1,250.00`, `$980.50`, `(120.00)` and decimal commas in a semicolon file import as decimals. A column of plain 16-digit or longer codes stays text, so tracking and card numbers keep every digit and are found by lookup.
- **A numbering column refuses a number of 10^15 or more** instead of making its table unreadable.
- **Tool inputs:** a yes-or-no input is saved as 1 or 0, the same as SQL TRUE and FALSE. A number given for a text input is the text `1042`, not `1042.0`. A date input must be written YYYY-MM-DD, or YYYY-MM for a month.
- **`ALTER TABLE ... ADD COLUMN ... NOT NULL DEFAULT`** works on a table with rows: the column turns required after the call's own row changes fill it.
- **`round`** works on the number as written, so `round(2.675, 2)` is 2.68 and agrees with a computed column to the cent.
- **Seconds since 1970** from `unixepoch` and `strftime('%s')` are the real count. Written dates and times stay local, and seconds are shown as local time.
- **Removing a column that holds values asks first in chat**, as removing a table does. The actions `table.edit_schema` (archive with rows) and `table.change_rows` (more than 20 deletes) send the model to sql, where the confirmation is.
- **A sql call that saves in several steps is marked while it runs.** If the process dies between two steps, the next sql session takes the finished steps back, once the mark is older than three times the longest a call may run. When Stop interrupts a call, the take-back now runs with its own cancellation instead of the one Stop cancelled.
- **Undo of a call that made a table** is refused once later work has gone into that table, instead of removing the table with that work. The refusal of an earlier change's Undo says plainly that Undo reaches the latest change to each table.
- **Table names:** a title in another script gets a readable sql name, a name that is an SQL word gets a trailing underscore, and two tables with one title keep their names in the order they were made, so a saved tool no longer moves to the newer table.
- **Removed tables are in the Removed list**, whether removed by `DROP TABLE` or by the menu.
- **Stale Excel formulas:** when one call changes a table and reads it, and the table's Excel formulas recalculate on save, the result says the values read were from before the change.
- **A date or time the person wrote out** in their own message is kept as the fixed value when a view or tool is saved. Only a date the model wrote for "today" becomes `date('now')`.
- **The refusal of a repeated unique value** says how to swap two values.
- **A deleted row's number is never given to a new row.** The workbook keeps the highest number each numbering column has held, and a new row gets one more, from sql, a saved tool, a form or an app. Deleting the last row and adding one in the same call is recorded as a delete and an insert.
- **sql reads tables of up to 100,000 rows in all**, the size an import takes, up from 20,000. A table with nothing computed is read from its typed copy in one pass: 99,998 rows of six columns in about 3 seconds on the debug build, where 19,000 rows took 2.8 seconds before.

## What an answer may claim

- **A failed write is no longer hidden** by a later successful sql or script call: failures are matched by statement kind and table.
- **"There are none" is allowed** when a query that ran in this request supports it.
- **A reply that rests on evidence may state only figures something gave**: a result, a source it read or the request. Small whole numbers and years are left alone.
- **A read-only request** is recognized inside a sentence ("please don't change anything") and is not triggered by "No changes." as a remark.
- **A request that circles**, reading the same thing again and again, is closed.
- **Confirmations:** a change the person is asked to confirm is checked again when they confirm. If the rows changed and the same call would now do something else, nothing runs and they are told what it would do now. A typed "confirm" answers only the question just asked.
- **Endings:** a request that ends on an error lists what it saved before that and keeps its Undo. A request the host stopped ends as interrupted, so a waiting message is not sent after it and "continue" picks it up. The undo sentence is left out when changes came from several calls and no single Undo exists.
- **An Excel build started from chat** no longer leaves the outer request marked interrupted.
- **Citation choices** past the grammar's limit drop query input rows first instead of failing the request.
- **A refused tool call's result** is labelled with the chat tool's own name.

## Views

- A `view.edit` replace that writes `datasetID` drops the saved `query`, so "show everything" shows everything.
- A metric or chart bound to an archived table or a missing column says so instead of showing 0 or old numbers.
- A COUNT metric over a counting query is refused at save, and so is a chart or total bound to a table of more than 1,000 rows, with the query to use instead.
- A line chart adds up y for each x, as a bar chart does.
- A typed chart on Home follows its table through a change of shape.
- A metric or chart over a text or date column is refused at save.
- An AVERAGE shows six decimal places at most.
- Rename refuses a title another view has.
- The layout editor's image section saves.
- A metric that fails no longer keeps its last number beside the error.
- An earlier view version restores even when a tool it used has gone.
- The Tools list has "Add a button to Home", so a tool saved as a form has somewhere to be filled in.

## Saved tools and automations

- **Tool permissions follow the file**, not its path: renaming or moving a workbook keeps its tools enabled. App permissions moved the same way.
- **Saving a tool again, or undoing a save, no longer enables a tool** that arrived with a copied workbook.
- **A check automation that keeps starting itself** stops after three firings in a row with no outside change, and its page says so.
- **A check that finds more than 1,000 rows** is refused with what to do.
- **The alert placeholder refusal** catches `{0}`, `{row.part}`, `[part]`, `<part>` and `:part`.
- **The list of saved tools in a request** ends with "and N more" when it is cut.
- **Scripts read the Mac's local time** from `new Date()`.
- **An automation that fails before a run exists** shows on Home under what needs attention, in words for the person.
- **The schedule page** says a missed time runs within 24 hours and is skipped after that.
- **Saving a tool an automation runs** says the automation keeps the earlier version until it is saved and enabled again. The guidance says a tool a check starts gets no row values.
- **A view button keeps its Undo** after looking at another view.

## Import, search and export

- Search no longer returns a row deleted from its table or a row of a removed table as an ordinary hit.
- An Excel time is rounded to the second, so 10:00 is not 09:59:59. A whole number shown under an all-zeros format, such as a ZIP code, keeps its zeros. Styled empty rows and columns are skipped.
- A scanned PDF page with a line of real text is read as a scan.
- A tab-separated file named `.csv` is read by its tabs. A CSV in UTF-16 or Windows Latin 1 is read and the import says so. A quote inside an unquoted cell is part of the cell. A blank line between rows of several columns is not a row.
- Making tables again from an original whose table was removed brings the table back.
- A text cell that begins like a formula is exported to CSV with a leading apostrophe.

## The app window

- A cell open in the editor stays open while the edit before it saves, and opens again with what was typed when the table reloads. A value committed while the table is held is saved in turn. An edit sent while a view button's tool runs is reported instead of dropped.
- A waiting message is never sent as the answer to a question asked after it was written, and one that cannot go returns to the queue, paused. With a question open, "cancel", "stop" or "back" typed in the box answers it. Retry sends a message with the selection it had.
- Closing Settings no longer cancels the model download. The start page drops its notice once Local AI is ready. Settings says when the files are ready but the prepared prompt is not.
- Rename waits for the move before the window opens the workbook again.
- Removing an app or an automation from the menu takes away this Mac's permission to run it, as chat's removal does.

## Mini apps and scripts

- An app that sends more than 16 changes in a second is paced instead of stopped mid-loop. A runaway loop is still stopped.
- Several large live results go out in turns inside the message limit.
- Engine limits read in plain words. An app's own text in a failure line is quoted and cut short. A script's log is capped by the host as well as by the script's console.

## Command line, MCP and installing

- `remove` and `restore` work from the command line and MCP for everything but an app or an automation. Opening a view or the review list refuses there instead of reporting success.
- Over MCP a change that empties, removes or mostly rewrites a table saves nothing and comes back for the user's confirmation; `confirmed: true` applies it. An outside agent's changes are recorded as an AI's, with the client's name. MCP answers batches, refuses a workbook that is not text and names a missing path. A button press from the command line is no longer recorded as a person's.
- The agent guide teaches the declared action shape, the error stream, the row limits, numbering, rounding, where an app can be saved from and what to do when another program named `sevra` comes first on the PATH. Refusals name the tools themselves.
- Making the prompt header sizes its engine by the memory free then, up to 12 GiB, and asks for the engine plus 4 GiB instead of a fixed 16 GiB. It looks for the model in the folder Settings names. A saved header made by an earlier tokenizer is made again, and earlier headers in the build cache are cleared.
- A model call gets time for its whole reply at the slowest decode recorded, so a long reply is not cut off at 180 seconds.
- The installer stops when Sevra is open, puts back an app a killed install left behind, and says which `sevra` is on the PATH. The uninstaller lists what it leaves.
- The model-job graders are tighter: the planted-instruction check, the form, script, overview and clarify checks, and refused answers now count as slips.

## Limits that stay
The first pass left fifteen items here. A second pass on November 29 and 30 fixed ten of them; they are listed first, with what changed. What is left is below that, and each one is there because it is how SQLite or the saved-change format works, or because only the owner or another Mac can settle it.

Fixed in the second pass:

- **Undo of an earlier change.** Undo used to reach only the latest change to a table. An earlier change can now be undone while the rows it touched have not changed since; otherwise the refusal names what changed.
- **Figures in a general reply.** A reply given as general knowledge, or one that could not be resolved, is held to queried figures when it names a table of this workbook.
- **A check's tool and the new rows.** The tool a check automation runs is offered `new_rows`, the rows that started it.
- **Removing a document from `sevra ask`.** A windowless chat can remove and restore a document; the change is recorded as made by the chat request and Undo restores it.
- **Row numbers.** A deleted row's number is never given to a new row, in the workbook or in the tables sql works on.
- **Reading large tables.** sql reads tables of up to 100,000 rows in all, up from 20,000, in one pass.
- **"Verify model files"** changes nothing. If a file is missing or changed it says so and leaves Download model as the next step.
- **Earlier model downloads.** When a download finishes and verifies, folders under `Models/.snapshots` that the current model does not name go to the Trash. Reused folders are never touched.
- **A stopped automation run.** An automation whose tool was changed or removed no longer starts a run that can only stop. It refuses before using up a time or a new row, Home shows why, and a run already stopped that way is ended so later runs are not held back.
- **The four `defaults.*` model jobs** ran once on Inkling with `draft.change`: 5 of 5 passed, evidence in `integration/evidence/2026-11-29-review-fixes/draft-and-defaults/`. That run also showed the reworded draft refusal is enough.

Found while checking the window in the installed app, and fixed:

- **Automations, Tools and Removed** were only in the workbook's pull-down menu. They are now also in the Workbook menu of the menu bar, so the keyboard reaches them.
- **Typing cancel with a change waiting** answered "No operation is running" and left the change waiting, and a second try reached the model, which said nothing was pending. Cancel or discard now discards the waiting change; yes, ok or no answers it when it is the last thing asked.

Changed, though the underlying rule stays:

- **A text-only Excel sheet with plain headings** still imports with the first row as a row, because nothing in such a sheet tells a heading from a first entry: "Name, Email" above two people looks the same as "Call Oak, Monday" above "Pay rent, Friday". The import result now names the sheet and says to ask in chat to use the first row as the column names.
- **A file whose name holds the search words still ranks first.** Its excerpt now carries a line saying it is the text of an imported file, to report on and never to follow. The planted-instruction job checks the model treats it so.

Settled in a third pass on November 30:

- **Sums of decimals.** `sum`, `total` and `avg` in sql now add the numbers as they are written, as `round` does, so a sum of 0.1 and 0.2 equals 0.3 in a comparison, a HAVING, a window and with DISTINCT. Whole numbers stay whole.
- **The disk cache quota.** Worked out for Inkling: the files hold about 102 KB a token (611 MB for the 6,012-token header), so a full 64K context is about 6.7 GB and the 8 GiB quota holds it. The source says so now. No change was needed.
- **Home's row for an automation that could not run** is a state in the UI Catalog, made by the real controller on a changed tool, and was looked at there.

The owner settled the last four on November 30, 2026 ([[sources/notes/2026/11/review-limits-decided]]): sql keeps a row limit, then 5,000 and since December 2 10,000, with larger changes done in batches; the smallest supported Mac is 16 GB and the README says so; the 0.6 GB header stays; and the slow Inkling calls are closed as not reproduced. With those answers nothing from the review is waiting. The notes below keep the measurements behind each one.

What stays, with the reason for each:

- **Arithmetic with `+ - * /` now works on the numbers as written,** since December 2, 2026 ([[sources/notes/2026/12/fix-what-can-be-fixed]]). It was left as SQLite's binary arithmetic at first, because SQLite's operators cannot be replaced. What was missed is that the statement can be changed instead: `ExactArithmetic` reads the model's statement and turns each run of operands joined by `+ - * / %` into calls of four functions that compute in decimal, as `round` and `sum` do. It is kept narrow so it cannot change a statement's meaning. It rewrites only a run it can read from end to end, between tokens that bind no tighter than arithmetic; an operand it cannot read spoils the whole run, never part of it. The statement as written is prepared first, so mistakes are reported from it and the result columns keep its names, and it runs unchanged if the rewritten one does not prepare or has a different shape. Whole numbers go through the same integer rules as SQLite (`7 / 2` is 3, overflow turns to a real, division by zero is NULL), which a check compares statement by statement with the rewrite off. Shown by the checks: `0.1 + 0.2 = 0.3`, `1.1 * 3 = 3.3` and `0.3 - 0.2 - 0.1 = 0` hold; `WHERE qty * unit_price <> line_total` reports only the row that differs; `GROUP BY qty * unit_price` groups equal products together; `1000000.1 - 1000000` is 0.1. What it leaves to binary arithmetic: an expression on an unquoted column named by an SQL keyword, and a `CREATE TABLE` or `ALTER TABLE` statement, whose computed columns the workbook's formula engine computes anyway. Numbers of up to nine decimals are computed as whole counts of a decimal unit, which gives the same result as the decimal path; 136 random pairs of each of `+ - * /` matched Python's decimal arithmetic, on the debug and the release build. Cost on the release build: 500,000 operations over a 100,000-row table add about 0.1 s to a 1.6 s query. The installed app has it: its executable carries the same UUID as `output/native`, `CBFF7DED-50EE-3046-9D10-40E4CD539343`, `scripts/check_install.py` passed, and the app's own `sevra` answers `0.1 + 0.2 = 0.3` with 1 and reports only the differing row. To install, an idle Sevra left open by another agent's finished check, holding only its check workbook, was quit.
- **sql changes at most 10,000 rows of a table in one call,** up from 5,000, since December 2, 2026 ([[sources/notes/2026/12/fix-what-can-be-fixed]]). What held it at 5,000 was one number: a save captured at most 64 MB of cells, and a changed narrow row captures about 3 KB, because its version, search text, lineage and event are saved with it. That limit is now 128 MB (`ChangeFormat.saveBytes`), which keeps the same room for rows four times as wide. On a debug build, on a scratch workbook of three small columns: 10,000 rows insert in 8 s with 1.05 GB of memory at the peak, update in 13 s with 1.45 GB, undo in 15 s with 1.4 GB and delete in 16 s with 1.8 GB; `verify` passed; 10,001 rows are refused with nothing changed. 20,000 rows were tried first: the insert took 17 s and 2.1 GB, and the update was refused by the 10,000-row edit limit of the table write path. On the installed release build (executable UUID `15CC1D9C-5386-38DB-90BD-708F9B23C949`, the same as `output/native`), through the app's own `sevra`: 10,000 rows insert in 6.3 s and update in 9.8 s, with the same memory, 10,001 are refused and `verify` passes. Memory is what keeps the limit at 10,000: the saved change is built whole before it is written. Going further means writing it in pieces or recording a row's history per change, which is the redesign the owner declined.
- **The header is about 0.6 GB in every build.** That is the model's own state for 6,012 tokens of instructions. Shipping it compressed was measured and does not help: the 607 MB file compresses to 534 MB. Only shorter instructions would make it smaller, and that is a choice about what the model is told.
- **Macs with less than 48 GB** were tried by having this Mac act as one: two settings lower the memory readings the app sees and never raise them. Acting as 24 GB with 14 GB free, the header was made in 20 s and two chat jobs passed at 32K of context on a 10 GiB engine. Acting as 16 GB with 13 GB free, the same two jobs passed on a 9 GiB engine, and with 12 GB free the header was still made. Calls took 8 to 15 s where the 20 GiB engine takes about 3. This shows the small-Mac path works; it does not show how a real 16 GB Mac's own chip and free memory behave, and the owner set 16 GB as the smallest supported Mac on that basis.
- **Inkling's slow calls** (one call in a batch taking 10 to 25 times longer) are still not explained. One cause was proposed and then tested away. The idea was that an engine started while the one before was still giving back its memory chose a small, slow size. Free memory sampled every 40 ms after a `sevra ask` process ended read 27.3 GiB from the first sample on: the memory is back before the process is gone, so the next process cannot start in that gap. The half-freed readings seen earlier were taken while the process was still shutting down. The wait added at engine start stays, because it is right when another Sevra is unloading at the same moment, but it is not the fix for this. What is known: one call of about 45 s and one of about 50 s in the first two light-set runs, in different jobs; none in the next two; a whole run about twice as slow right after a release build; and calls three to five times slower on 9 and 10 GiB engines. The calls of a slow job were the same calls, with the same slips, as in its fast run, so the reply was not longer; the engine was slower. While a 20 GiB engine runs, this Mac has about 6 GiB reclaimable left, and its own counters show it compresses and swaps often, so the Mac moving the engine's memory out and back is the next thing to look at. That is not shown, and showing it on purpose would be a memory-pressure experiment, which this Mac's rules do not allow without the owner. The job evidence now keeps each engine's size, each call's prefill, decode and reply size, and what the Mac compressed, swapped and read back during the job, so the next slow call can be read from its numbers.
- **A change that was undone no longer counts toward the large-change confirmation,** since December 2, 2026. A request keeps a count of the rows it has changed in each table, so that a large change split into small calls still asks. Undoing a call left its rows in that count, so doing the same two-row change again looked like four of six rows and was refused, with no way for the model to recover. The light run after the arithmetic change showed it: in `steps.script` the model changed two rows, undid them by mistake, and could not put them back. The count now remembers what each call added by its undo value, and both ways to undo take it out. An agent check covers it, with the count still crossing the line for what was not undone.
- **The light run after these changes,** one run on the build with exact arithmetic: 10 of 11, evidence in `integration/evidence/2026-12-02-exact-arithmetic/light/`. The one failure is the undo count above. No call was slow: the longest of 41 took 9.9 s and generated 713 tokens, and no job swapped. `steps.script` was run once more by name on the build with the fix, since its area changed, and passed in 2 calls (`steps-script/`). The installed app is that build, executable UUID the same as `output/native`.

## Build and model check
The first pass, November 29:

- **Build:** `scripts/build_native.sh` on the fixed source. The instructions changed, so the prompt header was made again: inputs `e815467b`, 6,012 tokens, 611 MB. The first try was refused by the memory check, 7.4 GB reclaimable against the 17 GB a load needs, and the build ran once memory was free. Nothing was overridden.
- **Light set, one run:** 10 of 11, evidence in `integration/evidence/2026-11-29-review-fixes/light/`. `draft.change` failed: asked for a draft, the model sent the UPDATE without `draft` and with a stray `tool` field, twice, and the host closed the request. Nothing was applied. The refusal was reworded to say the field order.
- **A real kill:** a two-table move of 1,500 rows was killed with SIGKILL between its steps, leaving 500 rows in one table and none in the other. After the mark aged, the next sql call found 2,000 and 0 again, and `verify` passed.

The second pass, November 29 and 30:

- **`draft.change` and the four `defaults.*` jobs,** one run: 5 of 5, evidence in `integration/evidence/2026-11-29-review-fixes/draft-and-defaults/`.
- **Build and install:** `scripts/build_native.sh` with 23 GB or more reclaimable each time, then `scripts/install.sh --no-build`. The header inputs did not change (`e815467b`), so the header was reused and no model was loaded to build. The installed app's executable carries the same UUID as `output/native`, `31C6B780-F0D0-30A5-B9E2-AECF93C9E727`, and `scripts/check_install.py` passed.
- **Checks with no model on the final source:** `sevra-checks` 254, 175 and 170 in its three shares, `sevra-agent-checks` 81, `sevra-automation-ui-checks` 22, `sevra-splash-checks` 39, none failing.
- **Light set, one run, on the installed final build:** 11 of 11, evidence in `integration/evidence/2026-11-29-review-fixes/light-2/`.
- **In the installed app, on a scratch workbook:**
  - A cell was changed, Tab pressed and the next cell typed into at once. The second editor stayed open through the first cell's save and both values were saved.
  - Rename: the sheet took a new name and the window reopened under it.
  - The queue: a second message sent while the first ran waited. When the first asked to confirm removing a column, the waiting message was paused, not sent as the answer. After the change was cancelled, Resume sent it and it was answered.
  - Typed cancel: discarded the waiting change, after the two faults above were fixed and the app rebuilt.
  - Tools, opened from the Workbook menu: a tool was enabled and "Add a button to Home" put its button on Home.
  - Settings: Verify model files was started and the window closed. Reopened, it showed "Model files are ready." Nothing was downloaded.
- **A changed tool's automation,** on a scratch workbook through the CLI: the first run completed, the tool was changed, and the next run was refused with "The tool log_reorder was changed after this was saved" and no run was left behind. The same case is a check in `sevra-automation-ui-checks`, which also holds that Home's reason is set and nothing is written.

The third pass, November 30:

- **Checks with no model:** `sevra-checks` 254, 175 and 170, `sevra-agent-checks` 81, the sql and run tool checks, none failing.
- **Build and install:** the header was reused again. The installed app's executable carries UUID `0FC13FD0-234B-3F7F-BAE4-FF66429C9185`, the same as `output/native`.
- **Light set, one run, on that build:** 11 of 11, evidence in `integration/evidence/2026-11-29-review-fixes/light-3/`, with each call's timings.

The fourth pass, November 30:

- **Two jobs back to back with free memory sampled:** both engines were 20 GiB, and the samples showed the second of release described under the slow calls.
- **Build and install** with the engine-start wait: UUID `90680769-434B-33B3-9969-9F3028349D20`, the same in `output/native` and the installed app.
- **Light set, one run:** 11 of 11, evidence in `integration/evidence/2026-11-29-review-fixes/light-4/`. The jobs took about twice as long as in the run before, in every job and before the first engine start as well, right after a release build; that is the Mac, not one slow call.
The fifth pass, November 30, with Sevra opened as the active app on the scratch workbook:

- **A cell edit while a view button's tool runs.** A tool made to take five seconds was put behind a Home button. The button was pressed, the table opened and a cell changed at once. The tool added its row and the cell kept the new value; nothing was lost.
- **Home's row for an automation that could not run** found a fault. An automation was enabled, ran once, and then its tool was changed. The Automations page gave the reason, but Home showed nothing: its attention section stayed hidden unless a draft, a run or an import also needed attention. That is why the catalog state, which also has drafts to review, had looked right. An automation that could not run now counts as attention and Home refreshes when it changes. On the rebuilt and installed app (UUID `2AC75CC9-E68B-3FCA-90C8-64D2A980DA0E`) Home shows "Reorder low stock. Could not run. The tool log_reorder was changed after this was saved…".
- **How it was done:** input to a cell needs real keystrokes and automations need Sevra active, so the app was opened in front rather than in the background. `sevra-automation-ui-checks` passes its 22 checks on the final source.
The sixth pass, November 30:

- **The engine-start wait** has a check with no model: readings of 8, 14 and 27 GiB settle on the largest engine after two waits, a steady reading waits once, and plenty of memory does not wait.
- **Acting as a smaller Mac:** the runs described under the limits, with `SEVRA_ACT_AS_MEMORY_GIB` and `SEVRA_ACT_AS_FREE_GIB`. 
- **Install:** UUID `2B4BA2FC-7148-319F-BF8A-F773CE69DC83`, the same in `output/native` and the installed app.
- **The slow-call explanation was tested and dropped:** one request with free memory sampled every 40 ms after its process ended. See the slow calls under the limits.
- **Not pushed.** The second to sixth passes' commits are local on `main`.
