using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;

namespace SkillTimer;

internal sealed partial class SharedKeyboard : IDisposable
{
    private const int InputMessage = 0x00FF;
    private const int DeviceChangeMessage = 0x00FE;
    private const uint Remove = 0x00000001;
    private const uint InputSink = 0x00000100;
    private const uint DeviceNotify = 0x00002000;
    private const uint ReadInput = 0x10000003;
    private readonly HwndSource source;
    private readonly Dictionary<int, Action> actions = [];
    private readonly HashSet<(nint Device, int Key)> held = [];
    private string? game;

    public SharedKeyboard(Window window)
    {
        source = HwndSource.FromHwnd(new WindowInteropHelper(window).Handle)!;
        source.AddHook(OnMessage);
    }

    public bool Start(string process, IEnumerable<(string Key, Action Action)> bindings)
    {
        Stop();
        if (!RegisterDevice(InputSink | DeviceNotify, source.Handle)) return false;
        foreach (var binding in bindings) actions.Add(Hotkeys.VirtualKey(binding.Key), binding.Action);
        game = process;
        return true;
    }

    public void Stop()
    {
        if (game is not null) RegisterDevice(Remove, 0);
        game = null;
        actions.Clear();
        held.Clear();
    }

    public static string? ForegroundGame()
    {
        nint window = GetForegroundWindow();
        if (window == 0) return null;
        GetWindowThreadProcessId(window, out uint pid);
        if (pid == 0 || pid == Environment.ProcessId) return null;
        try
        {
            using var process = Process.GetProcessById((int)pid);
            return process.ProcessName;
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException or System.ComponentModel.Win32Exception)
        {
            return null;
        }
    }

    private nint OnMessage(nint hwnd, int message, nint wParam, nint lParam, ref bool handled)
    {
        if (message == DeviceChangeMessage && wParam == 2)
            held.RemoveWhere(key => key.Device == lParam);
        if (message != InputMessage || game is null) return 0;

        uint size = (uint)Marshal.SizeOf<RawInput>();
        uint result = GetRawInputData(lParam, ReadInput, out var input, ref size, (uint)Marshal.SizeOf<RawHeader>());
        if (result != size || result < Marshal.SizeOf<RawInput>() || input.Header.Type != 1) return 0;

        int key = input.Keyboard.VirtualKey;
        if (key == 0x10) key = input.Keyboard.ScanCode == 0x36 ? 0xA1 : 0xA0;
        if (!actions.TryGetValue(key, out var action)) return 0;
        var press = (input.Header.Device, key);
        if ((input.Keyboard.Flags & 1) != 0)
            held.Remove(press);
        else if (held.Add(press) && string.Equals(game, ForegroundGame(), StringComparison.OrdinalIgnoreCase))
            action();
        return 0;
    }

    private static bool RegisterDevice(uint flags, nint window)
    {
        var keyboard = new RawDevice { UsagePage = 1, Usage = 6, Flags = flags, Window = window };
        return RegisterRawInputDevices(ref keyboard, 1, (uint)Marshal.SizeOf<RawDevice>());
    }

    public void Dispose()
    {
        Stop();
        source.RemoveHook(OnMessage);
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RawDevice
    {
        public ushort UsagePage, Usage;
        public uint Flags;
        public nint Window;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RawHeader
    {
        public uint Type, Size;
        public nint Device, WParam;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RawKeyboard
    {
        public ushort ScanCode, Flags, Reserved, VirtualKey;
        public uint Message, ExtraInformation;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RawInput
    {
        public RawHeader Header;
        public RawKeyboard Keyboard;
    }

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool RegisterRawInputDevices(ref RawDevice devices, uint count, uint size);

    [LibraryImport("user32.dll")]
    private static partial uint GetRawInputData(nint input, uint command, out RawInput data, ref uint size, uint headerSize);

    [LibraryImport("user32.dll")]
    private static partial nint GetForegroundWindow();

    [LibraryImport("user32.dll")]
    private static partial uint GetWindowThreadProcessId(nint window, out uint processId);
}
