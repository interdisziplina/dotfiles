#!/usr/bin/python3
"""Looks at every frame of a recording: frames.py FILE count | red | still
  red     most bright red in any frame, in per mille of the picture (0 if nothing private was seen);
          without the bar, whose line can be pink
  still   how much of the picture below the bar ever differs from the first frame, in percent"""
import subprocess, sys
import numpy as np
W, H = 480, 270
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-vf", f"scale={W}:{H}:flags=area", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"], capture_output=True).stdout
f = np.frombuffer(raw, np.uint8).reshape(-1, H, W, 3).astype(np.int16)
if sys.argv[2] == "count": print(len(f))
elif not len(f): sys.exit("frames.py: the recording is empty")
elif sys.argv[2] == "red": print(round(1000 * ((f[..., 0] > 150) & (f[..., 1] < 110) & (f[..., 2] < 110))[:, 14:].mean((1, 2)).max(), 2))
elif sys.argv[2] == "still": print(round(100 * (abs(f - f[0]).max(3) > 40)[:, 14:].mean((1, 2)).max(), 2))
