# shellcheck shell=bash
# 2. The keys. Left: the folder with the text on top of it; right: the browser
# with a page to go back to.
keys super+enter sleep:2 type:no enter sleep:.8 type:wa enter sleep:2 super+v sleep:2 super+b sleep:6 \
  type:guix.gnu.org enter sleep:6 super+shift+tab sleep:.5 super+q sleep:1.5 \
  ctrl+l sleep:1 type:schemium.dev enter sleep:6 super+left sleep:.5 '2*down' sleep:1
teach "say:The keys: you know most of them already." sleep:.6 \
  "speak:On the left I have Hubert open, the text editor in Skeemium." \
  "speak:Skeemium is made to be used with the keyboard, and that sounds like a lot to learn. But you know most of it already." said \
  "say:Ctrl: a whole word.   Shift: select.|Both: select whole words." \
  "speak:The arrow keys move the cursor." sleep:.2 '4*right' said \
  "speak:If I hold Control, the cursor moves a whole word." sleep:.8 '4*ctrl+right' said \
  "speak:If I hold Shift, it selects text." sleep:.6 '5*shift+right' said \
  "speak:And with both together, I select whole words." sleep:.8 '4*ctrl+shift+right' said \
  "speak:That's how it works in your browser too, when you write an email." said \
  "say:Alt moves things: here, a line." esc ctrl+f sleep:.4 type:camera sleep:.3 enter \
  "speak:In Skeemium these keys keep their meaning everywhere. I'll show you with Alt." \
  "speak:In the editor, Alt moves things. I hold Alt, press the up arrow, and this line moves up." sleep:3.2 alt+up sleep:.7 alt+up said sleep:.5 \
  "say:Super is for windows.|Super + arrow: go to the window there" \
  "speak:Now the windows. For everything about windows, you hold the Super key, the one with the Windows logo." \
  "speak:Super and an arrow key takes me to the window on that side." sleep:.6 super+right sleep:1.3 super+left said \
  "say:Super + Alt + arrow: the window moves" \
  "speak:And if I hold Alt as well, the window itself moves." sleep:1.4 super+alt+right said sleep:.8 \
  "speak:So Alt moves a line in the text, and Super and Alt moves a window." sleep:2.6 super+alt+left said sleep:.3 \
  "say:In the browser, too:|Ctrl + F searches, Alt + ← goes back" super+right \
  "speak:It's the same in the browser. Control F searches in a text, and it searches on a website." sleep:3.6 ctrl+f sleep:.3 type:scheme said sleep:.6 esc \
  "speak:Alt and the left arrow goes back, in both." sleep:.6 alt+left said sleep:1 \
  "say:Forgot a key?|Ctrl + Shift + P lists everything." super+left \
  "speak:What if you forget a key? Press Control, Shift and P." sleep:2 ctrl+shift+p said \
  "speak:This is a list of everything Hubert can do." \
  "speak:I type what I want, for example zoom, and it shows me the command, and also its key. So next time I can use the key directly." sleep:1.8 type:zoom said sleep:.5 esc \
  "say:Free, at schemium.dev" \
  "speak:You don't have to learn all of this at once. Start with the keys you know, and look up the rest when you need it." \
  "speak:Skeemium is free, and you'll find it at Skee-mee-um dot dev." said sleep:2 mark:end
