using System.Globalization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;

namespace SkillTimer;

internal sealed class ProfileEditor : Window
{
    private sealed record Row(Skill Skill, TextBox Name, TextBox Seconds, TextBox Phase,
        ComboBox Mode, CheckBox CountUp, CheckBox Speaks, Button Shortcut);

    private readonly Profile original;
    private readonly TextBox profileName;
    private readonly TextBlock status;
    private readonly StackPanel rows = new() { Margin = new Thickness(0, 8, 4, 8) };
    private readonly List<Row> fields = [];
    private readonly Button pause, reset, add;
    private Button? recording;

    public Profile? Result { get; private set; }

    public ProfileEditor(Profile profile)
    {
        original = profile;
        Title = "編輯設定檔";
        Width = 790;
        Height = 610;
        MinWidth = 710;
        MinHeight = 400;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;
        Background = Ui.Background;
        Foreground = Ui.Text;
        PreviewKeyDown += CaptureKey;

        var root = new DockPanel { Margin = new Thickness(20), LastChildFill = true };
        Content = root;
        var header = new StackPanel();
        DockPanel.SetDock(header, Dock.Top);
        root.Children.Add(header);
        var heading = Ui.Label("編輯設定檔", 23);
        heading.FontWeight = FontWeights.SemiBold;
        header.Children.Add(heading);
        profileName = Ui.Field(profile.Name, 230);
        profileName.HorizontalAlignment = HorizontalAlignment.Left;
        profileName.Margin = new Thickness(0, 8, 0, 8);
        header.Children.Add(profileName);
        status = Ui.Label("點快捷鍵後按一下鍵盤。每個按鍵只能用於一個動作。", 13, Ui.Muted);
        status.TextWrapping = TextWrapping.Wrap;
        header.Children.Add(status);

        var controls = new WrapPanel { Margin = new Thickness(0, 9, 0, 0) };
        header.Children.Add(controls);
        controls.Children.Add(Ui.Label("暫停／繼續  ", 13, Ui.Muted));
        pause = Shortcut(profile.PauseKey);
        controls.Children.Add(pause);
        controls.Children.Add(Ui.Label("重設全部  ", 13, Ui.Muted));
        reset = Shortcut(profile.ResetKey);
        controls.Children.Add(reset);

        var footer = new WrapPanel { Margin = new Thickness(0, 10, 0, 0) };
        DockPanel.SetDock(footer, Dock.Bottom);
        root.Children.Add(footer);
        add = Ui.Button("新增計時器", AddSkill);
        footer.Children.Add(add);
        footer.Children.Add(Ui.Button("取消", () => DialogResult = false));
        footer.Children.Add(Ui.Button("儲存", Save, prominent: true));
        root.Children.Add(new ScrollViewer { Content = rows, VerticalScrollBarVisibility = ScrollBarVisibility.Auto });
        foreach (var skill in profile.Skills) AddRow(skill);
        UpdateButtons();
    }

    private Button Shortcut(string key)
    {
        Button? button = null;
        button = Ui.Button(Hotkeys.Title(key), () =>
        {
            FinishCapture();
            recording = button;
            button!.Content = "按一下鍵盤…";
            status.Text = "請按一個鍵，或按 Esc 取消。";
        });
        button.Tag = key;
        button.MinWidth = 82;
        return button;
    }

    private void AddSkill()
    {
        var used = ShortcutButtons().Select(button => Hotkeys.VirtualKey((string)button.Tag)).ToHashSet();
        string? key = Enumerable.Range(1, 11).Select(n => $"F{n}").FirstOrDefault(k => !used.Contains(Hotkeys.VirtualKey(k)));
        if (key is null)
        {
            status.Text = "請先釋出一個功能鍵。";
            return;
        }
        AddRow(new Skill("新技能", 60, key));
        UpdateButtons();
        (rows.Children[^1] as FrameworkElement)?.BringIntoView();
    }

