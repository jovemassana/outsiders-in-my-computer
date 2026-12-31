# outsiders-in-my-computer

**Can somebody else get into your computer? One file looks for signs of it, changes nothing and answers in plain words.** Get it for [Windows](windows.ps1) or [Mac](mac.sh).

**This is an experiment.** It knows a list of names and a few rules. A remote-control program that is signed and not on that list is called fine, and so are some of Windows' own tools when they start something else. "Fine" does not mean that nobody is in here.

You let a "support technician" connect once. An old work account is still linked. An ex set up the laptop. Would you know?

![Three answers: look first, do you know this, fine. On 112 invented lines it had never seen, it pointed out 53 of 56 that deserved a look, asked a needless question about 8 of 56 harmless ones and called none of the harmless ones LOOK FIRST](result.svg)

It reads three things and changes nothing:

1. What starts by itself.
2. What runs on a timer.
3. Who may see or control this computer: remote-control programs, open doors such as Remote Desktop, companies that manage it, other administrators.

Then it gives one of three answers for each item: **LOOK FIRST**, **DO YOU KNOW THIS?** or **fine**.

```
LOOK FIRST (1)
  - Printer Helper  [starts at sign-in]
      it has the name of a Windows program but is not in the Windows folder
DO YOU KNOW THIS? (2)
  - AnyDesk  [service]
      AnyDesk lets somebody else see or control this computer. Did you install it?
  - another administrator: PC\helper  [can control this PC]
      this account can change everything here. Do you know whose it is?
FINE: 96 more
```

**Afraid of somebody close to you?** Do not run this on that computer, and do not remove anything yet: they may see it. Use a device they never touched and talk to a local support service.

## Try it in one minute

Open [windows.ps1](windows.ps1) or [mac.sh](mac.sh) and read it first: it is plain text. The download button is above the text. Never run a line from a stranger that you cannot read, this one included.

**Windows**: open PowerShell and paste both lines.

```
cd ~\Downloads
powershell -NoProfile -ExecutionPolicy Bypass -File windows.ps1
```

**Mac**: open Terminal and paste both lines. If the Mac asks whether Terminal may read Downloads, that is for reading this file.

```
cd ~/Downloads
bash mac.sh
```

No password, nothing to install. It saves nothing and sends your results nowhere. Windows itself may ask a certificate server whether a signature is still good. Your user name is hidden in the output where the tool recognises it. Read the output before you show it to somebody.

## Something looks odd. What now?

- It is a question, not proof. Search the name, or ask somebody who knows computers. Do not delete it first.
- If you let a stranger connect: go offline, call your bank, and change your passwords from **another** device. Then have the computer checked or reset: removing their program is not enough.

## Why three answers

Most checks trust a program when its maker has signed it. AnyDesk is signed. So is software sold to watch a partner. A signature says who made a program, not that you wanted it.

A program cannot know whether you wanted it. You can, in one second. So it asks, and it asks little: everything signed and ordinary goes into one line, "Who made the rest?", with the names of the makers. On Windows it leaves out Microsoft itself.

## How well does it work?

One AI wrote 120 lines as they appear on real computers: normal apps, scam tools, spyware, hobby scripts. A second AI marked each one: look, fine, or either way. Neither had seen the rules of this tool. The version was frozen before the set was opened. This tests the judgement, not the reading of a real computer: the Windows file was also run on a real PC, the Mac file only on the automatic test machine of GitHub.

| Final exam, 112 clear lines | Windows | Mac | Together |
|---|---|---|---|
| Deserved a look, pointed out | 28 of 29 | 25 of 27 | **53 of 56** |
| Harmless, left alone | 24 of 27 | 24 of 29 | **48 of 56** |
| Harmless, but LOOK FIRST | 0 | 0 | **0** |

The first version pointed out 48 of the 56. Its misses had two causes: signed programs made for watching, and honest programs that only open a door or start something else. Both are now rules.

After this exam the last three misses were repaired as well. It now gets all 56, but that proves nothing: it has seen them. So the line below prints 56, and for the 53, and for the 48 of the first version, you have only our word.

On Windows it now also reads four quieter places: the desktop program, the sign-in script and the old start lines of your own account, and programs that Windows was told to swap for another. The exam does not cover them. They were tried with invented values (`tests/pretend_windows.ps1`), and GitHub's test computer plants them for real (`tests/plant_windows.ps1`). Nobody has tried them on a computer that a stranger had changed.

Count today's version yourself: `python tests/score.py tests/exam2_cases.jsonl tests/exam2_labels.jsonl --show`

## What it does not see

- On Windows: Store apps that open at sign-in (look in Settings, Apps, Startup), services that start only when needed or inside Windows' own service program, timers that name no program, PowerShell's own start file, sign-in scripts set by a company, screen savers, programs that start when another one closes, Windows' own files if somebody replaced them (such as the help buttons of the sign-in screen), and parts loaded into Windows, Office or the desktop.
- On a Mac: apps that open at sign-in, helpers inside apps, and profiles for the whole Mac. It tells you where to look. Also Terminal's start files (such as `.zshrc`), the Mac's own timer folders, system extensions and add-ons to the sign-in screen.
- Programs it does not know. After the exam another AI wrote 15 lines to get past it, such as signed remote-control programs that are not on its list. It called all 15 fine. Those lines are not here, so you have only our word.
- Stolen passwords. Check the list of signed-in devices in your email account: it matters more than anything here.
- Browser extensions, drivers, and anything built to hide from the system.
- Some items that only an administrator may read. It says so when that happens.
- Your own scripts are asked about too. It cannot know that you wrote them.
- The exam is made of invented lines, written and marked by AI. It is not a test on infected computers.

For experts there is more: [Autoruns](https://learn.microsoft.com/sysinternals/downloads/autoruns) and [PersistenceSniper](https://github.com/last-byte/PersistenceSniper) on Windows, [KnockKnock](https://github.com/objective-see/KnockKnock) on Mac. They find more places. This one is a first look, for the person who asks: is it just me in here?

MIT licence.
