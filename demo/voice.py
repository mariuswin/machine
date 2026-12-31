"""The voice of the series: one sound file for each `speak:` in a script.

    app-secret run ELEVENLABS_API_KEY -- python3 demo/voice.py demo/series/*.sh

A sentence is made once and kept in ~/.cache/schemium-demo/voice; only new or
changed ones are asked for, and cost credits. Nothing but the sentences is
sent. keyboard.py plays by the lengths of the files, record.sh mixes them in.
"""
import hashlib
import json
import os
import re
import sys
import urllib.error
import urllib.request

VOICE = "MFZUKuGQUsGJPQjTS4wC"  # Jon: calm, American, a narrator
MODEL = "eleven_multilingual_v2"
SETTINGS = dict(stability=0.6, similarity_boost=0.75, style=0, use_speaker_boost=True, speed=1.0)
FOLDER = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "schemium-demo", "voice")


def path(text):
    key = json.dumps([VOICE, MODEL, SETTINGS, text], sort_keys=True)
    return os.path.join(FOLDER, hashlib.sha256(key.encode()).hexdigest()[:16] + ".mp3")


def make(text, before, after):
    request = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{VOICE}?output_format=mp3_44100_128",
        json.dumps(dict(text=text, model_id=MODEL, voice_settings=SETTINGS,
                        previous_text=before, next_text=after)).encode(),
        {"xi-api-key": os.environ["ELEVENLABS_API_KEY"], "Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=120) as answer:
        sound = answer.read()
    with open(path(text) + ".part", "wb") as f:
        f.write(sound)
    os.rename(path(text) + ".part", path(text))


if __name__ == "__main__":
    os.makedirs(FOLDER, exist_ok=True)
    for script in sys.argv[1:]:
        texts = re.findall(r'"speak:([^"]*)"', open(script, encoding="utf-8").read())
        new = [i for i, text in enumerate(texts) if not os.path.exists(path(text))]
        for i in new:
            try:
                make(texts[i], " ".join(texts[max(0, i - 2):i]), " ".join(texts[i + 1:i + 2]))
            except urllib.error.HTTPError as e:
                sys.exit(f"{e.code}: {e.read().decode(errors='replace')[:500]}")
        print(f"{script}: {len(texts)} sentences, {len(new)} new, {sum(len(texts[i]) for i in new)} characters")
