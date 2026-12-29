# Keys

Every key on the machine, in Hubert (editor, file browser, pages), Gliver
(windows) and page (the browser), and the grammar they share. The sources
are Hubert's `scheme/hubert/*.scm`, Gliver's defaults
(`gliver/contrib/keybindings/gliver.scm`) with `config/gliver/init.scm`, and
page's `page/browser.scm` with `config/page/init.scm`.

## The grammar

The CUA keys stay what they are everywhere (Ctrl+C/X/V/Z/S/O/F/A,
Shift+arrows, Ctrl+arrows, Home/End). The rest is added in their spirit:

- One chord per command, held together. No sequences: no `M-m f r`, no
  `Alt+O g`. On Miryoku the modifiers are home-row keys, so four held keys
  cost no more than two.
- Each modifier means the same thing on every key.

| Modifier | Meaning | Hubert | Gliver (all under Super) | page |
|---|---|---|---|---|
| none | the thing itself, one step | arrows move a character, a row | Super+arrow: focus the next window | — |
| Shift | the same, selecting on the way, or the other direction | Shift+arrows select; Shift+Tab, Shift+F8 back | Super+Shift+Tab: previous window | Shift+Tab: previous item |
| Ctrl | a bigger unit, or the CUA action | Ctrl+Left/Right a word, Ctrl+Up/Down a paragraph, Ctrl+Home/End the file | Super+Ctrl+arrow: the workspace there | Ctrl+L, Ctrl+D, Ctrl+W … |
| Ctrl+Shift | the wider form of the Ctrl key, or the bigger unit selecting | Ctrl+F this buffer → Ctrl+Shift+F the project; Ctrl+O files → Ctrl+Shift+O folders; Ctrl+S → save as; Ctrl+P recent → Ctrl+Shift+P every command | — | Ctrl+Shift+P every command, Ctrl+Shift+L fill a login |
| Alt | move the thing; back and forth in history | Alt+Up/Down move lines; Alt+Left/Right jump back/forward | Super+Alt+arrow: move the window | Alt+Left/Right back/forward |
| Ctrl+Alt | cursors | add a cursor, seek a character | Super+Ctrl+Alt+arrow: move the window to the workspace there | — |
| Alt+letter | turn to a place | Alt+G version control, Alt+S shell, Alt+C compile, Alt+T agenda, Alt+P problems, Alt+B buffers, Alt+J file browser | — | — |
| Super | the window manager | — | everything of Gliver's | — |

Single letters belong to read-only pages (S stages on the vc page, T
cycles a TODO on the agenda), where nothing is typed.

The same intent has the same key wherever it applies:

| Intent | Hubert | file browser | page | Gliver |
|---|---|---|---|---|
| every command, by name or description | Ctrl+Shift+P | Ctrl+Shift+P | Ctrl+Shift+P | Super+O (programs) |
| back, forward | Alt+Left, Alt+Right (jumps) | Alt+Left, Alt+Right (folders) | Alt+Left, Alt+Right (pages) | — |
| next, previous item in a list | Down/Up, Tab/Shift+Tab, Ctrl+N/P | — | Down/Up, Tab/Shift+Tab, Ctrl+N/P | Down/Up, Tab/Shift+Tab, Ctrl+N/P |
| take the typed text as it is | Alt+Enter | — | Alt+Enter | — |
| cancel | Escape, Ctrl+G | Escape | Escape, Ctrl+G | Escape, Ctrl+G |
| close | Ctrl+W (buffer), Ctrl+Q (window) | Ctrl+W | Ctrl+W (window), Ctrl+Q (all) | Super+Q (window) |
| zoom | Ctrl+Plus/Minus/0 | Ctrl+Plus/Minus/0 | Ctrl+Plus/Minus/0 | — |
| refresh | G on a page | F5 | F5, Ctrl+R | Super+Shift+R (config) |

## Hubert

### Text

