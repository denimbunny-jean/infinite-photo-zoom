# Infinite Photo Zoom

A Codex Skill that turns still photos into a looping pull-back sequence. The current photo shrinks into a chosen spot in the next one, while its own inset disappears early in the move. The final shot leads back into the opening composition. Music can be edited to loop at the same boundary.

无限缩放照片剪辑 Skill。可以逐张指定小图落点、缩小比例和全屏停留时间，也可以把配乐剪成随画面一起循环的音轨。

## Try the included example

The bundled renderer uses macOS, the Swift command-line tools, and FFmpeg with libx264. The example uses three generated landscapes and runs without audio.

```sh
swiftc -O scripts/render.swift -o /tmp/infinite-photo-zoom-render
/tmp/infinite-photo-zoom-render examples/project.json demo.mp4 "$(command -v ffmpeg)"
```

Use a new output filename for a rerender. To apply the effect to your photos, copy the example configuration, replace the image paths, and choose a landing point in each receiving photo. See the [rendering reference](references/rendering.md) for the full format and the optional Python 3 audio helper.

## Use as a Skill

Install the repository folder as a Codex Skill, then invoke `$infinite-photo-zoom` with the photos, desired opening image, and an optional reference clip. The [skill instructions](SKILL.md) also describe the choreography for editors running on other platforms.

The audio helper uses manually chosen beat-aligned splices. The Skill can use a reference to guide tempo and framing, and individual landing points still need review.

The workflow was inspired by [Higgs Remake Skills](https://github.com/xwen111/higgs-remake-skills). This repository contains a photo-loop implementation and generated example images.

## License

The [use-only license](LICENSE) permits downloading, installing, and running the Skill to make videos. Distribution of the Skill itself requires separate permission, subject to the permissions provided by GitHub's terms.

可免费下载、安装和运行本 Skill 来制作视频。使用自有素材生成的视频不受本许可限制。Skill 本身的再分发按 [许可文件](LICENSE) 处理。

## What to expect after invoking the Skill

- **Reproducible effect.** With valid photos and configuration, the bundled renderer creates an MP4 with straight pull-backs, nested photos, and matching opening and closing compositions. Use the bundled example to check the setup.
- **Execution environment.** The agent needs local access to the images, a shell on macOS, Swift command-line tools, and FFmpeg built with libx264. Python 3 is required for the optional audio tool. The renderer was tested on macOS. Invoking the Skill alone does not supply these tools.
- **Editing choices.** Choose the photo order, receiving image landing points, and timing to fit the material. An audio loop requires a suitable track and beat-aligned edit points. Verify the result with your own assets before publishing.

调用 Skill 后，符合运行条件即可用附带脚本生成无限缩放 MP4。脚本负责原图缩入下一张、首尾接回。构图落点和配乐接点仍要按素材检查。随包渲染器需要 macOS、Swift 和带 libx264 的 FFmpeg。可选的音频脚本还需要 Python 3。
