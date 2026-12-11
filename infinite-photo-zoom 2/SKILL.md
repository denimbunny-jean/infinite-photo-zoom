---
name: infinite-photo-zoom
description: Create or revise looping infinite-zoom videos from still photos, with nested pull-backs, composition-aware landing points, and optional music that loops with the picture. Use for photo montages with this effect or to fix their timing, direction, framing, or loop seam.
---

# Infinite photo zoom

- When a reference is supplied, sample several transitions. Measure the nearly full-screen frames, the width of the outgoing inset at the next handoff, and intermediate widths over time. Match the observed scale curve and the time between handoffs. Use the user's approved edit as the starting point for a revision.
- Establish photo order and canvas first. Match the original orientation and aspect ratio when requested. A portrait image with a 3:2 long-to-short ratio is 2:3 width-to-height. Preserve the requested opening photo and alternate people and scenery where the series allows.
- Start with the opening photo full-screen and the last photo already nested inside it. Each pull-back shrinks the full-screen photo into the next photo along a straight line. Its own earlier inset fades early in the move. Give each full-screen composition a short beat to read, then ease into and out of the pull-back without a long freeze. Carry the last photo into the first using the same geometry.
- Place each landing point in the receiving photo. Alternate directions where the compositions support it. Use architectural openings, foliage, or the center between rails as natural landing areas. Check the entire footprint of the inset against faces, hands, door frames, pillars, and other key details. For this style, about 1.9 seconds per photo, a 0.15-second settle, and insets around 19–22% of frame width are useful starting values when a reference gives no better measurement.
- When the user wants music to loop, inspect the recording for repeated playback or truncation. Match beat phase and harmony across internal edits. Put the export boundary inside continuous audio, without an ending fade or a new opening attack at the join. When the request changes only audio, copy the existing video stream.
- Inspect the settled photos and frames just before and after each revised handoff. Decode the final MP4 and review the last-to-first transition, ideally through two repeats with sound. Check for occlusion, motion jumps, silence, and audio clicks. State the actual dimensions, duration, and any material music edits.

See [rendering workflow](references/rendering.md) for the configurable macOS renderer and the optional PCM audio-loop helper.
