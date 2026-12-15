# DeskProfiles v1.0 RC3 — profile data safety

Changes:
- Deleting an active profile switches to Original Desktop first; deletion is cancelled if switching fails.
- Explicit warning shows the exact on-disk folder, which is never deleted.
- Deleted profile settings and folder path are saved in `%LOCALAPPDATA%\DeskProfiles\preserved-profiles` before removing the profile definition.
- After deletion, you can open the preserved folder.
- A new Open files button opens a profile desktop folder without needing to activate it.
- Renaming a profile preserves its existing desktop folder by pinning a stable storage ID.
- New profiles receive a unique storage ID so a deleted name reused later does not automatically reuse files belonging to an old profile.

IMPORTANT LIMITS:
- This does NOT move existing profile files out of LocalAppData. Do not remove `%LOCALAPPDATA%\DeskProfiles`.
- Recovery record is for manual recovery; automatic profile import is not yet implemented.
- This was checked statically, not compiled on Windows.
- Back up original Desktop and the entire DeskProfiles LocalAppData tree before testing.

Windows test sequence:
1. Back up `%LOCALAPPDATA%\DeskProfiles` to a separate location (outside the DeskProfiles app data tree).
2. Build with `tools\Build-Release.ps1`.
3. Create a NEW test profile, place a harmless sample file, rename the profile, confirm the file survives, then use Open files.
4. Activate that test profile and delete it. Confirm Original Desktop becomes active and the sample file remains on disk.
5. Check `%LOCALAPPDATA%\DeskProfiles\preserved-profiles` for a JSON record with the preserved folder location.
6. Create a new profile with the old name; confirm the previously preserved file does not silently reappear in it.
7. Exit from tray; confirm Original Desktop wallpaper and icon layout are preserved.

Do not test deletion with Work/Games until the test profile passes.
