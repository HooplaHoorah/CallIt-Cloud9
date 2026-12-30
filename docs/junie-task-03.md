# Junie task 03 - Attract mode (bots play a demo match when idle)

Read `.junie/guidelines.md` first. Changes go in `scripts/Main.gd`.

Today: title idle 30 s -> `_run_splash()`; splash waits for a key. Bot play already exists for
playtests (`auto`, `_bot_play`, `_bot_one`), driven by `data_local/autoplay.flag`.

Add an attract/demo mode, separate from the playtest `auto` flag:
1. When the splash has been on screen for ~15 s with no input, start a 2-player **demo** round
   played by the existing bots (`var demo := true`). Reuse the bot logic; do not duplicate it.
2. During demo: show a pulsing banner at the top centre "DEMO  ·  PRESS ANY KEY TO PLAY"
   (48 px, GOLD, outlined) and keep VO/music/SFX at normal volume (the booth wants noise).
3. ANY key, mouse click or touch during the demo (any state: calling, reveal, results) ends it
   immediately: stop the round cleanly (timers/tweens/bots must not keep firing), stop VO,
   and go to the title screen. Do not let that same press also start a round.
4. Demo rounds never save to the Hall of Records and never write the playtest CSV.
   After a demo results screen, go to the HH bumper as normal, then title, then the attract
   cycle continues (title 30 s -> splash -> 15 s -> demo).
5. Playtest `auto` mode must keep working exactly as now (2 rounds, CSV, quit).
6. Add `_log` lines for demo start / demo interrupted.

List every change with line numbers when done. Do not commit.
