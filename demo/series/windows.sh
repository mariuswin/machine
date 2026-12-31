# shellcheck shell=bash
# 3. Windows, programs and files.
teach "say:Windows, programs and files" sleep:.6 \
  "speak:This is Skeemium right after logging in. The window shows my home folder." \
  "speak:I'll show you how to open files, start programs, and get from one window to another." said \
  "say:In a folder, type the first letters.|Enter opens." \
  "speak:First, a file. I want to open a text called walk, in the folder notes." \
  "speak:I don't have to click through a list. I just type the first letters, N, O, and the cursor is on notes." sleep:4 type:no said \
  "speak:Enter opens the folder. Then W, A, Enter, and here's my text." sleep:.2 enter sleep:1.8 type:wa sleep:.7 enter said \
  "speak:With the chart, the table, and the drawing in it." '11*down' sleep:.3 pagedown said sleep:1.2 ctrl+home \
  "say:Super + V splits the screen.|Super + O lists the programs." \
  "speak:Now I also want a browser next to it. Super and V splits the screen, and the new half shows my home folder again." sleep:2.6 super+v said \
  "speak:Then I press Super and O, and get a list of programs. I type browser, and press Enter." sleep:.8 super+o sleep:2.3 type:browser said enter "wait:$work/asks" sleep:.5 type:schemium.dev enter sleep:1.5 \
  "say:Two windows in one place:|Super + Tab switches between them" \
  "speak:The browser opened on top of the folder. The folder is still there: you can see both names up here, like tabs." \
  "speak:With Super and Tab I switch between them." sleep:.8 super+tab sleep:1.4 super+tab said sleep:.6 \
  "say:Super + ← and → go from side to side" \
  "speak:To get from one side to the other, I hold Super, and press the left or the right arrow." sleep:2.6 super+left sleep:1.3 super+right said \
  "say:Super + Q closes a window" super+tab \
  "speak:When I'm done with a window, like this folder, Super and Q closes it." sleep:2.6 super+q said sleep:.6 \
  "say:Super + Ctrl + → is another desktop" \
  "speak:And if the screen gets too full, I hold Super and Control, and press the right arrow." sleep:3.4 super+ctrl+right said \
  "speak:That takes me to a second desktop, with a new window. With the left arrow I'm back at my text." sleep:4.3 super+ctrl+left said sleep:.6 \
  "say:Free, at schemium.dev" \
  "speak:That's all you need to get around: Super with the arrows to switch windows, Super and O for programs, and in a folder you just type the name." \
  "speak:Skeemium is free, and you'll find it at Skee-mee-um dot dev." said sleep:2 mark:end
