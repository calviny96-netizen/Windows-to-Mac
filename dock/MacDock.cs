// MacDock - a tiny macOS-style dock for Windows 10/11 (WPF, .NET Framework 4.x).
// Build: build-dock.ps1   Config: dock.txt next to the exe (Name|Path[|iconFile,index])
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Effects;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using System.Windows.Threading;

class DockItem {
    public string Name, Path, IconFile; public int IconIndex; public bool Separator;
    public Image Img; public Ellipse Dot; public FrameworkElement Host; public string ProcName;
}

class MacDock : Window {
    const double Base = 50, MaxScale = 1.6, Reach = 130, BarH = 66;
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern uint PrivateExtractIcons(string file, int idx, int cx, int cy, IntPtr[] icons, int[] ids, uint n, uint flags);
    [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
    [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h, int i, int v);

    // AppBar: reserve the dock strip so maximized windows stop above it.
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int left, top, right, bottom; }
    [StructLayout(LayoutKind.Sequential)] struct APPBARDATA { public int cbSize; public IntPtr hWnd; public uint uCallbackMessage; public uint uEdge; public RECT rc; public IntPtr lParam; }
    [DllImport("shell32.dll")] static extern IntPtr SHAppBarMessage(uint msg, ref APPBARDATA d);
    const double Reserve = BarH + 6; // dock height + gap, in DIPs
    bool appBarRegistered;
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern uint RegisterWindowMessage(string s);

    APPBARDATA NewAbd() {
        var d = new APPBARDATA(); d.cbSize = Marshal.SizeOf(typeof(APPBARDATA));
        d.hWnd = new WindowInteropHelper(this).Handle; return d;
    }

    void RegisterAppBar() {
        var d = NewAbd();
        if (!appBarRegistered) { d.uCallbackMessage = 0x8000 + 77; SHAppBarMessage(0, ref d); appBarRegistered = true; } // ABM_NEW
        var src = PresentationSource.FromVisual(this);
        double sy = src != null ? src.CompositionTarget.TransformToDevice.M22 : 1;
        int w = (int)System.Windows.Forms.Screen.PrimaryScreen.Bounds.Width, h = System.Windows.Forms.Screen.PrimaryScreen.Bounds.Height;
        d.uEdge = 3; // ABE_BOTTOM
        d.rc.left = 0; d.rc.right = w; d.rc.bottom = h; d.rc.top = h - (int)Math.Round(Reserve * sy);
        SHAppBarMessage(2, ref d);                     // ABM_QUERYPOS
        d.rc.top = d.rc.bottom - (int)Math.Round(Reserve * sy);
        SHAppBarMessage(3, ref d);                     // ABM_SETPOS
    }

    void UnregisterAppBar() { if (!appBarRegistered) return; var d = NewAbd(); SHAppBarMessage(1, ref d); appBarRegistered = false; } // ABM_REMOVE

    List<DockItem> items = new List<DockItem>();
    StackPanel row = new StackPanel { Orientation = Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Bottom, HorizontalAlignment = HorizontalAlignment.Center, Margin = new Thickness(10, 0, 10, 9) };
    Border bar, label; TextBlock labelText; Canvas overlay = new Canvas { IsHitTestVisible = false };

    [STAThread] static void Main() {
        bool created; var m = new System.Threading.Mutex(true, "MacDockSingleInstance", out created);
        if (!created) return;
        new Application().Run(new MacDock());
        GC.KeepAlive(m);
    }