    private void AddRow(Skill skill)
    {
        var content = new StackPanel();
        var top = new WrapPanel();
        var details = new WrapPanel { Margin = new Thickness(0, 7, 0, 0) };
        content.Children.Add(top);
        content.Children.Add(details);
        var name = Ui.Field(skill.Name, 155);
        var mode = new ComboBox { ItemsSource = new[] { "循環", "單次", "雙階段" }, SelectedIndex = (int)skill.Mode,
            Width = 84, Margin = new Thickness(0, 0, 6, 0) };
        var shortcut = Shortcut(skill.Key);
        var seconds = Ui.Field(skill.Seconds.ToString(CultureInfo.CurrentCulture), 55);
        var phase = Ui.Field(skill.SecondPhase.ToString(CultureInfo.CurrentCulture), 55);
        var countUp = new CheckBox { Content = "正向計時", IsChecked = skill.CountUp, Foreground = Ui.Text, Margin = new Thickness(5, 5, 9, 0) };
        var speaks = new CheckBox { Content = "語音提醒", IsChecked = skill.Speaks, Foreground = Ui.Text, Margin = new Thickness(0, 5, 5, 0) };
        var field = new Row(skill, name, seconds, phase, mode, countUp, speaks, shortcut);
        var card = Ui.Card(content, 8);
        card.Margin = new Thickness(0, 0, 0, 6);

        top.Children.Add(name);
        top.Children.Add(mode);
        top.Children.Add(shortcut);
        top.Children.Add(Ui.Button("移除", () =>
        {
            if (fields.Count == 1) { status.Text = "每個設定檔至少需要一個技能。"; return; }
            if (recording == shortcut) FinishCapture();
            fields.Remove(field);
            rows.Children.Remove(card);
            UpdateButtons();
        }));
        details.Children.Add(Ui.Label("秒數  ", 13, Ui.Muted));
        details.Children.Add(seconds);
        var phaseLabel = Ui.Label("第二階段  ", 13, Ui.Muted);
        details.Children.Add(phaseLabel);
        details.Children.Add(phase);
        details.Children.Add(countUp);
        details.Children.Add(speaks);
        void UpdatePhase() => phase.Visibility = phaseLabel.Visibility =
            mode.SelectedIndex == (int)TimerMode.Alternate ? Visibility.Visible : Visibility.Collapsed;
        mode.SelectionChanged += (_, _) => UpdatePhase();
        UpdatePhase();
        fields.Add(field);
        rows.Children.Add(card);
    }

    private void UpdateButtons() => add.IsEnabled = fields.Count < Profile.MaxSkills;

    private IEnumerable<Button> ShortcutButtons() => fields.Select(row => row.Shortcut).Append(pause).Append(reset);

    private void FinishCapture()
    {
        if (recording is null) return;
        recording.Content = Hotkeys.Title((string)recording.Tag);
        recording = null;
    }

    private void CaptureKey(object sender, KeyEventArgs e)
    {
        if (recording is null) return;
        e.Handled = true;
        if (e.IsRepeat) return;
        if (e.Key == Key.Escape)
        {
            FinishCapture();
            status.Text = "已取消設定快捷鍵。";
            return;
        }
        string key = e.Key.ToString();
        int virtualKey = Hotkeys.VirtualKey(key);
        bool singleShift = Hotkeys.IsShift(virtualKey) && Keyboard.Modifiers is ModifierKeys.Shift or ModifierKeys.None;
        if ((!singleShift && Keyboard.Modifiers != ModifierKeys.None) || virtualKey == 0)
        {
            status.Text = "請選擇可使用的單鍵。Windows 保留 F12。";
            return;
        }
        var occupied = ShortcutButtons().FirstOrDefault(button => button != recording &&
            Hotkeys.VirtualKey((string)button.Tag) == virtualKey);
        if (occupied is not null)
        {
            occupied.Tag = recording.Tag;
            occupied.Content = Hotkeys.Title((string)occupied.Tag);
        }
        recording.Tag = key;
        FinishCapture();
        status.Text = singleShift ? "Shift 需使用共用按鍵模式。" :
            occupied is null ? "已設定快捷鍵。儲存後生效。" : "兩個動作的快捷鍵已交換。";
    }

    private void Save()
    {
        var skills = new List<Skill>();
        foreach (var row in fields)
        {
            if (!double.TryParse(row.Seconds.Text, out double seconds) || !double.TryParse(row.Phase.Text, out double phase))
            {
                status.Text = "秒數請輸入有效數字。";
                return;
            }
            skills.Add(row.Skill with
            {
                Name = row.Name.Text.Trim(), Seconds = seconds, SecondPhase = phase, Mode = (TimerMode)row.Mode.SelectedIndex,
                Key = (string)row.Shortcut.Tag, CountUp = row.CountUp.IsChecked == true, Speaks = row.Speaks.IsChecked == true
            });
        }
        var profile = original with
        {
            Name = profileName.Text.Trim(), Skills = skills, PauseKey = (string)pause.Tag, ResetKey = (string)reset.Tag
        };
        if (!Profiles.Valid(profile))
        {
            status.Text = "請輸入名稱、1 到 86400 秒，並為每個動作選不同的按鍵。";
            return;
        }
        Result = profile;
        DialogResult = true;
    }
}
