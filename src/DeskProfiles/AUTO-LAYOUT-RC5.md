# DeskProfiles v1.0 RC5 — automatic outgoing layout save

Every successful profile-switch attempt first captures and persists the outgoing profile icon positions while the outgoing desktop folder is still active. The normal tray Exit sequence also captures the outgoing profile before restoring Original Desktop. Save Layout remains available for explicit snapshots.

Safety guards:
- Captures only if current monitor topology matches the known stable topology.
- Confirms the Windows Desktop folder corresponds to the currently active profile.
- Ignores an empty icon inventory rather than replacing an existing layout.
- Merges captured positions with saved entries for temporarily hidden icons.
- Logs `[AUTO LAYOUT]` saves and skips.
- No continuous polling or timer was added. Changes are captured when switching or exiting, not immediately at every mouse drag. Unexpected process termination before switch/exit may lose the most recent rearrangement.

## Build and test

Exit all running DeskProfiles copies from the tray. Run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\Build-Release.ps1`. Launch `dist\DeskProfiles-1.0.0-rc.5-win-x64-portable\DeskProfiles.exe` (not old publish EXE). Test Work: arrange an icon without pressing Save; switch to Games, then back to Work. Restart and test again, then test tray Exit from Games, and test two-monitor changes.

The release package is a source archive. This environment cannot compile the WPF project; Windows test is required. Maintain AppData and Documents backups until RC5 is tested.