    MacDock() {
        WindowStyle = WindowStyle.None; AllowsTransparency = true; Background = Brushes.Transparent;
        Topmost = true; ShowInTaskbar = false; ResizeMode = ResizeMode.NoResize; Title = "MacDock";
        SizeToContent = SizeToContent.Width; Height = Base * MaxScale + 60;
        UseLayoutRounding = true; TextOptions.SetTextFormattingMode(this, TextFormattingMode.Display);

        bar = new Border {
            Height = BarH, VerticalAlignment = VerticalAlignment.Bottom, CornerRadius = new CornerRadius(20),
            Background = new SolidColorBrush(Color.FromArgb(0x70, 0xF4, 0xF4, 0xF6)),
            BorderBrush = new SolidColorBrush(Color.FromArgb(0x90, 0xFF, 0xFF, 0xFF)), BorderThickness = new Thickness(1),
            Margin = new Thickness(0, 0, 0, 4),
            Effect = new DropShadowEffect { BlurRadius = 24, ShadowDepth = 4, Opacity = 0.35, Color = Colors.Black }
        };
        labelText = new TextBlock { Foreground = new SolidColorBrush(Color.FromRgb(0x1d, 0x1d, 0x1f)), FontFamily = new FontFamily("Segoe UI"), FontSize = 13 };
        label = new Border { Child = labelText, Padding = new Thickness(10, 3, 10, 4), CornerRadius = new CornerRadius(7),
            Background = new SolidColorBrush(Color.FromArgb(0xE6, 0xF2, 0xF2, 0xF4)), Visibility = Visibility.Collapsed,
            Effect = new DropShadowEffect { BlurRadius = 8, ShadowDepth = 1, Opacity = 0.3 } };
        overlay.Children.Add(label);

        var root = new Grid();
        root.Children.Add(bar); root.Children.Add(row); root.Children.Add(overlay);
        Content = root;

        LoadConfig();
        foreach (var it in items) row.Children.Add(Build(it));

        row.MouseMove += (s, e) => Magnify(e.GetPosition(row).X);
        root.MouseLeave += (s, e) => { Magnify(double.NaN); label.Visibility = Visibility.Collapsed; };
        SizeChanged += (s, e) => Place();
        Loaded += (s, e) => {
            var h = new WindowInteropHelper(this).Handle;
            SetWindowLong(h, -20, GetWindowLong(h, -20) | 0x80); // WS_EX_TOOLWINDOW: hide from Alt+Tab
            Place(); RegisterAppBar(); RefreshRunning();
            // Re-register the reserved strip when Explorer restarts.
            uint taskbarCreated = RegisterWindowMessage("TaskbarCreated");
            HwndSource.FromHwnd(h).AddHook((IntPtr hw, int msg, IntPtr wp, IntPtr lp, ref bool handled) => {
                if ((uint)msg == taskbarCreated) { appBarRegistered = false; RegisterAppBar(); }
                return IntPtr.Zero;
            });
        };
        Closed += (s, e) => UnregisterAppBar();        var t = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2) };
        t.Tick += (s, e) => RefreshRunning(); t.Start();
        Microsoft.Win32.SystemEvents.DisplaySettingsChanged += (s, e) => Dispatcher.Invoke(() => { Place(); RegisterAppBar(); });
    }

    void Place() {
        var wa = SystemParameters.PrimaryScreenWidth; var hgt = SystemParameters.PrimaryScreenHeight;
        Left = (wa - ActualWidth) / 2; Top = hgt - Height - 2;
    }

    void LoadConfig() {
        var dir = AppDomain.CurrentDomain.BaseDirectory; var cfg = System.IO.Path.Combine(dir, "dock.txt");
        var lines = File.Exists(cfg) ? File.ReadAllLines(cfg) : new[] {
            @"Finder|C:\Windows\explorer.exe", @"Terminal|C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe",
            @"Notes|C:\Windows\System32\notepad.exe", "-", @"Trash|shell:RecycleBinFolder|C:\Windows\System32\imageres.dll,50" };
        foreach (var raw in lines) {
            var l = Environment.ExpandEnvironmentVariables(raw.Trim());
            if (l.Length == 0 || l.StartsWith("#")) continue;
            if (l == "-") { items.Add(new DockItem { Separator = true }); continue; }
            var p = l.Split('|'); if (p.Length < 2) continue;
            var it = new DockItem { Name = p[0], Path = p[1], IconFile = p[1] };
            if (p.Length > 2) { var ic = p[2].Split(','); it.IconFile = ic[0]; if (ic.Length > 1) int.TryParse(ic[1], out it.IconIndex); }
            if (it.Path.EndsWith(".exe", StringComparison.OrdinalIgnoreCase)) {
                if (!File.Exists(it.Path)) continue;
                it.ProcName = System.IO.Path.GetFileNameWithoutExtension(it.Path).ToLowerInvariant();
            }
            items.Add(it);
        }
    }

    ImageSource LoadIcon(string file, int idx) {
        var h = new IntPtr[1]; var ids = new int[1];
        try {
            if (PrivateExtractIcons(file, idx, 256, 256, h, ids, 1, 0) > 0 && h[0] != IntPtr.Zero) {
                var src = Imaging.CreateBitmapSourceFromHIcon(h[0], Int32Rect.Empty, BitmapSizeOptions.FromEmptyOptions());
                src.Freeze(); return src;
            }
        } catch { } finally { if (h[0] != IntPtr.Zero) DestroyIcon(h[0]); }
        return null;
    }

    FrameworkElement Build(DockItem it) {
        if (it.Separator) {
            var sep = new Rectangle { Width = 1, Height = 40, Margin = new Thickness(8, 0, 8, 8), Fill = new SolidColorBrush(Color.FromArgb(0x60, 0x30, 0x30, 0x30)), VerticalAlignment = VerticalAlignment.Bottom };
            it.Host = sep; return sep;
        }
        it.Img = new Image { Source = LoadIcon(it.IconFile, it.IconIndex), Width = Base, Height = Base, Stretch = Stretch.Uniform };
        RenderOptions.SetBitmapScalingMode(it.Img, BitmapScalingMode.HighQuality);
        it.Dot = new Ellipse { Width = 4, Height = 4, Fill = new SolidColorBrush(Color.FromArgb(0xCC, 0x20, 0x20, 0x20)), Margin = new Thickness(0, 3, 0, 0), Visibility = Visibility.Hidden };
        var sp = new StackPanel { VerticalAlignment = VerticalAlignment.Bottom, Margin = new Thickness(4, 0, 4, 0), Background = Brushes.Transparent, Cursor = Cursors.Hand };
        sp.Children.Add(it.Img); sp.Children.Add(it.Dot);
        sp.RenderTransform = new TranslateTransform();
        sp.MouseEnter += (s, e) => ShowLabel(it);
        sp.MouseLeftButtonUp += (s, e) => Launch(it, sp);
        it.Host = sp; return sp;
    }

    void ShowLabel(DockItem it) {
        labelText.Text = it.Name; label.Visibility = Visibility.Visible;
        Dispatcher.BeginInvoke(new Action(() => {
            label.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
            var pt = it.Img.TranslatePoint(new Point(it.Img.ActualWidth / 2, 0), overlay);
            Canvas.SetLeft(label, pt.X - label.DesiredSize.Width / 2);
            Canvas.SetTop(label, Math.Max(0, pt.Y - label.DesiredSize.Height - 8));
        }), DispatcherPriority.Render);
    }

    void Magnify(double x) {
        double cursor = 0;
        foreach (var it in items) {
            if (it.Img == null) { cursor += it.Host.ActualWidth + 16; continue; }
            double center = cursor + 4 + Base / 2, s = 1;
            if (!double.IsNaN(x)) { var d = Math.Abs(x - center); if (d < Reach) s = 1 + (MaxScale - 1) * Math.Cos(d / Reach * Math.PI / 2); }
            it.Img.Width = it.Img.Height = Base * s;
            cursor += Base + 8;
        }
    }

    void Launch(DockItem it, FrameworkElement host) {
        try { Process.Start(new ProcessStartInfo(it.Path) { UseShellExecute = true }); } catch (Exception ex) { MessageBox.Show(ex.Message, "MacDock"); return; }
        var tt = (TranslateTransform)host.RenderTransform;
        var a = new DoubleAnimation(0, -18, TimeSpan.FromMilliseconds(180)) { AutoReverse = true, RepeatBehavior = new RepeatBehavior(2), EasingFunction = new QuadraticEase() };
        tt.BeginAnimation(TranslateTransform.YProperty, a);
    }

    void RefreshRunning() {
        HashSet<string> names;
        try { names = new HashSet<string>(Process.GetProcesses().Where(p => p.MainWindowHandle != IntPtr.Zero || p.ProcessName.ToLowerInvariant() == "explorer").Select(p => p.ProcessName.ToLowerInvariant())); }
        catch { return; }
        foreach (var it in items) if (it.Dot != null) it.Dot.Visibility = it.ProcName != null && names.Contains(it.ProcName) ? Visibility.Visible : Visibility.Hidden;
    }
}
