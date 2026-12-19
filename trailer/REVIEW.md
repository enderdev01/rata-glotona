# REVIEW: "Turno de noche" (render 2026-12-07)

Checked against SPEC.md on the delivered files (renders/rata-glotona-trailer-16x9.mp4, -9x16.mp4).

- Story: closing time -> the rat in the dark -> RATA GLOTONA on the first bite -> five verbs of real play -> boss K.O. on
  boss bar 3 (21.64 s) -> claim -> end card. Every game frame is captured from the Godot build (scripts/trailer.gd).
- Thumbnail (0 s): lit kitchen, rat, worker and burger readable.
- Hook end (3.5 s): lamps out, darkness x1.5, only the rat and the burger lit.
- Captions moved off the action (16:9 y=470); vertical copy cut to <=3 words to stay inside TikTok/Reels/Shorts safe zones.
- End card: GLOTONA red failed contrast over the lamp cone (1.37:1), now cream; red kept for the CTA and the title.
- Fixed during review: hit-blink flicker on the rat (P.inv) in every shot -> non-blinking `immune`; rat standing still
  after the K.O. and in the bite shot (1 s freezes) -> it keeps running; vertical hook still for 1 s -> the rat creeps.
- Measured, not heard: -14.3 LUFS integrated, true peak -2.5 dBTP, ffmpeg freezedetect: 0 frozen stretches (both).
- Lint: one warning left (6 timed captions in one scene file), kept so every caption stays in one editable place.
- Not checked: how it plays on a phone feed; whether the music bed suits the cut (no human listen yet).

## v2 (after "le faltan títulos e intros, no parece un tráiler final")

- Rebuilt with launch-trailer grammar from tools/build.py (one bar-locked clock): cold open with typed clock and lines,
  riser into a full-screen main title, six verb cards on the beat, streak stamps, world name plates, boss rule and boss
  roster, claim, two feature cards, end card. 51.67 s, both formats.
- Check: 0 errors/warnings beyond "timeline_track_too_dense" (kept: one editable file per section).
  Fixed in review: frame 0 empty (clock now on from frame 0), world subtitles under their read time (shortened),
  vertical titles in TikTok's right rail (stacked on two lines at <=540 px, text centre raised to 600 px),
  held cards reading as frozen frames (slow 1.05-1.08 push-ins).
- Measured, not heard: -14.0 LUFS, true peak -2.9 dBTP; freezedetect 0 stretches (16:9), one of 0.5 s at frame 0 (9:16).
- Not checked: a human listen of the music/effects mix; playback in a real feed.

## v4 (after "genera un nuevo trailer": tutorial, three new worlds, three new bosses)

- 55.0 s, both formats. Every game frame recaptured with the new character art.
- New: six world plates (half a bar each, "n/6"), a six-boss roster (El Gato held three beats, idle frames on the
  beats), real fights of the three new bosses with name + level plates, El Gato's K.O. on boss bar 7 (42.67 s).
- Fixed in review: boss sprites in assets/sprites were the old art (copied from godot/assets/sprites); 404 on
  boss3-5; a float-rounding overlap between adjacent boss clips; three captures froze mid-shot for no game reason
  (wcocina 42 frames, tension 56, streak 28; recaptured, and tools/encode.py now warns on runs over 10 identical
  frames); the game said "¡Venciste a El Gato!" (now "al Gato").
- The tutorial is not in the cut: it teaches what the verb cards already show.
- Measured, not heard: -14.0 LUFS, true peak -2.7 dBTP (both); freezedetect 0 stretches (16:9), one of 0.5 s at
  frame 0 (9:16, the cold-open clock card, same as v2).
- Not checked: a human listen of the mix; playback in a real feed.
