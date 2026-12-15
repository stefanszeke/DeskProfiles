DeskProfiles 1.0.0-rc.1 — portable release candidate (Windows 11)
==================================================================

BEFORE USING
- Keep a backup of your actual Desktop and %LOCALAPPDATA%\DeskProfiles.
- Never remove the DeskProfiles data folder while Desktop redirection is active.
- Do not run multiple different builds at the same time.

RUN
1. Extract the entire ZIP to a permanent location (for example C:\Apps\DeskProfiles).
2. Double-click DeskProfiles.exe. No PowerShell or separate .NET runtime required.
3. Start in Original Desktop; select other profiles as needed.
4. Close X hides/minimizes the app; choose Exit in the tray to restore Original Desktop.
5. Enable 'Start with Windows' from Settings ONLY after completing the restart test.
   If moving the executable later, disable and re-enable startup to update its path.

UPDATE
1. Use tray Exit, verify Original Desktop icons/wallpaper.
2. Keep a backup of the existing EXE folder and the app-data directory.
3. Extract the replacement release over the APP FILES ONLY. Preserve app data.

UNINSTALL THE PORTABLE BUILD
1. Use tray Exit and verify the Original Desktop folder, icons, and wallpaper.
2. Disable 'Start with Windows' in Settings before removing the application.
3. Remove the application executable folder only AFTER verifying original Desktop.
4. Retain %LOCALAPPDATA%\DeskProfiles as a backup until you are certain all
   profile desktop contents and custom shortcuts are no longer needed.

EMERGENCY RECOVERY
If an interrupted session leaves Desktop redirected and DeskProfiles won't start,
make sure no DeskProfiles process is running. Open PowerShell in this folder:
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Restore-OriginalDesktop.ps1
The script asks for explicit confirmation and restores only a recognized location.
It does NOT automatically recover wallpapers or saved icon positions.

STATUS
This version has NOT been compiled or run by the packager on Windows.
Interactive Desktop Indicator remains experimental; leave disabled if unreliable.
Do not distribute as a verified stable release until RELEASE-TEST-PLAN.md passes.


## RC4 Desktop file storage
New profile desktops are created under Windows Documents / DeskProfiles Desktops / Profiles. Existing desktops are NOT moved until you run tools/Migrate-Desktops-To-Documents.ps1 while DeskProfiles is closed. Read DOCUMENTS-MIGRATION-RC4.md in the source distribution before attempting migration.
