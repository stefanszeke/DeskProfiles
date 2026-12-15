using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Shapes;
using Forms = System.Windows.Forms;
using WpfOrientation = System.Windows.Controls.Orientation;
using WpfBrushes = System.Windows.Media.Brushes;
using WpfColor = System.Windows.Media.Color;
using WpfHorizontalAlignment = System.Windows.HorizontalAlignment;
using WpfVerticalAlignment = System.Windows.VerticalAlignment;
using WpfCursors = System.Windows.Input.Cursors;

namespace DeskProfiles;

// Optional prototype: a non-topmost WPF window which is shown only when Explorer's
// desktop is in the foreground. Never reparent a WPF HWND across processes.
internal sealed class DesktopProfileIndicator : Window
{
    readonly Func<IReadOnlyList<Profile>> profiles;
    readonly Func<string> activeProfile;
    readonly Action<Profile> activateProfile;
    readonly StackPanel dots = new() { Orientation = WpfOrientation.Horizontal };
    bool clickable = true;
    bool alwaysOnTop;
    bool firstPlacement = true;
    bool closing;
    readonly bool standaloneTest;
    string lastStatus = "";

    void Status(string message)
    {
        if (lastStatus == message) return;
        lastStatus = message;
        Diagnostics.Info("[INDICATOR] " + message);
    }

    public DesktopProfileIndicator(Func<IReadOnlyList<Profile>> profiles, Func<string> activeProfile, Action<Profile> activateProfile, bool standaloneTest = false)
    {
        this.standaloneTest = standaloneTest;
        this.profiles = profiles;
        this.activeProfile = activeProfile;
        this.activateProfile = activateProfile;
        Title = "DeskProfiles desktop indicator";
        Width = 240;
        Height = 42;
        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        ShowInTaskbar = false;
        ShowActivated = false;
        AllowsTransparency = true;
        Background = WpfBrushes.Transparent;
        Top = -2000; Left = -2000;
        var container = new Border { Background = WpfBrushes.Transparent, Child = dots, HorizontalAlignment = WpfHorizontalAlignment.Center, VerticalAlignment = WpfVerticalAlignment.Center };
        Content = container;
        SourceInitialized += (_, _) => ApplyClickThrough();
        Loaded += (_, _) =>
        {
            if (standaloneTest)
            {
                var area = Forms.Screen.PrimaryScreen?.WorkingArea;
                if (area != null)
                {
                    // WPF Left/Top use logical units; center on the primary screen.
                    var dpi = VisualTreeHelper.GetDpi(this);
                    Left = (area.Value.Left + (area.Value.Width - Width * dpi.DpiScaleX) / 2) / dpi.DpiScaleX;
                    Top = (area.Value.Bottom - Height * dpi.DpiScaleY - 90) / dpi.DpiScaleY;
                }
                Status("Standalone test window visible (not attached to Explorer).");
            }
        };
        Refresh();
    }

    public void Refresh()
    {
        if (closing) return;
        dots.Children.Clear();
        foreach (var p in profiles())
        {
            bool selected = p.Name == activeProfile();
            var circle = new Ellipse
            {
                Width = 17, Height = 17,
                Stroke = selected ? WpfBrushes.WhiteSmoke : new SolidColorBrush(WpfColor.FromArgb(190, 170, 180, 193)),
                StrokeThickness = 1.5,
                // Nonzero alpha matters: layered WPF windows can pass clicks through
                // fully transparent pixels even when WPF hit-testing succeeds.
                Fill = WpfBrushes.Transparent
            };
            var dot = new Ellipse { Width = 7, Height = 7, Fill = WpfBrushes.WhiteSmoke,
                HorizontalAlignment = WpfHorizontalAlignment.Center, VerticalAlignment = WpfVerticalAlignment.Center,
                Visibility = selected ? Visibility.Visible : Visibility.Collapsed };
            // A transparent hit-test surface makes the entire center clickable.
            var clickSurface = new SolidColorBrush(WpfColor.FromArgb(1, 255, 255, 255));
            var grid = new Grid { Width = 31, Height = 34, Background = WpfBrushes.Transparent };
            grid.Children.Add(circle);
            circle.HorizontalAlignment = WpfHorizontalAlignment.Center;
            circle.VerticalAlignment = WpfVerticalAlignment.Center;
            grid.Children.Add(dot);
            var button = new Border { Width = 31, Height = 34, Background = clickSurface, Child = grid, Cursor = WpfCursors.Hand, ToolTip = p.Name, IsHitTestVisible = true };
            button.MouseEnter += (_, _) => circle.Stroke = WpfBrushes.White;
            button.MouseLeave += (_, _) => circle.Stroke = selected ? WpfBrushes.WhiteSmoke : new SolidColorBrush(WpfColor.FromArgb(190, 170, 180, 193));
            button.MouseLeftButtonUp += (_, e) => { if (!clickable) return; e.Handled = true; activateProfile(p); };
            dots.Children.Add(button);
        }
        Width = Math.Max(70, dots.Children.Count * 31 + 10);
        if (!standaloneTest) PositionIndicator();
    }

