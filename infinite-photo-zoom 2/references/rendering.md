# Render and review

## Picture

On macOS, compile with Swift and supply a local FFmpeg executable with libx264 support. All file names inside the JSON are relative to the JSON file unless absolute. The first element in `shots` is the opening image.

```json
{
  "width": 1280, "height": 1920, "fps": 60, "seconds": 5.7,
  "shots": [
    {"file": "a.jpg", "anchorX": 0.73, "anchorY": 0.28, "inset": 0.20},
    {"file": "b.jpg", "anchorX": 0.30, "anchorY": 0.40, "inset": 0.22, "hold": 0.16},
    {"file": "c.jpg", "anchorX": 0.56, "anchorY": 0.73, "inset": 0.19, "cropX": 0.48}
  ]
}
```

`anchorX` and `anchorY` locate the center of the **previous** photo in the current one, measured from the top left on a 0–1 scale. `inset` is the fraction of frame width at handoff. Set `cropX` or `cropY` when the default center crop cuts into the subject. `hold` is the full-frame settle in seconds and defaults to 0.15. The renderer distributes the total duration according to logarithmic scale travel. Rework the timing map if the reference has materially uneven shot durations.

```sh
swiftc -O scripts/render.swift -o /tmp/infinite-photo-render
/tmp/infinite-photo-render project.json output.mp4 /absolute/path/to/ffmpeg
```

Append a prepared audio file as the last argument to encode it with the video. On other platforms, keep the same choreography using an available compositor. Given receiving inset scale `s` and progress `p`, use `exp(log(s) * p)` as outgoing scale and divide by `s` for background scale. Project the inset and its contents in the same transform. At the handoff it should match the nested composition of the following shot.

## Music loop

Compare the start of the source with the recording's tail using waveform correlation if playback may restart in the recording. Use RMS/transients and repeated musical figures to locate beats and bar boundaries. Listen across candidate internal splices. Pick beat-aligned cuts with comparable harmony and a clean transition. Use only audio suitable for the requested edit.

Convert the source to PCM first. The optional helper is for a loop assembled using one or more backward jumps. Each splice is specified in playback order as source time at its center, the amount of time to jump back, and the crossfade width, all in seconds. The sum of jumps defines the unretimed musical period. Pick a start position the final segment can approach again in the source, and keep the target duration close to the period to limit pitch and tempo change.

```sh
ffmpeg -i source.mov -map 0:a:0 -c:a pcm_s16le source.wav
python3 scripts/loop_audio.py source.wav prepared.wav --start 4.0 --duration 7.5 \
  --splice 8.0 7.5 0.06
ffmpeg -i current.mp4 -i prepared.wav -map 0:v:0 -map 1:a:0 \
  -c:v copy -c:a aac -b:a 320k -movflags +faststart output.mp4
```

For video-only revisions, reuse the approved audio. Verify that the rendered first and last frames have the same composition and that the final decoded audio samples lead into the first samples without a silence gap or abrupt change. Hardware players may insert a delay when restarting a loop.
