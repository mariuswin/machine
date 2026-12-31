"""Where to shorten the waits of the desktop film.

    python3 cuts.py MARKS SECONDS SPEED

MARKS has the lines `NAME MILLISECONDS` keyboard.py printed, SECONDS is the
length of the recording (it starts a little before the first key). Prints
the ffmpeg expression of the frames to keep, and the second of the finished
film for its still picture: the proposal in the table.
"""
import sys

marks = {name: int(ms) / 1000 for name, ms in (line.split() for line in open(sys.argv[1]))}
seconds, speed = float(sys.argv[2]), float(sys.argv[3])
late = seconds - marks["end"] - 0.1
at = {name: t + late for name, t in marks.items()}
cuts = [(at["page"] + 0.5, at["open"] - 0.5),
        (at["loaded"] - 3.0, at["loaded"] - 0.1), (at["answered"] - 1.3, at["answered"] - 0.1)]
cuts = [(a, b) for a, b in cuts if a < b]
still = at["accept"] - 0.4
print("not(" + "+".join(f"between(t,{a:.2f},{b:.2f})" for a, b in cuts) + ")")
print(f"{(still - sum(b - a for a, b in cuts if b < still)) / speed:.2f}")
