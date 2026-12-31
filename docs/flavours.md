# Flavours

One setting changes the look of everything: the editor, the browser, the
terminal and the windows.

![The paper flavour: a Markdown page in a serif face, a pen drawing of a village at its top, beside a web page](media/flavour-paper.png)

**paper** is the official standard flavour: ink on warm paper, a serif face,
a centred column, and at the top of the page a pen drawing that the text
lies over and that scrolls away as you read. That it is the standard
doesn't matter much, because you can configure literally everything. Three
more come along that look like a code editor, with one monospaced face and
the full width:

| **nord** | **catppuccin** (Mocha) | **gruvbox** |
|---|---|---|
| ![The Nord flavour: cool greys and blues](media/flavour-nord.png) | ![The Catppuccin flavour: dark violet with pastel colours](media/flavour-catppuccin.png) | ![The Gruvbox flavour: warm browns with yellow](media/flavour-gruvbox.png) |

Choose one in [`private/settings.scm`](your-machine.md#your-own-things-the-private-overlay) and run `schemium reconfigure`:

```scheme
((flavour . nord))
```

Or make your own there. A flavour is a dozen colours and a few settings, and
whatever you leave out has a default. This one likes gaps around its
windows and a picture behind them:

```scheme
((flavour . mine)
 (flavours
  . ((mine
      (style . coder)                    ; or paper
      (dark? . #t)
      (font-code . "Cascadia Code")
      (wallpaper . "arkona-catppuccin")  ; a PNG in art/
      (wallpaper-margin . 20)
      (palette (bg . "#1e1e2e") (bg-alt . "#181825") (border . "#45475a")
               (fg . "#cdd6f4") (dim . "#7f849c") (accent . "#cba6f7")
               (red . "#f38ba8") (orange . "#fab387") (yellow . "#f9e2af")
               (green . "#a6e3a1") (blue . "#89b4fa") (magenta . "#cba6f7")
               (cyan . "#94e2d5"))))))
```

![An example of your own flavour: dark violet windows with gaps, a drawing of a coast behind them](media/example-gaps.png)

Settings are only the start: keys, commands, window layouts and the status
line are Scheme too, in [`config/`](../config). To try a flavour without changing a file,
start the [nested session](session.md) with
`SCHEMIUM_FLAVOUR=nord nix run .#nested`.