| Keys | Action |
|---|---|
| Arrows, Home, End, PageUp, PageDown | Move |
| Shift + any motion | Select on the way |
| Ctrl+Left/Right | Word |
| Ctrl+Up/Down | Paragraph: the start of this or the previous one, of the next one |
| Ctrl+Home/End | Start, end of the file |
| Ctrl+Alt+Right/Left, then a character | To the next, previous occurrence of the character on the line, stopping before it: vim's `f` and `t` in one, since the cursor sits between characters. The chord twice seeks the last character again; with Shift it selects to there (`dt,` is Ctrl+Alt+Shift+Right `,` then Delete) |
| Alt+Left, Alt+Right | Back to where the cursor was before its last jump (more than ten lines: a search, a definition, Ctrl+End), forward again |
| Ctrl+A, Ctrl+L | Select all; select the line (again: the next one too) |
| Ctrl+C, Ctrl+X, Ctrl+V, Ctrl+Z, Ctrl+Shift+Z / Ctrl+Y | Copy, cut, paste, undo, redo |
| Ctrl+Backspace, Ctrl+Delete | Delete a word back, forward |
| Ctrl+Shift+Backspace, Ctrl+Shift+Delete | Delete to the line's start, end |
| Ctrl+Shift+K | Delete the lines |
| Ctrl+Enter, Ctrl+Shift+Enter | New line below, above |
| Tab, Shift+Tab | Indent, outdent |
| Alt+Up/Down | Move the lines |
| Alt+Shift+Up/Down | Duplicate the lines |
| Alt+Q | Refill the paragraph |
| Escape | Drop extra cursors, then the selection |

### Cursors

Every edit and motion acts on every cursor; a page's commands act on every
line a cursor or selection is on, so cursors are also the marks.

| Keys | Action |
|---|---|
| Ctrl+Alt+Up/Down | Add a cursor a row above, below |
| Ctrl+D | Select the word at the cursor; again: add its next occurrence |
| Ctrl+Shift+D | Select every occurrence |
| Ctrl+Shift+L | One selection per selected line (then End or Home: a cursor at each) |

### Files, searches, places

