# DeskProfiles 1.0.0-rc.1 — Windows release acceptance test

Build from source (project root):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\Build-Release.ps1
```

Output: `dist\DeskProfiles-1.0.0-rc.1-win-x64-portable.zip`.
The portable EXE lives in the identically named extracted folder.

Before testing: back up `C:\Users\<you>\Desktop` and `%LOCALAPPDATA%\DeskProfiles`.
Exit any previous instance via the tray and copy the release to a **separate** permanent folder.

- [ ] Run EXE by double-clicking. It starts with **Original Desktop** even if Games was last active.
- [ ] Switch Original → Work → Games → Original; shortcuts, wallpaper, saved positions match.
- [ ] With Games active, attempt to start a second EXE. Warning appears; Games stays active and unchanged.
- [ ] Exit via tray with Games active. Original Desktop appears with saved layout and original wallpaper.
- [ ] Relaunch. Starts Original Desktop again (not last used Games).
- [ ] Switch profile, restart Windows normally, launch app manually after sign-in: starts Original Desktop.
- [ ] Enable Start with Windows only once the manual reboot test passes, reboot, verify it starts safely.
- [ ] Plug/unplug secondary monitor (if available): layout behavior acceptable; no lost shortcuts.
- [ ] Verify the experimental indicator separately; leave its checkbox **off** for baseline release testing.
- [ ] Confirm the recovery script is present in extracted package, and that backups are available.
- [ ] Inspect `%LOCALAPPDATA%\DeskProfiles\logs` for errors and unexpected redirections.

**Fail conditions**: missing desktop items, wrong Desktop folder, inability to restore
Original Desktop, wallpaper not restored on exit, or second process changing the
Desktop. Stop release and keep original project + recovery script available.

**Known limitations**: Desktop indicator is experimental; different wallpaper styles
(Spotlight/slideshow/multi-monitor wallpapers) may not restore completely.
A standard installer/uninstaller is NOT yet included; portable uninstall must be
performed only after Exit and Desktop verification.

Release gate: only after acceptance tests pass should this package be relabeled
as stable v1.0.0. Do not equate a successful publish with a verified stable release.


## RC4 Documents migration tests
- [ ] Keep original Desktop physically in its original Windows folder.
- [ ] Run offline migration with confirmation; check SHA-256 validation completes.
- [ ] Check Work/Games files visible and profile Open files points to Documents.
- [ ] Check profile rename retains the same folder.
- [ ] Check tray Exit restores Original Desktop path/layout/wallpaper.
- [ ] Check startup uses Original Desktop and Windows autostart still works.
- [ ] Check previous AppData folders and settings backup were preserved.
