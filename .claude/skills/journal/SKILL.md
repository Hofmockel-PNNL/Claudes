---
name: journal
description: Prepend a timestamped entry to journals/journal_<username>.md summarizing every Claude Code session in this repo since the last journal entry. Works for any user. Safe to run often or after a long gap — output format is the same either way.
allowed-tools: "Read Edit Write Bash(whoami) Bash(date *) Bash(ls *) Bash(python3 *) Bash(mkdir *)"
---

Generate a journal entry that summarizes work since the last entry. One file per user at `journals/journal_<username>.md`. Newest entries on top. Multiple entries per day allowed.

## Steps

1. **Resolve username**: `whoami`. Target file = `journals/journal_<USER>.md`.

2. **Ensure file exists**:
   - `mkdir -p journals`
   - If `journals/journal_<USER>.md` is missing, `Write` a new file with:
     ```
     # <USER> Journal

     Personal ledger. Prepend new entries to the top.

     <!-- Format:
     ## YYYY-MM-DD HH:MM
     Entry text.

     Multiple entries per day are allowed; each gets its own timestamped heading, newest on top.
     -->
     ```

3. **Find the last entry's timestamp**: `Read` the file and grab the first `## YYYY-MM-DD HH:MM` heading below the format comment. That is `LAST_TS`. If no prior entry exists, treat `LAST_TS` as the Unix epoch (capture everything).

4. **Locate session transcripts** for this repo:
   - Base: `~/.claude-incubator/projects/` (fallback: `~/.claude/projects/`)
   - Repo dir-name: slug the absolute repo path — replace `/` with `-` and strip the leading `-`. Example: `/Users/alex/code/Claudes` → `-Users-alex-code-Claudes`.
   - Transcripts are `*.jsonl` files inside that directory.

5. **Summarize sessions newer than `LAST_TS`**: for each `.jsonl`, parse JSON lines. Pull first + last `timestamp` (UTC) and the first few non-tool user `message.content` strings. Keep only sessions whose `last_ts` > `LAST_TS` (compare in UTC). Convert timestamps to local time for the entry using `date`.

   Python one-liner for parsing (run via `Bash(python3 *)`) is the easiest path. Group each session as:
   ```
   - **~HH:MM local** — <1-line gist of user prompts / work done>
   ```

6. **Build the new entry block**:
   ```
   ## <YYYY-MM-DD HH:MM>   # current local time from `date '+%Y-%m-%d %H:%M'`
   Sessions since <LAST_TS or "inception">:

   - **~HH:MM** — <session 1 gist>
   - **~HH:MM** — <session 2 gist>
   ...

   Recurring themes: <1 line>
   ```

7. **Insert** the new block immediately after the closing `-->` of the format comment, with one blank line above and below. Use `Edit` — never `Write` — so prior entries are preserved.

8. **Confirm** in one line: new heading + file path + session count covered.

## Rules

- Never overwrite the journal. Always `Edit` (except step 2's initial create).
- Never rewrite or reorder existing entries.
- If no new sessions found since `LAST_TS`, skip the entry and tell the user — do not write an empty one.
- If the transcripts dir is missing, stop and surface the path checked.
- Keep per-session bullets to one line. Do not paste raw prompts.
