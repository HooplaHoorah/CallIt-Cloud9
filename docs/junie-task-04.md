# Junie task 04 - Arcade initials on the Hall of Records

Read `.junie/guidelines.md` first. Changes go in `scripts/Main.gd`.

Today the board (`user://leaderboard.json`) is an Array of ints, top 5, saved in `_end_round`.
1. Change entries to `{"name": "ABC", "score": 1320}`. `_load_board()` must still read the old
   int format (convert each int to `{"name": "---", "score": n}`) so existing saves keep working.
   Update `_leaderboard_text()` and every other reader to the new format
   ("1.  ABC   1320").
2. When a human (not bot/demo) score makes the top 5, show a three-letter initials entry on the
   results screen before the award line: three big letter slots (96 px, GOLD), the active slot
   underlined/pulsing. Controls: Up/Down or W/S change the letter (A-Z), Left/Right or A/D move
   between slots, Enter/Space confirms; clicking/tapping a slot cycles its letter, plus an OK
   button. Default "AAA". 2-player: if both qualify, P1 enters then P2, each labelled
   "PLAYER 1 - NEW RECORD!" in the player's colour.
3. 12 s with no input auto-confirms whatever is shown (booth line must keep moving).
4. While entering, the results/bumper idle timer and PLAY AGAIN must not fire. After confirm,
   save, refresh the board text, and continue the existing results sequence (award line, music).
5. Keep the input lock (`results_ready`) behaviour and the award cards working.

List every change with line numbers when done. Do not commit.
