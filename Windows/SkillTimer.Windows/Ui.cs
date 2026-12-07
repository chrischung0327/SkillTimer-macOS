using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace SkillTimer;

internal static class Ui
{
    private static SolidColorBrush Brush(byte r, byte g, byte b) => new(Color.FromRgb(r, g, b));
    public static readonly Brush Background = Brush(12, 20, 30);
    public static readonly Brush Panel = Brush(20, 31, 47);
    public static readonly Brush ControlFill = Brush(35, 50, 71);
    public static readonly Brush Line = Brush(54, 73, 96);
    public static readonly Brush Text = Brush(241, 247, 252);
    public static readonly Brush Muted = Brush(177, 195, 216);
    public static readonly Brush Accent = Brush(101, 228, 196);
    public static readonly Brush Red = Brush(255, 104, 111);
    private static readonly ControlTemplate ButtonTemplate = CreateButtonTemplate();
    private static readonly Brush[] Colors =
    [
        Accent, Brush(107, 204, 255), Brush(195, 165, 255), Brush(255, 196, 110),
        Brush(255, 151, 183), Brush(184, 232, 130), Brush(253, 224, 130),
        Brush(133, 170, 255), Brush(190, 218, 237)
    ];

    public static Brush SkillColor(int position) => Colors[position % Colors.Length];

    public static TextBlock Label(string text, double size = 14, Brush? color = null) =>
        new() { Text = text, FontSize = size, Foreground = color ?? Text, TextTrimming = TextTrimming.CharacterEllipsis };

    public static Button Button(string title, Action action, bool prominent = false)
    {
        var button = new Button
        {
            Content = title, Padding = new Thickness(12, 7, 12, 7), Margin = new Thickness(0, 0, 6, 0),
            Background = prominent ? Accent : ControlFill, Foreground = prominent ? Background : Text,
            BorderBrush = Line, BorderThickness = new Thickness(1), Template = ButtonTemplate, Cursor = System.Windows.Input.Cursors.Hand, FontSize = 13
        };
        button.Click += (_, _) => action();
        return button;
    }

    private static ControlTemplate CreateButtonTemplate()
    {
        var border = new FrameworkElementFactory(typeof(Border));
        border.SetValue(Border.CornerRadiusProperty, new CornerRadius(6));
        border.SetValue(Border.BackgroundProperty, new TemplateBindingExtension(Control.BackgroundProperty));
        border.SetValue(Border.BorderBrushProperty, new TemplateBindingExtension(Control.BorderBrushProperty));
        border.SetValue(Border.BorderThicknessProperty, new TemplateBindingExtension(Control.BorderThicknessProperty));
        var content = new FrameworkElementFactory(typeof(ContentPresenter));
        content.SetValue(ContentPresenter.HorizontalAlignmentProperty, HorizontalAlignment.Center);
        content.SetValue(ContentPresenter.VerticalAlignmentProperty, VerticalAlignment.Center);
        content.SetValue(ContentPresenter.MarginProperty, new TemplateBindingExtension(Control.PaddingProperty));
        border.AppendChild(content);
        var template = new ControlTemplate(typeof(Button)) { VisualTree = border };
        var hover = new Trigger { Property = UIElement.IsMouseOverProperty, Value = true };
        hover.Setters.Add(new Setter(UIElement.OpacityProperty, .84));
        template.Triggers.Add(hover);
        var disabled = new Trigger { Property = UIElement.IsEnabledProperty, Value = false };
        disabled.Setters.Add(new Setter(UIElement.OpacityProperty, .46));
        template.Triggers.Add(disabled);
        return template;
    }

    public static Border Card(UIElement child, double padding = 12) => new()
    {
        Child = child, Background = Panel, BorderBrush = Line, BorderThickness = new Thickness(1),
        CornerRadius = new CornerRadius(9), Padding = new Thickness(padding)
    };

    public static TextBox Field(string text, double width) => new()
    {
        Text = text, Width = width, Margin = new Thickness(0, 0, 6, 0),
        Padding = new Thickness(6, 4, 6, 4), Background = ControlFill, Foreground = Text,
        CaretBrush = Text, BorderBrush = Line, VerticalContentAlignment = VerticalAlignment.Center
    };
}
