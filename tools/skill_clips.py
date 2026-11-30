#!/usr/bin/env python3
"""Real in-game clips of skills / special cards for the dashboard (user 2026-11-30:
"cập nhật lên web để tôi biết mấy chiêu đó hoạt động thế nào").

Reads production/clips/clips.json, runs ONE `gamekit shot` per clip (a frame list),
crops round the hero and writes production/clips/<id>.gif. Usage:
  tools/skill_clips.py [id ...]      # all clips, or only these
"""
import json, os, re, subprocess, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "production", "clips")


def clip(c):
    start, n, step = int(c.get("start", 1500)), int(c.get("frames", 40)), int(c.get("step", 3))
    frames = ",".join(str(start + k * step) for k in range(n))
    args = ["--god", "--demo", "--seed=7", "--class=" + c["class"], "--stage=" + str(c.get("stage", 6))] + c.get("args", [])
    p = subprocess.run(["gamekit", "shot", "bach-ai", "res://src/run/run.tscn", frames, "--"] + args,
                       cwd=ROOT, capture_output=True, text=True)
    shots = sorted(re.findall(r"(/\S+-f(\d+)\.png)", p.stdout), key=lambda x: int(x[1]))
    if len(shots) < n // 2:
        sys.exit("clip %s: only %d frames\n%s" % (c["id"], len(shots), p.stdout[-800:] + p.stderr[-800:]))
    w, h = c.get("crop", [560, 350])
    imgs = []
    for path, _ in shots:
        im = Image.open(path).convert("RGB")
        x0, y0 = (im.width - w) // 2, (im.height - h) // 2 + 10
        imgs.append(im.crop((x0, y0, x0 + w, y0 + h)))
        os.remove(path)   # temp shot
    dst = os.path.join(OUT, c["id"] + ".gif")
    imgs[0].save(dst, save_all=True, append_images=imgs[1:], duration=int(1000 * step / 60), loop=0, optimize=True)
    print("wrote", os.path.relpath(dst, ROOT), len(imgs), "frames")


def main():
    spec = json.load(open(os.path.join(OUT, "clips.json")))
    want = set(sys.argv[1:])
    for c in spec["clips"]:
        if not want or c["id"] in want:
            clip(c)


if __name__ == "__main__":
    main()
