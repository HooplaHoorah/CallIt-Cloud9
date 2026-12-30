# AI Showcase: building CALL-IT! Booth Edition with JetBrains Rider and Junie

CALL-IT! Booth Edition is a 60-second Cloud9 booth game (Godot 4.8, GDScript) built by a one-person studio, Hoopla Hoorah. This page explains how JetBrains Rider and the Junie AI coding agent were used, and what that looked like in practice.

## The setup
- **JetBrains Rider** is the IDE for the project: editing the single game script (`scripts/Main.gd`), reviewing every diff, and committing/pushing through Rider's Git integration.
- **Junie** ran as the Junie CLI in the project folder, with a JetBrains AI licence.
- **Claude** (Anthropic) acted as producer and reviewer: it wrote the Junie task files, ran the game in Godot, checked the results with bot playtests, and made small review fixes.

## Project rules for Junie
`.junie/guidelines.md` holds the standing rules every task inherits, for example:
- never read, add to code or commit anything from `data_local/` or `data_demo/` (licensed GRID match data);
- bot autoplay must never save the leaderboard;
- voice lines go through one channel, and the game must not crash when an audio file is missing;
- keep changes small and do not reformat unrelated code.

## The task loop
Each feature was a written task in `docs/`, handed to Junie with one line:
"Do the task in docs/junie-task-NN.md. Read .junie/guidelines.md first."

1. Junie implemented the task and listed its changes, without committing.
2. The change was run in Godot and checked against a **bot playtest**: bots play full two-player games and write a timestamped CSV of every call, lock-in, voice line, sound and visual.
3. Anything Junie missed was fixed, either with a small review edit or a follow-up task.
4. The result was committed in Rider with the task file, so the history shows the task, the change and the fixes.

## The tasks
| Task | What Junie built | What review changed |
|---|---|---|
| 01 | "TIME!" Caller line and buzzer at the end of the round; moved the Archivist off the deck button; raised text to 28 px for a 960x540 web embed | The larger footer grew to three lines and was cut off; it was moved up and the splash art resized |
| 02 | Oracle / All Talk award cards from the tabletop game: deal, flip, stamp | Cards read too small in a real run, so it went back as task 02b |
| 02b | Bigger cards, a real rotated stamp that slams on, footer inside the card | Icon and title enlarged to brief size; stamp moved across the icon (like a rubber stamp) so the text stays readable |
| 03 | Attract mode: bots play a demo match when the booth is idle, any key returns to the title | Demo banner moved so it no longer covered the round clock |
| 04 | Three-letter arcade initials on a top-5 Hall of Records, with migration of old saves | Tested with a cleared leaderboard; no changes needed |
| 05 | 3-second first-round "how to play" overlay that pauses the clock | No changes needed |
| 06 | Mute toggle with saved setting, gamepad / arcade-stick input for two players, real-match context line | Label renamed to "REAL MATCH:", long names wrap instead of being cut off, larger sound button |

## What worked
- **Tasks written like tickets** (goal, exact sizes and timings, hard rules, "list your changes, do not commit") gave predictable, reviewable results in roughly 10 to 35 minutes per task, at about 0.1 to 0.15 credits each.
- **Standing guidelines** meant the data-licence rule never had to be repeated, and Junie never touched the licensed data.
- **The bot playtest** gave a fast, objective check after every task: a full two-round game, with every event logged.

## What we learned
- Junie works without the engine on its PATH, so it can't run the game itself. Pairing it with a reviewer who runs the build closed that gap.
- When Junie drifted from exact numbers in a brief (sizes, labels), a short follow-up task or a two-line review edit was faster than re-explaining everything.
- Keeping each task's file in the repo turned the AI work into documentation: anyone can read what was asked, see the diff and see what review changed.
