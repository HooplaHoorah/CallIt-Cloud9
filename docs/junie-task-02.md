# Junie task 02 - Award cards on the results screen

Read `.junie/guidelines.md` first. All changes go in `scripts/Main.gd` (UI is built in code).

## Goal
Bring the tabletop CALL-IT award cards into the booth game. The print cards (THE ORACLE and
ALL TALK) have this layout, top to bottom, on a cream face (#F6ECD2) with dark ink (#1B2B27)
and a rounded dark border:
- small dark pill tag "AWARD"
- round icon (use `res://art/award_icon_oracle.png` / `res://art/award_icon_alltalk.png`, 512x512, already circular with alpha)
- big bold title: "THE ORACLE" / "ALL TALK"
- one line: "Most Calls right." / "The boldest Call that missed."
- "AWARDED TO: <name>" and "DATE # <today, e.g. DEC 28 2026>" lines near the bottom
- footer: "CALL-IT! BOOTH EDITION" left, "<score> PTS" right

Booth restyle: keep the cream face and dark ink, but make the outer border Cloud9 navy
(#10203A) with a thin CYAN inner line. Card size about 290x395 at 1080p (print ratio 825:1125).
Every text on the card must be 28 px or larger except the footer (24 px is OK there).

Card back (shown before the flip): navy face, CYAN inner border, the `callit_wordmark` texture
and the small text "BOOTH EDITION".

## Where and when
Results screen (`_build_results` / the results part of `_end_round`):
- While the cards are shown, hide `res_board` (Hall of Records) and put the cards in that
  centre area (between the Archivist on the left and the QR card on the right, above the
  PLAY AGAIN button). Show `res_board` again only if it fits without overlap; otherwise leave it hidden.
- Versus: two cards side by side, P1 left / P2 right. Winner gets THE ORACLE, loser ALL TALK.
  Tie: both get THE ORACLE with a red "DEAD EVEN" stamp across the card.
- Solo: one centred card. THE ORACLE if the result title is "THE ORACLE!", ALL TALK if score is 0,
  otherwise THE ORACLE with the player's score (no stamp).
- AWARDED TO = "PLAYER 1" / "PLAYER 2" (solo: "PLAYER 1").

## Animation (keep the whole thing under 3.5 s, inside the existing results beats)
1. Cards deal in face down from below (about 0.3 s, slight overshoot).
2. Flip together (scale.x 1 -> 0, swap to the face, 0 -> 1; about 0.35 s total).
3. On the flip, play `sfx_stamp_slam` once and show a slightly rotated stamp on each card:
   "CALLED IT" (green) on THE ORACLE, "ALL TALK" (red) on ALL TALK, "DEAD EVEN" (red) on a tie.
4. The existing award voice line (arch_oracle / arch_alltalk_award / arch_tie) still plays after,
   as it does now. Do not add new audio files and do not change the TIME!/fanfare timing.

Add `_log("visual", ...)` lines for the deal, flip and stamp so bot playtests record them.
Bot autoplay (`auto`) must still finish two rounds and quit. Results input stays locked until
`results_ready` as now. Build the cards once and reuse them each round (no node leaks).

When done, list every change with line numbers. Do not commit; Richard reviews first.
