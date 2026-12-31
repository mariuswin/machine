# shellcheck shell=bash
# Jumping: F2, Ctrl+F, Alt+Left. The letters F2 shows (typed, and spoken!)
# depend on what is on the screen: if the text or the window changes, look at
# the film and correct them here.
# “Skeemium” is for the voice, which says “Scamium” otherwise.
teach "say:This is Hubert, the text editor in Schemium." sleep:.8 \
  "speak:This is Hubert, the text editor in Skeemium." \
  "speak:You already know most of its keys, because they're the same as in your browser, or any normal text editor." said \
  "say:The keys you know:|copy, paste, undo, select" '2*down' '3*ctrl+shift+right' \
  "speak:Control C copies," sleep:.3 ctrl+c said \
  "speak:Control V pastes," sleep:.3 right ctrl+v said sleep:.6 \
  "speak:Control Z takes back a mistake," sleep:.3 ctrl+z said \
  "speak:and with Shift and the arrow keys, you select text." sleep:.5 '6*shift+right' said \
  "say:Hubert keeps all of that,|and adds a few keys that save you time." \
  "speak:Hubert keeps all of that, and adds a few keys that save you time. In this video, it's one for jumping." sleep:1 ctrl+home said sleep:.3 \
  "say:I want to change the word “crab”.|With the arrow keys, that takes a while." \
  "speak:My cursor is at the top, and I want to change this word, crab, in the second paragraph." \
  "speak:With the arrow keys, I'd have to go down line by line, and then across to the word." sleep:1 '7*down' '9*right' said sleep:.4 \
  "say:F2, then the first two letters of the word" ctrl+home \
  "speak:Instead, I press F two, and type the first two letters of the word, C and R." sleep:1 f2 said type:cr sleep:.8 \
  "say:Every word that starts with “cr” shows a letter.|Press it, and the cursor jumps there." \
  "speak:Hubert now shows a letter on every word that starts with C R." \
  "speak:There are two: crates has an S, and crab has a D." \
  "speak:I want crab, so I press D. Now my cursor is on the word." sleep:1.6 type:d said sleep:.8 \
  "say:The same for “bread”" \
  "speak:Same thing for bread, down here in the list. F two, then B, R." sleep:2.6 f2 said type:br sleep:.4 \
  "speak:It has an A, so I press A." said type:a sleep:1.2 \
  "say:Shift selects, here too:|Shift + F2 selects up to where you jump" \
  "speak:You know that Shift selects text. It does that here, too." \
  "speak:With Shift and F two, Hubert selects everything up to the place I jump to." sleep:.4 shift+f2 sleep:.8 type:kn sleep:1.2 type:a said \
  "speak:Now I can copy it, or delete it." sleep:1.2 delete said sleep:.8 ctrl+z sleep:1 \
  "say:Further down in the text: Ctrl + F,|like in your browser" esc \
  "speak:For words further down there's Control F, like in your browser." sleep:1.8 ctrl+f said \
  "speak:I type tide, Hubert shows me the line, and I press Enter to go there." sleep:.3 type:tide said enter sleep:1.4 \
  "say:Back to where you were: Alt + ←" \
  "speak:And to get back to where I was, I press Alt and the left arrow." sleep:2.6 alt+left said \
  "speak:That's also the key for back in your browser." said sleep:.5 \
  "say:Start with the keys you know,|and pick up the new ones when you want to." \
  "speak:So you can start using Hubert with the keys you know, and pick up the new ones when you want to." said \
  "say:Free, at schemium.dev" \
  "speak:It's free, and you'll find it at Skee-mee-um dot dev." said sleep:2 mark:end
