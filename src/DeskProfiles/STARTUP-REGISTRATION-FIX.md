# Startup registration fix — v1.0 RC1

Windows per-user startup uses `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`, value `DeskProfiles`.

- If startup is enabled and the **portable** DeskProfiles EXE is moved, launching it updates the existing registry command to the currently running executable, retaining `--startup`.
- If startup is disabled, nothing is registered automatically.
- Debug/Release build output under `bin` is deliberately refused for enabling startup; running a development build will not replace the portable registration.
- The app logs repairs as `[STARTUP] Repaired Windows startup registration to current portable executable.`
- Always extract the portable release into a permanent directory before launching and enabling startup. Updating a registered portable executable in place is supported while the app is exited.

After running the portable EXE, verify with:

```powershell
Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name DeskProfiles
```

The output should be the quoted absolute path to that EXE followed by `--startup`.

If it still does not start on login, inspect Task Manager > Startup apps and Windows startup app policy before changing registry values manually.
