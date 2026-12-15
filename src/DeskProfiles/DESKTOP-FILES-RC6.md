# DeskProfiles RC6 — Desktop Items Phase 1

## What changed
- Desktop Items lists actual **top-level files and folders** in Original Desktop, Clean, Work, Games, and **Public Desktop** (`C:\Users\Public\Desktop`). This inventory does not use the legacy ManagedShortcuts catalog.
- Select one or more `.lnk` / `.url` shortcuts, choose a destination, click Move or Copy, and confirm.
- Transfers never overwrite existing destination entries. They verify copied bytes by SHA-256 before removing a source during Move. On an interruption, both copies may exist; this is intentional and safer than losing the source.
- Public Desktop is visible separately; moving from it requires a second warning because this affects other Windows users.
- The existing layout saving, desktop switching, settings data, and legacy catalog remain untouched.

## Known limitations
- RC6 **does not yet support drop onto circles**, or Ctrl+X / Ctrl+V across a whole-desktop redirect. Those features need a separate clipboard/drag-and-drop prototype.
- File/folder operations are limited to shortcuts. Other files can be viewed and opened in Explorer, but cannot be moved from this page yet.
- Legacy managed shortcuts are temporarily **blocked from transfer** in this UI because the old reconciling engine may recreate them. No catalog data is deleted; the old shortcuts remain available in their physical folders.
- A shortcut on Public Desktop will be visible on all profiles. Installer-created files cannot always be forced to appear on Original Desktop. Move/Copy is a conscious action in RC6.
- The list is a snapshot; Refresh reloads it. Large folders are not traversed.

## Test plan
1. Back up profile folders, settings, and Original Desktop. Exit your running RC5 from the tray.
2. Build RC6 with `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\tools\Build-Release.ps1"`.
3. Launch **`dist\DeskProfiles-1.0.0-rc.6-win-x64-portable\DeskProfiles.exe`**, not an old `publish` build.
4. Go to Desktop Items. Browse Games, Work, Original Desktop, and Public Desktop. Confirm items match the actual physical folders, including files that were never scanned/imported.
5. Make a **new disposable shortcut** in Original Desktop, select it in Desktop Items, choose Games and Move. Confirm the shortcut is absent from Original and present in Games. Switch profiles and verify it works.
6. Try Copy instead. Confirm both copies exist. Try an existing filename in the destination; confirm no overwrite.
7. Test moving from Public Desktop only with a disposable `.lnk`, and observe the warning; test cancelling first.
8. Verify normal profile switching, layouts, wallpaper and tray exit still work.

**No Windows WPF build was run on the build-authoring environment.** These changes need a Windows compile and runtime test before release.