    // A normal WPF window stays visible when enabled. A strict foreground-class
    // filter previously hid it even when the desktop was displayed (e.g. taskbar
    // foreground after minimizing the settings window).
    public void Configure(bool allowClicks, bool onTop)
    {
        clickable = allowClicks;
        alwaysOnTop = onTop;
        Topmost = alwaysOnTop;
        ApplyClickThrough();
        PositionIndicator();
        Status($"Configured: clickable={clickable}, alwaysOnTop={alwaysOnTop}.");
    }

    void ApplyClickThrough()
    {
        var hwnd = new WindowInteropHelper(this).Handle;
        if (hwnd == IntPtr.Zero) return;
        // WS_EX_TRANSPARENT with a layered transparent WPF window lets mouse
        // events pass through the *whole* indicator when clicks are disabled.
        const int GWL_EXSTYLE = -20;
        const long WS_EX_TRANSPARENT = 0x20;
        long style = GetWindowLongPtr(hwnd, GWL_EXSTYLE).ToInt64();
        long desired = clickable ? style & ~WS_EX_TRANSPARENT : style | WS_EX_TRANSPARENT;
        if (style != desired)
            SetWindowLongPtr(hwnd, GWL_EXSTYLE, new IntPtr(desired));
    }

    void PositionIndicator()
    {
        if (closing || standaloneTest) return;
        var hwnd = new WindowInteropHelper(this).Handle;
        if (hwnd == IntPtr.Zero) return;
        var screen = Forms.Screen.PrimaryScreen;
        if (screen == null) { Status("Primary screen unavailable."); return; }
        var dpi = VisualTreeHelper.GetDpi(this);
        int width = (int)Math.Ceiling(Width * dpi.DpiScaleX);
        int height = (int)Math.Ceiling(Height * dpi.DpiScaleY);
        int x = screen.WorkingArea.Left + (screen.WorkingArea.Width - width) / 2;
        // Just above the taskbar, with a 2px margin instead of 13px.
        int y = screen.WorkingArea.Bottom - height - 2;
        if (!SetWindowPos(hwnd, IntPtr.Zero, x, y, width, height, SWP_NOACTIVATE | SWP_SHOWWINDOW | (firstPlacement ? 0u : SWP_NOZORDER)))
            Status("Position/show failed; Win32 error=" + Marshal.GetLastWin32Error());
        else
        {
            firstPlacement = false;
            Status($"Positioned on primary monitor; visible={IsVisible}, x={x}, y={y}, topmost={alwaysOnTop}.");
        }
    }

    protected override void OnClosed(EventArgs e)
    {
        closing = true;
        base.OnClosed(e);
    }

    const uint SWP_NOACTIVATE = 0x0010;
    const uint SWP_SHOWWINDOW = 0x0040;
    const uint SWP_NOZORDER = 0x0004;
    [DllImport("user32.dll", SetLastError = true)] static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int width, int height, uint flags);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW", SetLastError = true)] static extern IntPtr GetWindowLongPtr(IntPtr hwnd, int index);
    [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW", SetLastError = true)] static extern IntPtr SetWindowLongPtr(IntPtr hwnd, int index, IntPtr value);
}
