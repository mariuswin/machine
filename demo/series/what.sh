# shellcheck shell=bash
# 1. What is Schemium? $caches/nord.png is made by scene_what.
teach "say:This is Schemium, a Linux desktop." sleep:.8 \
  "speak:This is Skeemium, a Linux desktop." \
  "speak:What you see here is what you get after you log in: one window, showing your home folder. There is no taskbar and no start menu." said \
  "say:A plain text file, shown with its|charts, tables, pictures and formulas" \
  "speak:I'll open something. This is a text I wrote yesterday." sleep:.4 type:no sleep:.3 enter sleep:.5 type:wa sleep:.3 enter said \
  "speak:It's a plain Markdown file. But Hubert, the editor, shows it with everything in it: the chart, the table, the drawing, even the formula." sleep:3 '11*down' sleep:.5 pagedown said sleep:.3 pagedown sleep:1 \
  "speak:And I can edit all of it, right here." said ctrl+home sleep:.4 \
  "say:Super + V splits the screen.|Super + B opens the browser." \
  "speak:Now I press Super and V, and the screen is split in two. Super is the key with the Windows logo on most keyboards." sleep:.9 super+v said \
  "speak:On the right I open the browser, with Super and B, and go to a website." sleep:1.8 super+b said "wait:$work/asks" sleep:.5 type:schemium.dev enter sleep:2 \
  "speak:So now I have my text on the left, and the browser on the right. Skeemium arranged the windows for me, I didn't have to drag anything." said sleep:.4 \
  "say:The whole computer is described|in one folder of text files." \
  "speak:Up to here, other Linux desktops can do that too. The difference is how it's set up." \
  "speak:Normally every program has its own settings, each in a different place." \
  "speak:In Skeemium the whole computer is described in one folder of text files: which programs are installed, which keys do what, and what everything looks like." sleep:.3 super+left sleep:.4 alt+e sleep:.7 left sleep:.7 type:sc sleep:.4 enter said \
  "say:Change a line,|then rebuild with one command" \
  "speak:Here's an example. This line sets the look." type:pri sleep:.3 enter sleep:.5 type:set sleep:.3 enter said sleep:.5 \
  "speak:I change it from paper to nord, and rebuild the system with one command." f2 type:pap sleep:.3 type:a ctrl+shift+right sleep:.4 type:nord sleep:.3 ctrl+s sleep:.4 alt+s sleep:1 "type:schemium reconfigure" said sleep:.5 \
  "say:The editor, the browser and the windows|in the new look" "show:$caches/nord.png" \
  "speak:When I log in again, the editor, the browser and the windows all have the new look." said sleep:1.5 hide \
  "say:You can always go back." \
  "speak:If I don't like the result, I can go back to how it was before." ctrl+c sleep:.5 "type:schemium rollback" said \
  "speak:That also works when an update breaks something: I pick the older version when the computer starts." said \
  "say:A new computer, the same system" \
  "speak:And if I get a new computer, I take this folder with me, and get the same system again." said sleep:.4 \
  "say:Free, at schemium.dev|Still young: try it in a virtual machine first." \
  "speak:In the next videos I'll show you how to use it, starting with the keys." \
  "speak:Skeemium is still young, so try it in a virtual machine first. It's free, and you'll find it at Skee-mee-um dot dev." said sleep:2 mark:end
