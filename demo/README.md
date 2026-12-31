# Films and pictures

Everything the READMEs and the website show is made by one command, from
the checkouts as they are:

```sh
nix run .#demo                  # all scenes, into demo/out/ (about 3 minutes)
nix run .#demo -- desktop page  # only some
nix run .#demo -- --install     # copy demo/out/ into the repositories
```

Look at `demo/out/` before installing; `*-sheet.png` shows a film second by
second. Then commit in each repository, and deploy the website (its README).

| Scene | Makes | Used by |
|---|---|---|
| `desktop` | `schemium-demo.mp4`, `.gif`; `.webp`, the still picture | README here; schemium.dev |
| `hubert` | `paper-org-edit.mp4`, `.gif` | Hubert's README |
| `flavours` (or one: `paper`, `nord`, `catppuccin`, `gruvbox`) | `flavour-*.png` | README here, Hubert's README |
| `gaps` | `example-gaps.png`, from the example in README.md | README here |
| `drawing` | `page-drawing.png` | Hubert's README |
| `page` | `page.png` | page's README |
| `what`, `keys`, `windows`, `jump` (only when named) | `series-NAME.mp4` | the video series, 1 to 4 |

It needs Nix, the network (page shows schemium.dev), Hubert installed by its
`scripts/install.sh`, and `page` and `schemer` next to this checkout. Files
not yet in git are taken along, but a new file in `demo/` or a change to
`flake.nix` needs `git add` first, for Nix to see it.

- `record.sh`: the stage and the scenes. A scene is a line of keys; change
  the story there.
- `notes/`: the documents shown. `answers.json`: what the assistant says and
  does. The model is a script (`model.py`), its tool calls and the proposal
  are real.
- `series/`: the video series, a text and a line of keys per film. `say:`
  steps are the captions; `captions.py` puts them and the pressed keys into
  a strip below the picture. `speak:` steps are the voice, one sentence each:
  the next one waits until it has ended. After changing one, make the new
  sound first (ElevenLabs; kept in `~/.cache/schemium-demo/voice`, so only
  changed sentences cost credits):
  `app-secret run ELEVENLABS_API_KEY -- python3 demo/voice.py demo/series/*.sh`
- `keyboard.py`: types with real key codes. `cuts.py`: shortens the waits.

Each scene runs in a compositor without a screen and in a sandbox with an
empty home, so your own files, settings and windows stay out of it. With
`KEEP=1` a scene leaves its folder in `/tmp`, with the logs.
