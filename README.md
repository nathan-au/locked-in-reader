# Locked In Reader
A macOS app that locks your Mac to a single PDF until a timer runs out. **There is no early exit.**

<img width="672" height="500" alt="Screenshot 2026-12-07 at 00 14 08" src="https://github.com/user-attachments/assets/265b50b3-f075-4d13-8e55-f1607431f4e5" />

## Use it

1. Choose a PDF and a duration (1 to 180 minutes).
2. Press **Start Session**, then **Confirm**. Your Mac locks to the PDF.
3. Read. Use the left and right arrow keys to turn pages.
4. When the timer reaches zero, press **Exit Session**.

## Run it

Needs macOS 13+ and Swift 5.9+. Run these from the project root.

**Option 1: run from the terminal (for development)**

```sh
swift run
```

**Option 2: build the app**

```sh
./scripts/build_app.sh
cp -R "build/Locked In Reader.app" /Applications/
```

Then open **Locked In Reader** from Applications.

Try a 1-minute session first to check the lock on your machine.

## Details

- **What gets locked:** Dock and menu bar hidden. Cmd+Tab, Cmd+H, Cmd+Opt+Esc,
  logout, Cmd+Q, Cmd+W and Cmd+M are disabled. Other displays go black. The Mac
  won't idle-sleep.
- **Timer:** past zero it keeps counting into negative time (`-00:23`) until you exit.
- **Resume:** if the app is closed or killed mid-session, relaunching puts you back in
  the lock with the time left. If the time already ran out, you start at setup.
- **Your place:** each PDF reopens on the page you left, matched by file path. Moving
  or renaming the file starts it from page 1.
- **Limits:** holding the power button always works, and Cmd+Ctrl+Q (lock screen)
  can't be blocked; the timer keeps running regardless. A hard crash of macOS can't
  be prevented either.
