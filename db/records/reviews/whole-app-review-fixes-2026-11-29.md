---
type: review
id: 01m8n9kxyq9yfc0c3cctjztrs4
created: 2026-11-30T03:57:43.255310+00:00
updated: 2026-11-30T04:32:02.059010+00:00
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

These were found and are not changed. Each is a design choice, needs the owner, or could not be fixed safely without the model or another Mac.

- **Comparing decimals for equality** compares binary numbers. The guide says to round first.
- **sql changes at most 5,000 rows of a table in one call**, at about 3 ms a row, because each changed row is saved with its history. The guide says so.
- **A reply given as general knowledge is not checked for figures**, and a comparison such as "Oak is cheaper" is not held to a query when no table was read. Checking them would refuse ordinary answers that hold a number, and that trade was not tried against the model.
- **Undo reaches the latest change to each table.** An earlier change cannot be undone after a later one, and the refusal says to put the values back with sql.
- **A file whose name holds the search words ranks first**, and its text is returned as written. Document text is treated as data, which the planted-instruction job checks.
- **A text-only Excel sheet with an unstyled header** imports with the header as a row. The single Excel import plan describes the rule.
- **An automation runs the exact tool version it was saved with.** After the tool changes it stops until saved and enabled again; the save now says so, but the stopped run still has to be dismissed by hand.
- **A check's tool cannot be told which rows are new.**
- **The model job for removing a document** still cannot finish through `sevra ask`, because removal there has no person to confirm it. `sevra tool` and MCP can remove.
- **Model files a later model replaced** stay under `Models/.snapshots` until deleted by hand. Build and run says where.
- **"Verify model files"** downloads again what is missing or changed; Settings now says so, but it does not ask first.
- **The header and the disk cache quota** were sized for the earlier model. The header is about 0.6 GB for Inkling. The owner decides whether that size and the 8 GiB quota stand.
- **Header making on a Mac with less than 48 GB** follows the app's own memory rule now but was not run on such a Mac.
- **Inkling's slow calls** (one call in a batch taking 10 to 25 times longer) are not explained. The longer per-call limit keeps a slow call from ending the request; it does not make it fast.
- **Four model jobs have never run on Inkling**: `defaults.home_counter`, `defaults.log_visit`, `defaults.mark_paid` and `defaults.stock_overview`. There are 36 jobs: 11 in the light set, 4 failure evals and 21 others, of which 17 ran once on November 29.

## Build and model check
- **Build:** `scripts/build_native.sh` on the fixed source. The instructions changed, so the prompt header was made again: inputs `e815467b`, 6,012 tokens, 611 MB. The first try was refused by the memory check, 7.4 GB reclaimable against the 17 GB a load needs, and the build ran once memory was free. Nothing was overridden.
- **Install:** `scripts/install.sh --no-build`. The installed app's executables carry the same UUIDs as `output/native` (`A716954F-E609-3E4A-871C-CF68F0814546` for the app), and `sevra header status` reports the header present. `scripts/check_install.py` passed.
- **Light set, one run, on the build before the last wording change:** 10 of 11, evidence in `integration/evidence/2026-11-29-review-fixes/light/`. `draft.change` failed: asked for a draft, the model sent the UPDATE without `draft` and with a stray `tool` field, twice, and the host closed the request. Nothing was applied, and the reply said so and ended as interrupted. This is the slip the eval audit had already seen on Inkling: a call's fields are written in name order, so a model that starts with `statements` can no longer add `draft`. The refusal now says to start the call with `draft: true` and leave `tool` out. The job was not run again, under the one-run rule, so whether the new wording is enough is not known.
- **In the installed app, once, on a scratch workbook:** a cell was changed, Tab pressed and the next cell typed into at once. The second editor stayed open through the first cell's save and both values were saved. The other interface changes (queue, Settings download, rename, Home's automation row, the Tools list button) were built and compiled into the catalog but not exercised by hand.
- **A real kill:** a two-table move of 1,500 rows was killed with SIGKILL between its steps, leaving 500 rows in one table and none in the other. After the mark aged, the next sql call found 2,000 and 0 again, and `verify` passed.
- **Not pushed.** The commits are local on `main`.
