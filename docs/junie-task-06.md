# Junie task 06 - Mute button, gamepad input, match context check

Read `.junie/guidelines.md` first. Changes go in `scripts/Main.gd`.

1. **Mute button.** Small speaker icon button (use text glyphs that exist in the default web
   font, e.g. "SOUND ON" / "SOUND OFF" at 24 px, or draw the icon with shapes - no unicode
   symbols, they render as boxes on web) in the top-right corner, visible on every screen.
   Toggles the Master bus mute (`AudioServer.set_bus_mute`). Also toggle with the M key.
   Remember the choice in `user://settings.json`. It must not steal focus or trigger rounds.
2. **Gamepad / arcade stick.** Add joypad events to the existing InputMap actions:
   P1 = device 0, P2 = device 1. D-pad left / face button A(0) -> the left answer,
   D-pad right / face button B(1) -> the right answer; Start(6) or A -> start (1 player),
   Back/Select(4) -> start2 (versus). Update `_unhandled_input` so joypad button events are
   handled like keys (it currently ignores everything that is not InputEventKey), and so
   presses on device 1 count as P2 even if the action map overlaps. Initials entry (task 04)
   should also accept the D-pad if present.
3. **Match context.** `sub_lbl` already shows `card_data["context"]`
   (e.g. "Cloud9 Kia vs LYON · LCS - Split 3 2026 · Game 2"). Check it stays visible through
   the reveal and is at least 28 px; if it is hidden or smaller during reveal, fix that.
   Prefix it with "REAL MATCH: ".

List every change with line numbers when done. Do not commit.
