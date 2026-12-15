# DeskProfiles v1.0 RC4 — Documents desktop storage and verified migration

## Storage
- Original Windows Desktop remains where Windows already stores it. It is **not** moved.
- New managed Desktop profiles are stored in `Documents\DeskProfiles Desktops\Profiles\<stable id>`.
- Existing profiles stay at their old path until the explicit migration completes.
- Application settings, logs, and recovery metadata stay in `%LOCALAPPDATA%\DeskProfiles`.
- Renaming profiles does not move their folders; deleting preserves files and metadata.

## Important: migration is offline and requires confirmation
1. Back up `%LOCALAPPDATA%\DeskProfiles` and any irreplaceable Desktop files to another drive before migrating.
2. Exit DeskProfiles from the **system tray** and confirm Original Desktop is active. Do not force terminate.
3. Extract this RC4 source and build the portable release with `tools\Build-Release.ps1`.
4. From project root, run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\tools\Migrate-Desktops-To-Documents.ps1"`.
5. Review printed per-profile paths and type `MIGRATE` to proceed.
6. Each tree is copied, file count, directory count, and SHA-256 hashes are verified; **only then** is `settings.json` switched to the new absolute paths.
7. Launch new RC4 EXE, open Work/Games, confirm files and switch back to Original Desktop, then exit and restart again.
8. **Leave old AppData profile folders untouched.** They are intentionally retained as rollback backups.

If the destination folder already exists, the script stops rather than merging/overwriting it. If a junction/symlink is found, it also stops; this avoids copying data from linked external locations. If Documents is managed by OneDrive, consider its sync policy and free space before migrating. File copies may temporarily double storage usage.

## Rollback
Stop DeskProfiles normally. The migration creates `settings.json.pre-documents-migration-<timestamp>.bak`. To roll back, first copy current settings elsewhere, then restore that backup as `settings.json`. Old AppData profile directories remain available. Do not do this while DeskProfiles runs.

**Note:** No installer/uninstaller is included. Profile desktops in Documents are user data and must never be removed by an installer/uninstaller.
