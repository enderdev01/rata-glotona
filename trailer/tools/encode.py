"""Encodes the raw Godot captures (footage/raw/<shot>: 480x270 PNG frames, f.wav, track.json) into trailer clips.

assets/h/<shot>.mp4: 1920x1080, nearest-neighbour x4 (every game pixel stays a sharp 4x4 block).
assets/v/<shot>.mp4: 1080x1080, a 270x270 window that follows the rat (track.json, smoothed over 17 frames),
nearest-neighbour x4; the vertical film places it inside the platform-safe band. Both keep the game's sound effects (the trailer adds its own music).
assets/hc|vc/<shot>.mp4: close-ups that follow the rat in x and y (240x135 x8 = 1920x1080; 180x180 x6 = 1080x1080),
so the rat reads at phone size (about 300 px wide instead of 152).
Run: python3 tools/encode.py [shot ...]
"""
import json, os, subprocess, sys, tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "footage", "raw")
CW = 270  # square window inside the 270 px tall frame


def run(cmd):
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def encode(shot):
    src = os.path.join(RAW, shot)
    frames = sorted(f for f in os.listdir(src) if f.endswith(".png"))
    # a capture can freeze for no game reason (the window got paused): hitstops last at most a few frames
    prev, same, worst = None, 0, 0
    for f in frames:
        b = Image.open(os.path.join(src, f)).tobytes()
        same = same + 1 if b == prev else 0
        worst, prev = max(worst, same), b
    if worst > 10:
        print(f"WARNING {shot}: {worst + 1} identical frames in a row, the capture froze: record it again")
    wav = os.path.join(src, "f.wav")
    common = ["-c:v", "libx264", "-preset", "slow", "-crf", "14", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest"]
    run(["ffmpeg", "-y", "-framerate", "30", "-i", os.path.join(src, "f%08d.png"), "-i", wav, "-vf", "scale=1920:1080:flags=neighbor"] + common + [os.path.join(ROOT, "assets", "h", shot + ".mp4")])
    track = json.load(open(os.path.join(src, "track.json")))
    xs = [track[min(i, len(track) - 1)][0] for i in range(len(frames))]
    smooth = []
    for i in range(len(xs)):
        win = xs[max(0, i - 8): i + 9]
        smooth.append(sum(win) / len(win))
    with tempfile.TemporaryDirectory() as tmp:
        for i, f in enumerate(frames):
            left = int(round(min(max(smooth[i] - CW / 2, 0), 480 - CW)))
            Image.open(os.path.join(src, f)).crop((left, 0, left + CW, 270)).save(os.path.join(tmp, "v%05d.png" % i))
        run(["ffmpeg", "-y", "-framerate", "30", "-i", os.path.join(tmp, "v%05d.png"), "-i", wav, "-vf", "scale=1080:1080:flags=neighbor"] + common + [os.path.join(ROOT, "assets", "v", shot + ".mp4")])
    ys = [track[min(i, len(track) - 1)][1] for i in range(len(frames))]
    sy = []
    for i in range(len(ys)):
        win = ys[max(0, i - 15): i + 16]
        sy.append(sum(win) / len(win))
    for folder, cw, ch, size in (("hc", 240, 135, "1920:1080"), ("vc", 180, 180, "1080:1080")):
        with tempfile.TemporaryDirectory() as tmp:
            for i, f in enumerate(frames):
                left = int(round(min(max(smooth[i] - cw / 2, 0), 480 - cw)))
                top = int(round(min(max(sy[i] - ch * 0.62, 0), 270 - ch)))  # the rat sits a bit below the middle
                Image.open(os.path.join(src, f)).crop((left, top, left + cw, top + ch)).save(os.path.join(tmp, "c%05d.png" % i))
            os.makedirs(os.path.join(ROOT, "assets", folder), exist_ok=True)
            run(["ffmpeg", "-y", "-framerate", "30", "-i", os.path.join(tmp, "c%05d.png"), "-i", wav, "-vf", f"scale={size}:flags=neighbor"] + common + [os.path.join(ROOT, "assets", folder, shot + ".mp4")])
    print(shot, len(frames), "frames")


if __name__ == "__main__":
    shots = sys.argv[1:] or sorted(d for d in os.listdir(RAW) if os.path.isdir(os.path.join(RAW, d)))
    for s in shots:
        encode(s)
