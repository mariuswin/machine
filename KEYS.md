# Keys

The key spec of the machine: Hubert (editor, file browser, pages), Gliver
(windows) and page (the browser). Everything here is bound. The bindings live in Hubert's
`scheme/hubert/*.scm`, `config/gliver/init.scm` (over Gliver's defaults)
and page's `page/browser.scm` with `config/page/init.scm`.

## Philosophy

- **CUA is the base and stays.** Ctrl+C/X/V/Z/S/O/F/A, Shift+arrows,
  Ctrl+arrows, Home/End mean what they mean everywhere else. We only add.
- **One chord per command.** Keys are held together, never typed one after
  another: no `M-m f r`, no `Alt+O g`, no prefix keys. On Miryoku the
  modifiers are home-row keys, so four held at once cost nothing.
- **Modifiers compose.** Each one means the same on every key and in every
  program, so a new key is guessable: if Ctrl+Right is a word, Ctrl+Shift+
  Right selects a word; if Alt+Up moves a line, Super+Alt+Up moves a
  window.
- **Primitives over modes.** Cursors and selections are the marks; a page
  is text you can search, select and edit; editing a listing and saving
  is how you act on it. No special-purpose UI where text and cursors do.

## The grammar

| Modifier | Means | Hubert | Gliver (under Super) | page |
|---|---|---|---|---|
| none | one step | arrow: a character, a row | Super+arrow: focus the window there | — |
| Shift | the same, selecting on the way; or the other direction | Shift+arrows; Shift+Tab, Shift+F8 | Super+Shift+arrow: grow the container that way; Super+Shift+Tab | Shift+Tab, Shift+F3 |
| Ctrl | a bigger unit, or the CUA action | Ctrl+Left a word, Ctrl+Down a paragraph, Ctrl+End the file | Super+Ctrl+arrow: the workspace there | Ctrl+L, Ctrl+F, Ctrl+W |
| Ctrl+Shift | the wider form of the Ctrl key | Ctrl+F buffer → Ctrl+Shift+F project; Ctrl+O files → Ctrl+Shift+O folders; Ctrl+P recent → Ctrl+Shift+P every command; Ctrl+D next → Ctrl+Shift+D every occurrence | — | Ctrl+Shift+P every command |
| Alt | move the thing; history back and forth | Alt+Up/Down move lines; Alt+Left/Right jump back/forward | Super+Alt+arrow: move the window | Alt+Left/Right back/forward |
| Ctrl+Alt | cursors | seek a character, add a cursor | Super+Ctrl+Alt+arrow: move the window to the workspace there | — |
| Alt+letter | turn to a place | Alt+G vc, Alt+S shell, Alt+E file browser … | — | — |
| Super | the window manager | — | all of Gliver | — |
| bare letter | a command, only on read-only pages | S stages on the vc page | — | — |

Directions are the arrow keys only (no H/J/K/L).

The same intent has the same key wherever it applies:

| Intent | Hubert | file browser | page | Gliver |
|---|---|---|---|---|
| every command, by name or description | Ctrl+Shift+P | Ctrl+Shift+P | Ctrl+Shift+P | Super+O: Hubert's palette, programs |
| back, forward | Alt+Left/Right (jumps) | Alt+Left/Right (folders) | Alt+Left/Right (pages) | — |
| next, previous in a list | Down/Up, Tab/Shift+Tab | — | Down/Up, Tab/Shift+Tab | (Hubert's picker) |
| find in what you see | Ctrl+F | Ctrl+F | Ctrl+F | — |
| take the typed text as it is | Alt+Enter | — | Alt+Enter | — |
| cancel; stop a running command | Escape | Escape | Escape | (Hubert's picker) |
| close | Ctrl+W buffer, Ctrl+Q window | Ctrl+W | Ctrl+W window, Ctrl+Q all | Super+Q window |
| zoom | Ctrl+Plus/Minus/0 | Ctrl+Plus/Minus/0 | Ctrl+Plus/Minus/0 | — |
| the other mode: jump ↔ edit | F2 jumps | F2 edits the names | — | — |
| edit a listing, then apply | F2, then Ctrl+S (the jj log) | F2, then Ctrl+S | — | — |
| the keys | Ctrl+Shift+P shows each command's key | — | Ctrl+Shift+P | Super+/ |

## Hubert

### Text

| Keys | Action |
|---|---|
| Arrows, Home, End, PageUp, PageDown | Move |
| Shift + any motion | Select on the way |
| Ctrl+Left/Right | A word |
| Ctrl+Up/Down | A paragraph: the start of this or the previous one, of the next one |
| Ctrl+Home/End | The start, end of the file |
| Alt+Left, Alt+Right | Back to where the cursor was before its last jump, forward again. A jump is a motion over more than ten lines (a search, a definition, Ctrl+End) or into another buffer; one list per window, across files |
| Ctrl+A, Ctrl+L | Select all; select the line (again: the next one too) |
| Ctrl+C, Ctrl+X, Ctrl+V | Copy, cut, paste |
| Ctrl+Z, Ctrl+Shift+Z / Ctrl+Y | Undo, redo |
| Backspace, Delete, Ctrl+Backspace, Ctrl+Delete | Delete a character, a word, back and forward |
| Ctrl+Shift+Backspace, Ctrl+Shift+Delete | Delete to the line's start, end |
| Ctrl+Shift+K | Delete the lines |
| Enter, Ctrl+Enter, Ctrl+Shift+Enter | New line; below, above |
| Tab, Shift+Tab | Indent, outdent |
| Alt+Up/Down | Move the lines |
| Alt+Shift+Up/Down | Duplicate the lines |
| Alt+Q | Refill the paragraph |
| Escape | Drop extra cursors, then the selection |

### Jump (flash)

F2 switches to the other mode. In read-only listings (the file browser,
the jj log) letters jump or run commands and F2 edits; in text letters
edit and F2 jumps. A jump is one
shot: it ends when the cursor lands, so typing never goes nowhere.

| Keys | Action |
|---|---|
| F2, then one or two characters, then a label | Every match on the screen gets a label (letters that cannot continue any match, so typing more narrows and a label always jumps); the label's match takes the cursor |
| Shift+F2 | The same, selecting from the cursor to there |
| Escape | Cancel |

A jump goes into the jump list, so Alt+Left returns.

### Seek (vim's `f` and `t`)

Seek stays on the line (the screen is flash's): a quick, directional,
repeatable hop, and it moves every cursor at once, which flash cannot.

| Keys | Action |
|---|---|
| Ctrl+Alt+Right/Left, then a character | To the next, previous occurrence of the character on the line, stopping before it |
| Ctrl+Alt+Shift+Right/Left, then a character | The same, selecting to there (`dt,` is this, `,`, Delete) |
| the arrow again, Ctrl+Alt still held | The next occurrence of the same character (Ctrl+Alt+Right `,` Right Right: the third comma; the character counts with Ctrl+Alt held). After letting go, the chord twice does the same |

The cursor sits between characters, so `f` and `t` are one command: it
lands before the character, Shift+Right once more takes it in.

### Cursors

Every motion and edit acts on every cursor. Cursors and selections are
also the marks: a page's command acts on every line a cursor or selection
is on (`cursor-lines`).

| Keys | Action |
|---|---|
| Ctrl+Alt+Up/Down | Add a cursor a row above, below |
| Ctrl+D | Select the word at the cursor; again: add its next occurrence |
| Ctrl+Shift+D | Select every occurrence |
| Ctrl+Shift+L | One selection per selected line (then Home or End: a cursor at each) |

### Files and searches

| Keys | Action |
|---|---|
| Ctrl+S, Ctrl+Shift+S | Save, save as |
| Ctrl+W, Ctrl+Q | Close the buffer, the window |
| Ctrl+P | Recent files |
| Ctrl+O, Ctrl+Shift+O | Files below this folder; folders (projects, zoxide's, recent, all) |
| Alt+O | The Open dialog |
| Ctrl+F | Lines in this buffer |
| Ctrl+Shift+F, Ctrl+Alt+F | Text in the project; a fixed string in the project |
| Ctrl+Shift+P | Every command by name or description, programs included (`config/hubert/programs.scm`); a page's commands only on that page |
| F12, Alt+. | Go to the definition |
| Alt+I | The problem at the cursor, else what the language server knows about the name |
| Ctrl+Space | Complete the name at the cursor |
| Shift+F6 | Rename the symbol, everywhere in the project |
| Alt+Shift+F | Format the file |
| F8, Shift+F8 | Next, previous error |
| Ctrl+Plus, Ctrl+Minus, Ctrl+0 | Zoom |

### Places

| Keys | Place |
|---|---|
| Alt+A | the assistant: its page `*agent*`, with your selection |
| Alt+G | vc: the repository (git or jj) |
| Alt+Shift+G | the vc folder: a jj repository's history as folders and diffs |
| Alt+S, Alt+Shift+S | shell: the next one, a new one |
| Alt+C | compile |
| Alt+R | repl: Scheme in the running Hubert; `,to gliver`, `,to page` and `,to services` turn to the others (from a terminal: `schemium repl PART`) |
| Alt+T | agenda |
| Alt+P | problems (language servers) |
| Alt+B | open buffers |
| Alt+E | the file browser at this file |
| Alt+F | find a thing: notes, bookmarks, projects, files (Alt+Enter: search their text too) |

### Help

| Keys | Action |
|---|---|
| F1, then a key | What that key does here, without doing it |
| Shift+F1 | Any command, option, keymap, hook or procedure |
| Ctrl+F1 | Every key that works here |

### Pickers

| Keys                                                                                                 | Action                                                                             |
|------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------|
| Down/Up, Tab/Shift+Tab | Next, previous                                                                     |
| PageDown, PageUp                                                                                     | A page                                                                             |
| Enter                                                                                                | Take it                                                                            |
| Alt+Enter                                                                                            | Take the typed text as it is                                                       |
| Alt+.                                                                                                | Open it, the picker stays (note: unsure wether this is useful or useless overhead) |
| Alt+Z                                                                                                | Orderless or fzf matching                                                          |
| Escape | Cancel                                                                             |

### File browser

The listing is text: the text keys move and select, and cursors and
selections choose the files a command acts on; there are no marks of its
own, so Ctrl+A is select all.

| Keys | Action |
|---|---|
| Enter, Right | Open |
| Left, Backspace | The parent folder |
| Alt+Left, Alt+Right, Alt+Up | History back, forward; parent |
| Letters | Jump to the best match (type-to-select) |
| Space | Next entry |
| `.`, `(` | Dotfiles; size and date |
| Tab | Open or close a subtree |
| Shift+arrows, Ctrl+Alt+Up/Down, Ctrl+A, Escape | Choose files: a selection over lines, a cursor on each, all; Escape drops them (`dired-select-matching` selects names containing a text) |
| Ctrl+C, Ctrl+X, Ctrl+V | Copy, cut, paste the chosen files |
| Delete, Shift+Delete | Trash, delete |
| F2 | Rename as text, every text key and cursor works; Ctrl+S or Ctrl+Enter applies, Escape aborts |
| Ctrl+Shift+N | New file (a folder with a trailing `/`) |
| F5 | Refresh |
| Shift+Enter | Open with the system app |
| Alt+Shift+C | Copy the path |

### Pictures

Enter on a picture in the file browser opens it.

| Keys | Action |
|---|---|
| Right, Down, Space, Page Down | Next picture (the file browser's order) |
| Left, Up, Shift+Space, Page Up | Previous |
| Home, End | First, last |
| `+`, `-`, wheel, pinch | Zoom |
| `0`, `1`, Enter, double click | All of it, actual size, turn between them |
| Drag, two fingers, Shift+arrows | Move in it |
| Escape, Backspace | Back to the file browser |
| Ctrl+C, Ctrl+X, Delete, F2 | Copy, cut, trash, rename the file |
| Ctrl+U | An SVG's text |

### Pages

Read-only text with single-letter commands; they act on the chosen lines.

| Page | Keys |
|---|---|
| vc (Alt+G) | Enter open, S stage, U unstage (Shift: everything), D diff, C commit or describe, N new jj change, P push, L log, G again |
| vc log (L, jj) | F2 edits the log as text, Ctrl+S applies, Escape aborts (below); D the change's diff; G again |
| vc folder (Alt+Shift+G) | the file browser's keys and the editor's; Ctrl+Z takes back the last change to the history, F5 reads it again, F12 in a diff goes to that line |
| find (Alt+Enter in Alt+F) | Enter open, F2 rename, Delete trash, F change the search, G again |
| help (F1) | Enter follow the name, Backspace back |
| shell (Alt+S) | Enter run (or send input; in the output: open the path), Shift+Enter a new line, Up/Down earlier commands that start like this, Tab complete, Ctrl+R pick an earlier one, Ctrl+C stop (copy with a selection), Ctrl+D end of input, F8/Shift+F8 the places in the output, Ctrl+W close |
| repl (Alt+R) | Enter evaluate (Shift+Enter a new line), Ctrl+C drop it (copy with a selection), Ctrl+R an earlier expression; `,help` lists `,doc`, `,source`, `,apropos` and `,to`; `(in 'page …)` is a value from there |
| compile (Alt+C) | Enter go to the error, G again, Ctrl+C stop |
| agenda (Alt+T) | Enter open, T cycle TODO/NEXT/DONE, D done, G again |

### jj by editing

The jj log is a listing like the file browser's: F2 makes it editable,
Ctrl+S turns the edits into jj commands, Escape aborts. The primitive is
general (any page can be editable; its Scheme gets the old and new lines).

| Edit | Ctrl+S runs |
|---|---|
| change a description | `jj describe -r <id> -m <text>` |
| delete a line | `jj abandon <id>` |
| join a line into the one above | `jj squash -u --from <id> --into <above>` |
| move a line (Alt+Up/Down) | `jj rebase -r <id> -A <the line now below it>` |
| edit the bookmark column | `jj bookmark set` / `jj bookmark delete` |

Cursors edit many at once: Ctrl+D on a word in several descriptions,
Ctrl+Shift+L then End to append to each.

## Gliver

| Keys | Action |
|---|---|
| Super+Enter, Super+Shift+Enter, Super+B | Hubert window, foot, page window |
| Super+O | Programs: a Hubert window with the programs (`hubert --run programs`); it closes once one starts, or on Escape |
| Super+Q, Super+F | Close the window; fullscreen |
| Super+arrows | Focus the container there |
| Super+Shift+arrows | Grow the container that way: the line it shares with its neighbours moves a twentieth of the screen |
| Super+Tab, Super+Shift+Tab | Next, previous window in the container |
| Super+Ctrl+Tab, Super+Ctrl+Shift+Tab | Swap with the next, previous |
| Super+Alt+arrows | Move the window to the container there; a container left empty goes |
| Super+Ctrl+Left/Right | The workspace there; right of the last one, a new one |
| Super+Ctrl+Alt+Left/Right | Move the window to the workspace there, and go along |
| Super+S, Super+V | Split top/bottom, left/right (the new half opens Hubert) |
| Super+D, Super+Shift+D | Remove the container; remove the others |
| Super+/ | Gliver's keys |
| Super+Alt+Space | Next keyboard layout |
| Super+Shift+R, Super+Shift+Q | Reload the config; log out (Gliver and River end, back to the login prompt) |
| Super+Shift+Z | Pass every key to the window (again: back) |
| Volume, mute, brightness keys | wpctl, brightnessctl |
| Print, Shift+Print | Screenshot of the screen, of a region |

No letters for directions (H/J/K/L, N/P) and no Super+Space prefix:
arrows and Tab move, and Super+/ lists the keys.

The programs window is Hubert's picker: its keys are Hubert's.

## page

| Keys | Action |
|---|---|
| Ctrl+L | The address field: a URL or a search. It shows no history or bookmarks as you type (privacy: nothing of where you have been appears unasked) |
| Ctrl+N | The same, in a new window |
| Ctrl+F | Find in the page; Enter/Shift+Enter or F3/Shift+F3 next, previous; Escape closes |
| Ctrl+D | Bookmark the page |
| Alt+Left, Alt+Right | Back, forward |
| F5, Ctrl+R | Reload |
| Ctrl+W, Ctrl+Q | Close the window, every window |
| Ctrl+Plus, Ctrl+Minus, Ctrl+0 | Zoom |
| Ctrl+Shift+L | Fill a login from `~/pass` |
| Ctrl+Shift+P | Every command, history and bookmarks among them (`history`, `bookmarks`: pickers you ask for) |
| Ctrl+click, middle click | Open the link in a new window |

Not bound on purpose: Ctrl+P (history is a command), Ctrl+Shift+F (no
wider form of a page search), Alt+letters.

In a prompt: Down/Up, Tab/Shift+Tab move; PageDown/PageUp a page; Enter
takes; Alt+Enter takes the text; Escape cancels.


note for later: F2 in text is kinda redundant and more janky than C-f BUT C-f currently has no highlight to occurrence
