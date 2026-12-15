# DeskProfiles v1.0 RC2 — startup & tray icon

- New Settings checkbox: **Start on Original Desktop when DeskProfiles launches** (enabled by default, including existing settings without this field).
- The setting works for both Windows auto-start and manual EXE launches. Disabling it resumes the last saved profile, matching previous behavior.
- When enabled: startup selects Original Desktop, requests its saved wallpaper, and uses the existing whole-Desktop startup icon layout restore.
- New native Windows `.ico` packaged as WPF resource, app icon, and Windows tray icon.
- Existing single-instance, layout, wallpaper exit-recovery behavior retained.

## Windows test
1. Exit the running EXE **from its tray** before building; do not force kill it.
2. `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\tools\Publish-Portable.ps1"`
3. Enable Start on Original Desktop, switch to Games, exit via tray, then relaunch. Confirm Original Desktop selection, wallpaper and icons.
4. Switch to Games and **restart Windows with the program still running**. After sign-in, confirm Original Desktop, wallpaper and icon layout.
5. Uncheck the new box, choose Games, exit normally, relaunch, verify the previous Games-resume behavior (re-enable afterward).
6. Confirm custom icon appears in tray and on app window/EXE, without extra windows; test two-instance rejection and exit restoration.

Release-candidate source: static XAML/ZIP verification only; a Windows build and tests are required.
