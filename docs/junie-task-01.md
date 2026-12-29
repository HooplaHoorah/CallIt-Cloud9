# Junie task 01 - Polish batch for web build v9

Read `.junie/guidelines.md` first. Make these changes in `scripts/Main.gd`:

1. **"TIME!" voice + buzzer.** In `_end_round`, right where `_flash("TIME!", RED, 1.2)` runs,
   also play the current Caller's line `caller_time` (use `caller_voice`) and the sfx `sfx_buzzer`.
   The audio files may not exist yet: load them the same way other cues are loaded and skip
   silently if missing. The buzzer should not cut off the voice line (use the sfx player, not `_vo`).
2. **Archivist overlap.** On the title screen the Archivist art overlaps the
   "REAL CLOUD9 CALLS" deck button (`btn_deck`, placed at (680, 720), 560x70).
   Move whichever element needs moving so they never overlap at 1920x1080, keeping the layout balanced.
3. **Smaller browser window.** The itch.io embed will be 960x540. Check that all text stays
   readable at half scale (minimum font size about 28 at 1080p); raise any smaller font sizes.
   Keep `window/stretch/aspect` at "keep".

When done, list every change you made with line numbers, and do not commit; Richard reviews first.
