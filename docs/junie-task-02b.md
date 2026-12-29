# Junie task 02b - Award card polish (review notes on task 02)

Read `.junie/guidelines.md` first. Task 02 works (deal, flip, stamp and bot logs all fire), but in
a real run at ~900x507 the cards read too small and cramped. Fix in `scripts/Main.gd`:

1. **Bigger cards.** Make each card about 380x520 at 1080p (keep the 825:1125 ratio). Lay out the
   results screen so two cards fit side by side in the centre without touching the Archivist
   (left) or the QR card (right). Move the result title/subtitle up or shrink the subtitle to
   make room; PLAY AGAIN may move down to y ~880 as long as it clears the legal footer.
2. **Icon much larger:** about 170 px diameter, centred under the AWARD pill, like the print card.
3. **Title:** THE ORACLE / ALL TALK at about 44 px bold dark ink, one line each.
4. **Description** at 28 px, allowed two lines, centred.
5. **Stamp is a stamp, not a text line.** Draw it as an overlay on top of the card face:
   a rotated (-12 deg) rounded rectangle outline (6 px border, no fill) with the word inside
   at about 48 px, green #2E9E4F for CALLED IT, red #D63A3A for ALL TALK / DEAD EVEN,
   at ~85% opacity, centred over the lower half. It should "slam" in (scale 1.6 -> 1.0 in 0.12 s).
   Remove the old in-flow stamp text line.
6. **AWARDED TO / DATE:** one line each, "AWARDED TO: PLAYER 1" and "DATE: DEC 29 2026", 28 px.
7. **Footer** must sit inside the card: "CALL-IT! BOOTH EDITION" left and "<score> PTS" right,
   24 px, nothing clipped (it currently spills outside the bottom-left corner).
8. Keep every other behaviour from task 02 (timing under 3.5 s, logs, autoplay, reuse of nodes).

When done, list every change with line numbers. Do not commit.
