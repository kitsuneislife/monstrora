"""Make a seamless loop: trim silence and the ending, crossfade the tail into
the head, normalize loudness and encode AAC .m4a.

usage: python -I loop.py in_audio out.m4a [--cut-end SECONDS] [--xfade SECONDS]
"""
import argparse
import subprocess
import sys

import numpy as np

SR = 44100

ap = argparse.ArgumentParser()
ap.add_argument("src")
ap.add_argument("dst")
ap.add_argument("--cut-end", type=float, default=None,
                help="seconds to drop from the end (the outro); default auto")
ap.add_argument("--xfade", type=float, default=2.5)
ap.add_argument("--lufs", type=float, default=-18.0)
a = ap.parse_args()

raw = subprocess.run(
    ["ffmpeg", "-v", "error", "-i", a.src, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
    check=True, capture_output=True).stdout
x = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)

# RMS envelope in 100 ms windows.
win = SR // 10
n = len(x) // win
env = np.sqrt((x[: n * win] ** 2).mean(axis=1).reshape(n, win).mean(axis=1))
ref = np.median(env[env > 0]) if (env > 0).any() else 1.0
loud = np.where(env > ref * 0.25)[0]
start = loud[0] * win if len(loud) else 0
end = (loud[-1] + 1) * win if len(loud) else len(x)

if a.cut_end is None:
    # Drop a fading outro: walk back while the level is under 60% of median.
    i = end // win - 1
    while i > n // 2 and env[i] < ref * 0.6:
        i -= 1
    end = (i + 1) * win
else:
    end = len(x) - int(a.cut_end * SR)

y = x[start:end]
c = int(a.xfade * SR)
assert len(y) > 3 * c, "track too short for the crossfade"
t = np.linspace(0, np.pi / 2, c)[:, None]
head = y[:c] * np.sin(t) + y[-c:] * np.cos(t)  # equal-power
out = np.concatenate([head, y[c:-c]])

# Loudness: simple RMS normalization to the target (approximate LUFS).
rms = np.sqrt((out ** 2).mean())
gain = 10 ** ((a.lufs + 3.0) / 20) / max(rms, 1e-9)
out = out * gain
peak = np.abs(out).max()
if peak > 0.97:
    out *= 0.97 / peak

pcm = out.astype(np.float32).tobytes()
subprocess.run(
    ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-",
     "-c:a", "aac", "-b:a", "112k", "-movflags", "+faststart", a.dst],
    input=pcm, check=True)
print(f"{a.dst}: src {len(x)/SR:.1f}s -> loop {len(out)/SR:.1f}s "
      f"(start {start/SR:.1f}s, end {end/SR:.1f}s, gain {20*np.log10(gain):+.1f} dB)",
      file=sys.stderr)
