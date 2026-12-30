# Junie task 05 - First-round "how to play" moment

Read `.junie/guidelines.md` first. Changes go in `scripts/Main.gd`.

Before the first card of a round (after the countdown/GO, before `_next_call` shows card 1),
show a 3-second overlay over the game board:
- Line 1 (64 px, white): "CALL IT BEFORE THE REVEAL."
- Line 2 (40 px, GOLD): "Long shots pay more · Streaks multiply · 60 seconds"
- Line 3 (36 px, CYAN): solo "Left / Right or click" ; versus "P1: A / D    P2: LEFT / RIGHT"
- Semi-transparent dark panel behind it, fades in 0.2 s, out 0.3 s.
Rules:
- Show it on the first round after the title screen only; not on PLAY AGAIN rounds, not in
  playtest `auto` mode, and not in demo mode (task 03) if present.
- The 60-second round clock must not run while it is up (start the clock after it fades).
- Any key or click skips it.
- Add a `_log` line for it.

List every change with line numbers when done. Do not commit.
