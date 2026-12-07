using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Input;
using System.Windows.Interop;

namespace SkillTimer;

internal sealed partial class Hotkeys : IDisposable
{
    private const int HotkeyMessage = 0x0312;
    private const uint NoRepeat = 0x4000;
    private readonly HwndSource source;
    private readonly Dictionary<int, Action> actions = [];
    private List<(string Key, Action Action)> pending = [];
    private int nextId;

    public Hotkeys(Window window)
    {
        source = HwndSource.FromHwnd(new WindowInteropHelper(window).Handle)!;
        source.AddHook(OnMessage);
    }

    public IReadOnlyList<string> Bind(IEnumerable<(string Key, Action Action)> bindings)
    {
        Clear();
        pending = bindings.ToList();
        return RetryUnavailable();
    }

    public IReadOnlyList<string> RetryUnavailable()
    {
        var unavailable = new List<(string Key, Action Action)>();
        foreach (var binding in pending)
        {
            do { nextId = nextId % 0xBFFF + 1; }
            while (actions.ContainsKey(nextId));

            int key = VirtualKey(binding.Key);
            if (!IsShift(key) && RegisterHotKey(source.Handle, nextId, NoRepeat, (uint)key))
                actions.Add(nextId, binding.Action);
            else
                unavailable.Add(binding);
        }
        pending = unavailable;
        return pending.Select(binding => binding.Key).ToArray();
    }

    public static int VirtualKey(string? name)
    {
        if (!Enum.TryParse<Key>(name, true, out var key) || !Enum.IsDefined(key) ||
            string.IsNullOrWhiteSpace(name) || char.IsDigit(name[0]))
            return 0;
        return key switch
        {
            Key.LeftShift => 0xA0,
            Key.RightShift => 0xA1,
            Key.None or Key.System or Key.ImeProcessed or Key.DeadCharProcessed or Key.F12 or
            Key.LeftCtrl or Key.RightCtrl or
            Key.LeftAlt or Key.RightAlt or Key.LWin or Key.RWin or Key.CapsLock or Key.Escape => 0,
            _ => KeyInterop.VirtualKeyFromKey(key)
        };
    }

    public static bool IsShift(int key) => key is 0xA0 or 0xA1;

    public static string Title(string key) =>
        key switch
        {
            "Space" => "空白鍵", "LeftShift" => "左 Shift", "RightShift" => "右 Shift",
            "Up" => "↑", "Down" => "↓", "Left" => "←", "Right" => "→",
            _ => key.StartsWith("NumPad", StringComparison.Ordinal) ? "數字區 " + key[6..] :
                key.Length == 2 && key[0] == 'D' && char.IsAsciiDigit(key[1]) ? key[1..] : key
        };

    private nint OnMessage(nint hwnd, int message, nint wParam, nint lParam, ref bool handled)
    {
        if (message != HotkeyMessage || !actions.TryGetValue((int)wParam, out var action)) return 0;
        handled = true;
        action();
        return 0;
    }

    private void Clear()
    {
        foreach (int id in actions.Keys) UnregisterHotKey(source.Handle, id);
        actions.Clear();
    }

    public void Dispose()
    {
        Clear();
        source.RemoveHook(OnMessage);
    }

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool RegisterHotKey(nint hwnd, int id, uint modifiers, uint virtualKey);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool UnregisterHotKey(nint hwnd, int id);
}