| Keys | Action |
|---|---|
| Ctrl+S, Ctrl+Shift+S | Save, save as |
| Ctrl+W, Ctrl+Q | Close the buffer, the window |
| Ctrl+P | Recent files |
| Ctrl+O, Ctrl+Shift+O | Files below this folder; folders (projects, zoxide's, recent ones, all) |
| Ctrl+F, Ctrl+Shift+F, Ctrl+Alt+F | Lines in this buffer; text in the project; a fixed string in the project |
| Ctrl+Shift+P | Every command, by name or description; programs too (`config/hubert/programs.scm`) |
| Alt+O | The Open dialog |
| Alt+B | Open buffers |
| Alt+J | The file browser at this file |
| Alt+G, Alt+S, Alt+C, Alt+T, Alt+P | Pages: version control, shell, compile, agenda, problems |
| F12, Alt+. | Go to the definition |
| Alt+I | What the language server knows about the symbol |
| F8, Shift+F8 | Next, previous error |
| Ctrl+Plus, Ctrl+Minus, Ctrl+0 | Zoom |

### Pickers

| Keys | Action |
|---|---|
| Down/Up, Tab/Shift+Tab, Ctrl+N/Ctrl+P | Next, previous |
| PageDown, PageUp | A page |
| Enter | Take it |
| Alt+Enter | Take the typed text as it is |
| Alt+. | Open it, the picker stays |
| Alt+Z | Orderless or fzf matching |
| Escape, Ctrl+G | Cancel |

### File browser

| Keys | Action |
|---|---|
| Enter, Right; Left, Backspace | Open; parent folder |
| Alt+Left, Alt+Right, Alt+Up | History back, forward; parent |
| Letters | Jump to the best match |
| Space | Next entry |
| `.`, `(` | Dotfiles; size and date |
| Tab | Open or close a subtree |
| Ctrl+Shift+Down/Up, Ctrl+Space, Ctrl+A, Escape | Mark and move, toggle, all, none |
| Ctrl+C, Ctrl+X, Ctrl+V | Copy, cut, paste files |
| Delete, Shift+Delete | Trash, delete |
| F2 | Rename as text (every text key works, cursors too: Ctrl+D, Ctrl+Shift+L); Ctrl+S or Ctrl+Enter applies, Escape aborts |
| Ctrl+Shift+N | New file (a folder with a trailing `/`) |
| F5 | Refresh |
| Shift+Enter | Open with the system app |
| Alt+Shift+C | Copy the path |

### Pages

| Page | Keys |
|---|---|
| vc (Alt+G) | Enter open, S stage, U unstage (the chosen lines; Shift: all), D diff, C commit or describe, N new jj change, P push, L log, G again |
| shell (Alt+S) | Enter run (or send input), Ctrl+C stop (copy with a selection), Ctrl+R an earlier command |
| compile (Alt+C) | Enter go to the error, G again, Ctrl+C stop |
| agenda (Alt+T) | Enter open, T cycle TODO/NEXT/DONE, D done, G again |

## Gliver

| Keys | Action |
|---|---|
| Super+Enter, Super+Shift+Enter, Super+B | Hubert window, foot, page window |
| Super+O | Application launcher |
| Super+Q | Close the window |
| Super+F | Fullscreen |
| Super+arrows (or H J K L) | Focus the container there |
| Super+Tab, Super+Shift+Tab (or N, P) | Next, previous window in the container |
| Super+Ctrl+Tab, Super+Ctrl+Shift+Tab (or Ctrl+N, Ctrl+P) | Swap with the next, previous |
| Super+Alt+arrows | Move the window to the container there |
| Super+Ctrl+arrows | The workspace there |
| Super+Ctrl+Alt+arrows | Move the window to the workspace there |
| Super+S, Super+V, Super+D, Super+Shift+D | Split top/bottom, left/right; remove the container; remove the others |
| Super+/ | Gliver's keys |
| Super+Alt+Space | Next keyboard layout |
| Super+Shift+R, Super+Shift+Q | Reload the config, quit |
| Super+Shift+Z | Pass every key to the window (again: back) |
| Volume, brightness, mute keys | Sound (wpctl), backlight |
| Print, Shift+Print | Screenshot of the screen, of a region |

Gliver's palette (the launcher): Down/Up, Tab/Shift+Tab, Ctrl+N/Ctrl+P
move; Enter takes; Escape, Ctrl+G cancel; the text keys edit (Emacs ones
too: Ctrl+A/E/K/U/W).

Super+Space still starts Gliver's own sequences (`h k` describe a key, `h
f` a command, `h v` a variable); Super+/ covers what is used.

## page

| Keys | Action |
|---|---|
| Ctrl+L, Ctrl+N | Go to (bookmarks, history, a URL or a search) here, in a new window |
| Ctrl+D | Bookmark the page |
| Alt+Left, Alt+Right | Back, forward |
| F5, Ctrl+R | Reload |
| Ctrl+W, Ctrl+Q | Close the window, every window |
| Ctrl+Plus, Ctrl+Minus, Ctrl+0 | Zoom |
| Ctrl+Shift+L | Fill a login from `~/pass` |
| Ctrl+Shift+P | Every command |
| Ctrl+click, middle click | Open the link in a new window |

In a prompt: Down/Up, Tab/Shift+Tab, Ctrl+N/Ctrl+P move, PageDown/PageUp a
page, Enter takes, Alt+Enter takes the text, Escape or Ctrl+G cancel.

## Next

- page: Ctrl+F to find in the page (WebKit's find controller; F3 and
  Shift+F3 or Enter and Shift+Enter for the next and previous match), the
  one CUA key it lacks.
- Gliver: Super+Shift+arrows to grow the window that way, once Gliver's
  `container-resize` (commented out in its source) works again; Shift is
  "extend" in Hubert, so it fits.
- Hubert: the jump list across files (Alt+Left back into the file you came
  from), not only within one.
- jj by editing: the vc page's log as an editable listing (F2, as in the
  file browser): change a description and save to describe, delete a line
  to abandon, move lines with Alt+Up/Down to rebase, Ctrl+D or Ctrl+Shift+L
  to edit many at once.
