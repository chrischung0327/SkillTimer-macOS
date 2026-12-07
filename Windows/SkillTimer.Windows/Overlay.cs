using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;

namespace SkillTimer;

internal sealed partial class Overlay : Window
{
    private readonly Border panel;
    private readonly StackPanel row = new() { Orientation = Orientation.Horizontal };
    private readonly Dictionary<Guid, (TextBlock Value, Border Card)> fields = [];

    public event Action<double, double>? PositionChanged;

    public Overlay()
    {
        Title = "技能計時器浮動視窗";
        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        SizeToContent = SizeToContent.WidthAndHeight;
        ShowInTaskbar = false;
        ShowActivated = false;
        Topmost = true;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        panel = Ui.Card(row, padding: 1);
        Content = panel;
        SourceInitialized += (_, _) =>
        {
            nint handle = new WindowInteropHelper(this).Handle;
            const int extendedStyle = -20;
            const int noActivate = 0x08000000;
            SetWindowLong(handle, extendedStyle, GetWindowLong(handle, extendedStyle) | noActivate);
        };
    }

    public void SetAppearance(int size, int transparency)
    {
        double scale = size / 100.0;
        panel.LayoutTransform = new ScaleTransform(scale, scale);
        double opacity = 1 - transparency / 100.0;
        var fill = Ui.Panel.Clone();
        fill.Opacity = opacity;
        var border = Ui.Line.Clone();
        border.Opacity = opacity;
        panel.Background = fill;
        panel.BorderBrush = border;
    }

    public void Rebuild(IEnumerable<Skill> skills, Profile profile)
    {
        row.Children.Clear();
        fields.Clear();
        var grip = Ui.Label("☰", 13, Ui.Muted);
        grip.TextAlignment = TextAlignment.Center;
        grip.VerticalAlignment = VerticalAlignment.Center;
        var handle = new Border { Width = 25, Child = grip, Cursor = Cursors.SizeAll, Background = Brushes.Transparent };
        handle.ToolTip = "拖曳移動";
        handle.MouseLeftButtonDown += (_, e) =>
        {
            if (e.ButtonState != MouseButtonState.Pressed) return;
            DragMove();
            PositionChanged?.Invoke(Left, Top);
        };
        row.Children.Add(handle);

        foreach (var skill in skills)
        {
            var stack = new StackPanel();
            var title = Ui.Label(skill.Name, 10,
                Ui.SkillColor(profile.Skills.FindIndex(s => s.Id == skill.Id)));
            var value = Ui.Label("", 16);
            value.FontWeight = FontWeights.Bold;
            title.TextAlignment = value.TextAlignment = TextAlignment.Center;
            stack.Children.Add(title);
            stack.Children.Add(value);
            var card = new Border
            {
                Width = 49, Child = stack, Padding = new Thickness(2, 4, 2, 4),
                CornerRadius = new CornerRadius(5), BorderThickness = new Thickness(1), BorderBrush = Brushes.Transparent
            };
            row.Children.Add(card);
            fields.Add(skill.Id, (value, card));
        }
    }

    public void Refresh(Skill skill, Reading reading)
    {
        if (!fields.TryGetValue(skill.Id, out var field)) return;
        field.Value.Text = reading.Display;
        field.Value.Foreground = reading.Urgent ? Ui.Red : Ui.Text;
        field.Card.BorderBrush = reading.Urgent ? Ui.Red : Brushes.Transparent;
    }

    [LibraryImport("user32.dll", EntryPoint = "GetWindowLongW")]
    private static partial int GetWindowLong(nint window, int index);

    [LibraryImport("user32.dll", EntryPoint = "SetWindowLongW")]
    private static partial int SetWindowLong(nint window, int index, int value);
}
