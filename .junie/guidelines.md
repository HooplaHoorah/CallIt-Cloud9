# Junie guidelines - CALL-IT! Booth Edition

- Godot 4.8, GDScript. The whole game is `scripts/Main.gd`; the UI is built in code (no scene editing).
- Base resolution 1920x1080, stretch mode canvas_items. Positions in code are in that space.
- Voice lines go through `_play(names, voice)` on the single `_vo` channel. `voice` is "m" or "f";
  a file named `x_f.wav` is the female take of `x.wav`. `_play` must not crash if a file is missing.
- Callers alternate per card via `caller_voice`; keep that behavior.
- Never add, read into code, or commit anything from `data_local/` or `data_demo/` (licensed match data).
- Bot autoplay mode (`auto`) must never save the leaderboard.
- Keep changes small and commented; do not reformat unrelated code.
