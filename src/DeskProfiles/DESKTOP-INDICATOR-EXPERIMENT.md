# Desktop profile indicator — v4 experimental controls

- **Show profile circles** creates a persistent standalone transparent WPF indicator. The previous foreground class check was too strict, so it no longer hides itself when Windows reports a taskbar or other foreground window. It is non-topmost by default: it may be covered by other apps.
- **Click circles to switch profiles** uses the existing activation code; when off, the window uses WS_EX_TRANSPARENT to pass mouse events to the underlying desktop.
- **Always on top** makes the indicator remain above other application windows. Default off.
- Positioned on the **primary monitor**, 2 pixels above the taskbar's working-area edge.
- The **Test circles** button remains a separate standalone diagnostic. It is not the checkbox-controlled widget.

## Test on Windows

1. Exit DeskProfiles from tray before publishing. Publish or build.
2. Check Show. Confirm circles appear after minimizing DeskProfiles.
3. Switch via circles and ensure the filled selection follows the active profile.
4. Uncheck Clickable, test clicking center: click should pass through and not switch.
5. Check Always on top, place another window across it and confirm it stays visible. Disable and confirm it can be covered.
6. Uncheck Show to close the persistent indicator. Restart app to confirm settings persistence.

This version is still experimental. Without always-on-top, the regular window is **not** parented into Explorer and therefore might be covered or have imperfect desktop-only behavior. Overlay performance should be low because it has no 350 ms foreground polling timer. The checkbox now works independently of the foreground-class heuristic. Linux checks were source/static only; Windows WPF build and runtime behavior have not been verified.
