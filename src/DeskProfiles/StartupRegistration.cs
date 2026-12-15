using Microsoft.Win32;
using System.IO;

namespace DeskProfiles;

/// <summary>Per-user sign-in startup (no administrator rights or scheduled task).</summary>
public static class StartupRegistration
{
    private const string RegistryPath = @"Software\Microsoft\Windows\CurrentVersion\Run";
    private const string ValueName = "DeskProfiles";

    public static bool IsEnabled()
    {
        using var run = Registry.CurrentUser.OpenSubKey(RegistryPath, writable: false);
        return run?.GetValue(ValueName) is string command && !string.IsNullOrWhiteSpace(command);
    }

    private static string ExecutablePath()
    {
        string executable = Path.Combine(AppContext.BaseDirectory, "DeskProfiles.exe");
        if (!File.Exists(executable))
            throw new FileNotFoundException("Cannot find DeskProfiles.exe. Build or publish the app before enabling startup.", executable);
        return Path.GetFullPath(executable);
    }

    // Running a Debug build must never silently replace a valid portable release
    // registration (and registering Debug explicitly would break on the next rebuild).
    private static bool IsDevelopmentOutput(string executable)
    {
        string normalized = executable.Replace('/', '\\');
        return normalized.Contains(@"\bin\Debug\", StringComparison.OrdinalIgnoreCase)
            || normalized.Contains(@"\bin\Release\", StringComparison.OrdinalIgnoreCase);
    }

    private static string StartupCommand(string executable) => $"\"{executable}\" --startup";

    /// <summary>
    /// Repoint an already-enabled Run entry to the running portable EXE, for instance
    /// after moving it out of the build folder. Never create a startup entry if none exists.
    /// </summary>
    public static bool RepairExistingRegistration()
    {
        using var run = Registry.CurrentUser.OpenSubKey(RegistryPath, writable: true);
        if (run?.GetValue(ValueName) is not string existing || string.IsNullOrWhiteSpace(existing))
            return false;

        string executable = ExecutablePath();
        if (IsDevelopmentOutput(executable)) return false;
        string desired = StartupCommand(executable);
        if (string.Equals(existing.Trim(), desired, StringComparison.OrdinalIgnoreCase)) return false;
        run.SetValue(ValueName, desired, RegistryValueKind.String);
        return true;
    }

    public static void SetEnabled(bool enabled)
    {
        if (!enabled)
        {
            using var existing = Registry.CurrentUser.OpenSubKey(RegistryPath, writable: true);
            existing?.DeleteValue(ValueName, throwOnMissingValue: false);
            return;
        }

        string executable = ExecutablePath();
        if (IsDevelopmentOutput(executable))
            throw new InvalidOperationException("Start with Windows must be enabled from the portable DeskProfiles.exe, not a Debug/Release build output. Launch the portable app, then enable the checkbox.");

        using var run = Registry.CurrentUser.CreateSubKey(RegistryPath, writable: true)
            ?? throw new InvalidOperationException("Cannot open the current user's Windows startup registry key.");
        run.SetValue(ValueName, StartupCommand(executable), RegistryValueKind.String);
    }
}
