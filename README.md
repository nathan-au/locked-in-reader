# Locked In Reader

A macOS app that locks your Mac to a single PDF until a timer runs out.

## How it works

1. Choose a PDF and a duration.
2. Press **Lock in**. The app covers every display and switches on kiosk mode:
   Dock and menu bar hidden, Cmd+Tab, Cmd+H, Cmd+Opt+Esc (force quit) and
   logout disabled. Cmd+Q / Cmd+W are ignored. The Mac won't idle-sleep.
3. Read. When the timer hits zero, everything unlocks and you're back at the setup screen.

If the app is killed or relaunched mid-session it drops straight back into the
lock with the remaining time.

## Build and run

```sh
swift run                  # run from the terminal (debug)
./scripts/build_app.sh     # produces build/LockedInReader.app
```

Try a short 1-minute session first to confirm the lock
behaves on your machine.

## Layout

```
Sources/LockedInReader/
  App/      entry point, AppDelegate (phase switching, menu, shortcuts)
  Models/   AppModel (state + timer), SessionStore (persistence)
  Lock/     LockController (kiosk options, cover windows, watchdog, sleep assertion)
  Views/    SetupView, ReaderView, PDFReaderView
scripts/    build_app.sh
samples/    local test PDFs (gitignored)
```

## Known limits

- Holding the power button, or a hard crash of macOS, can't be prevented.
- Cmd+Ctrl+Q (lock screen) isn't blockable; the timer keeps running regardless.
