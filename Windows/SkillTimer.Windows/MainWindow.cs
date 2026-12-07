using System.Diagnostics;
using System.IO;
using System.Text.Json;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Threading;
using Microsoft.Win32;

namespace SkillTimer;

internal sealed class MainWindow : Window
{
    private readonly Preferences preferences = Profiles.Load();
    private readonly Timers timers = new();
    private readonly VoiceAlerts voice = new();
    private readonly Overlay overlay = new();
    private readonly DispatcherTimer tick = new() { Interval = TimeSpan.FromMilliseconds(50) };
    private readonly DispatcherTimer appearanceSave = new() { Interval = TimeSpan.FromMilliseconds(300) };
    private readonly Stopwatch clock = Stopwatch.StartNew();
    private readonly UniformGrid cards = new() { Columns = 3 };
    private readonly ComboBox profilePicker = new() { Width = 138, Margin = new Thickness(0, 0, 8, 0), DisplayMemberPath = "Name" };
    private readonly TextBlock status = Ui.Label("遊戲快捷鍵未啟用", 13, Ui.Muted);
    private readonly Dictionary<Guid, (TextBlock Value, TextBlock State, Button Start)> readings = [];
    private readonly Button toggleKeys, pause, reset, toggleOverlay;
    private Hotkeys? hotkeys;
    private SharedKeyboard? sharedKeyboard;
    private string? game;
    private bool choosingGame;
    private bool keysEnabled;
    private bool updatingProfiles;

    private double Now => clock.Elapsed.TotalSeconds;
    private Profile Profile => preferences.Profiles.FirstOrDefault(p => p.Id == preferences.Active) ?? preferences.Profiles[0];

    public MainWindow()
    {
        Title = "技能計時器 · Skill Timer";
        Width = 940;
        Height = 585;
        MinWidth = 720;
        MinHeight = 425;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        FontFamily = new System.Windows.Media.FontFamily("Microsoft JhengHei UI");
        Background = Ui.Background;
        Foreground = Ui.Text;

        var root = new DockPanel { Margin = new Thickness(22) };
        Content = root;
        var header = new WrapPanel { Margin = new Thickness(0, 0, 0, 14) };
        DockPanel.SetDock(header, Dock.Top);
        root.Children.Add(header);
        var title = Ui.Label("技能計時器", 25, Ui.Accent);
        title.FontWeight = FontWeights.SemiBold;
        title.Margin = new Thickness(0, 0, 18, 0);
        header.Children.Add(title);
        profilePicker.SelectionChanged += (_, _) =>
        {
            if (!updatingProfiles && profilePicker.SelectedItem is Profile profile)
            {
                preferences.Active = profile.Id;
                ResetTimers();
                Rebuild();
                BindKeys();
                Save();
            }
        };
        header.Children.Add(profilePicker);
        header.Children.Add(Ui.Button("編輯設定檔", () => Edit(Profile)));
        header.Children.Add(Ui.Button("新增設定檔", () => Edit(new Profile("新設定檔", [new Skill("新技能", 60, "F1")]))));
        header.Children.Add(Ui.Button("匯入", Import));
        header.Children.Add(Ui.Button("匯出", Export));

        var bottom = new StackPanel { Margin = new Thickness(0, 12, 0, 0) };
        DockPanel.SetDock(bottom, Dock.Bottom);
        root.Children.Add(bottom);
        var controls = new WrapPanel();
        bottom.Children.Add(controls);
        toggleKeys = Ui.Button("啟用遊戲快捷鍵", () =>
        {
            keysEnabled = !keysEnabled;
            BindKeys();
        }, prominent: true);
        controls.Children.Add(toggleKeys);
        pause = Ui.Button("", TogglePause);
        reset = Ui.Button("", ResetAll);
        toggleOverlay = Ui.Button("顯示浮動視窗", ToggleOverlay);
        controls.Children.Add(pause);
        controls.Children.Add(reset);
        controls.Children.Add(toggleOverlay);
        var speech = new CheckBox { Content = "語音提醒", IsChecked = preferences.Voice, IsEnabled = voice.Available,
            Foreground = Ui.Text, Margin = new Thickness(0, 7, 8, 0) };
        speech.Click += (_, _) =>
        {
            preferences.Voice = speech.IsChecked == true;
            if (!preferences.Voice) voice.Stop();
            Save();
        };
        controls.Children.Add(speech);
        if (!voice.Available)
        {
            var message = Ui.Label("安裝 Windows 的繁體中文語音後，即可播放五秒提醒。", 12, Ui.Muted);
            message.Margin = new Thickness(0, 5, 0, 0);
            bottom.Children.Add(message);
        }
        status.Margin = new Thickness(0, 7, 0, 0);
        status.TextWrapping = TextWrapping.Wrap;
        var keyModes = new WrapPanel { Margin = new Thickness(0, 7, 0, 0) };
        keyModes.Children.Add(Ui.Button("共用按鍵：選擇遊戲", ChooseGame));
        keyModes.Children.Add(Ui.Button("專用快捷鍵", () =>
        {
            if (choosingGame) return;
            game = null;
            BindKeys();
        }));
        bottom.Children.Add(keyModes);
        var appearance = new WrapPanel { Margin = new Thickness(0, 8, 0, 0) };
        appearance.Children.Add(AppearanceSlider("浮動視窗大小", OverlayAppearance.Size(preferences.OverlaySizePercent, preferences.Compact),
            OverlayAppearance.MinimumSize, OverlayAppearance.MaximumSize, value => preferences.OverlaySizePercent = value));
        appearance.Children.Add(AppearanceSlider("背景透明度", OverlayAppearance.Transparency(preferences.OverlayTransparencyPercent),
            OverlayAppearance.MinimumTransparency, OverlayAppearance.MaximumTransparency, value => preferences.OverlayTransparencyPercent = value));
        bottom.Children.Add(appearance);
        bottom.Children.Add(status);

        root.Children.Add(new ScrollViewer { Content = cards, VerticalScrollBarVisibility = ScrollBarVisibility.Auto });
        overlay.PositionChanged += (left, top) =>
        {
            preferences.OverlayLeft = left;
            preferences.OverlayTop = top;
            Save();
        };
        SourceInitialized += (_, _) =>
        {
            hotkeys = new Hotkeys(this);
            sharedKeyboard = new SharedKeyboard(this);
        };
        appearanceSave.Tick += (_, _) => SaveAppearance();
        Closing += (_, _) => SaveAppearance();
        Closed += (_, _) =>
        {
            tick.Stop();
            sharedKeyboard?.Dispose();
            hotkeys?.Dispose();
            voice.Dispose();
            overlay.Close();
        };
        tick.Tick += (_, _) => Refresh();
        UpdateProfiles();
        Rebuild();
        ApplyAppearance();
        tick.Start();
    }

    private StackPanel AppearanceSlider(string label, int initial, int min, int max, Action<int> update)
    {
        var control = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 0, 14, 0) };
        var title = Ui.Label(label, 12, Ui.Muted);
        title.VerticalAlignment = VerticalAlignment.Center;
        var slider = new Slider { Minimum = min, Maximum = max, Value = initial, Width = 124,
            TickFrequency = 5, IsSnapToTickEnabled = true, SmallChange = 5, LargeChange = 10,
            Margin = new Thickness(6, 0, 4, 0), VerticalAlignment = VerticalAlignment.Center };
        System.Windows.Automation.AutomationProperties.SetName(slider, label);
        var percent = Ui.Label($"{initial}%", 12);
        percent.Width = 38;
        percent.VerticalAlignment = VerticalAlignment.Center;
        slider.ValueChanged += (_, e) =>
        {
            int value = (int)e.NewValue;
            update(value);
            percent.Text = $"{value}%";
            ApplyAppearance();
            appearanceSave.Stop();
            appearanceSave.Start();
        };
        control.Children.Add(title);
        control.Children.Add(slider);
        control.Children.Add(percent);
        return control;
    }

    private void ApplyAppearance() => overlay.SetAppearance(
        OverlayAppearance.Size(preferences.OverlaySizePercent, preferences.Compact),
        OverlayAppearance.Transparency(preferences.OverlayTransparencyPercent));

    private void SaveAppearance()
    {
        if (!appearanceSave.IsEnabled) return;
        appearanceSave.Stop();
        Save();
    }

    private IEnumerable<Skill> OrderedSkills() => Profile.Skills
        .OrderBy(s => s.Key.StartsWith('F') && int.TryParse(s.Key.AsSpan(1), out int number) ? number : int.MaxValue)
        .ThenBy(s => Hotkeys.Title(s.Key), StringComparer.CurrentCultureIgnoreCase);

    private void Rebuild()
    {
        cards.Children.Clear();
        readings.Clear();
        var profile = Profile;
        var skills = OrderedSkills().ToArray();
        foreach (var skill in skills)
        {
            var content = new StackPanel();
            var headings = new DockPanel();
            var tag = Ui.Label(Hotkeys.Title(skill.Key), 12, Ui.Muted);
            DockPanel.SetDock(tag, Dock.Right);
            headings.Children.Add(tag);
            var title = Ui.Label(skill.Name, 17, Ui.SkillColor(profile.Skills.FindIndex(s => s.Id == skill.Id)));
            title.FontWeight = FontWeights.SemiBold;
            headings.Children.Add(title);
            content.Children.Add(headings);
            var value = Ui.Label("", 31);
            value.FontWeight = FontWeights.Bold;
            content.Children.Add(value);
            var state = Ui.Label("", 12, Ui.Muted);
            content.Children.Add(state);
            var actions = new WrapPanel { Margin = new Thickness(0, 7, 0, 0) };
            var start = Ui.Button("開始／重跑", () => Start(skill));
            actions.Children.Add(start);
            actions.Children.Add(Ui.Button("停止", () => { voice.Cancel(skill); timers.Stop(skill); Refresh(); }));
            content.Children.Add(actions);
            var card = Ui.Card(content);
            card.Margin = new Thickness(0, 0, 8, 8);
            cards.Children.Add(card);
            readings.Add(skill.Id, (value, state, start));
        }
        overlay.Rebuild(skills, profile);
        reset.Content = $"重設全部 · {Hotkeys.Title(profile.ResetKey)}";
        Refresh();
    }

    private void Refresh()
    {
        var profile = Profile;
        double time = Now;
        if (preferences.Voice && voice.Available)
            foreach (var skill in timers.Warnings(profile.Skills, time)) voice.Warn(skill);

        foreach (var skill in profile.Skills)
        {
            var reading = timers.Read(skill, time);
            if (readings.TryGetValue(skill.Id, out var field))
            {
                field.Value.Text = reading.Display;
                field.Value.Foreground = reading.Urgent ? Ui.Red : Ui.Text;
                field.State.Text = reading.Running ? (timers.Paused ? "已暫停" : "計時中") : reading.Completed ? "已結束" : "待命";
                field.Start.IsEnabled = !timers.Paused;
            }
            overlay.Refresh(skill, reading);
        }
        pause.Content = $"{(timers.Paused ? "繼續" : "暫停")} · {Hotkeys.Title(profile.PauseKey)}";
    }

    private void Start(Skill skill)
    {
        if (timers.Paused) return;
        voice.Cancel(skill);
        timers.Start(skill, Now);
        Refresh();
    }

    private void TogglePause()
    {
        timers.TogglePause(Now);
        if (timers.Paused) voice.Stop();
        Refresh();
    }

    private void ResetTimers()
    {
        timers.Reset();
        voice.Stop();
        Refresh();
    }

    private void ResetAll()
    {
        ResetTimers();
        if (game is null && keysEnabled && unavailableKeys.Count > 0 && hotkeys is not null)
            ShowKeyStatus(hotkeys.RetryUnavailable());
    }

    private IReadOnlyList<string> unavailableKeys = [];

    private void BindKeys()
    {
        if (hotkeys is null || choosingGame) return;
        var profile = Profile;
        var bindings = profile.Skills.Select(skill => (skill.Key, (Action)(() => Start(skill))))
            .Append((profile.PauseKey, TogglePause)).Append((profile.ResetKey, ResetAll));
        sharedKeyboard?.Stop();
        if (game is null)
        {
            ShowKeyStatus(hotkeys.Bind(keysEnabled ? bindings : []));
            return;
        }

        hotkeys.Bind([]);
        unavailableKeys = [];
        if (keysEnabled && sharedKeyboard?.Start(game, bindings) != true)
        {
            keysEnabled = false;
            toggleKeys.Content = "啟用遊戲快捷鍵";
            status.Text = "Windows 無法啟用共用按鍵。";
            return;
        }
        toggleKeys.Content = keysEnabled ? "停用遊戲快捷鍵" : "啟用遊戲快捷鍵";
        status.Text = keysEnabled ? $"共用按鍵已啟用 · {game}" : $"共用按鍵已停用 · {game}";
    }

    private async void ChooseGame()
    {
        if (choosingGame) return;
        choosingGame = true;
        SuspendKeys();
        for (int remaining = 5; remaining > 0; remaining--)
        {
            status.Text = $"請切到遊戲視窗 · {remaining} 秒";
            await Task.Delay(1000);
        }
        if (!IsLoaded) return;
        string? selected = SharedKeyboard.ForegroundGame();
        choosingGame = false;
        if (selected is null)
        {
            BindKeys();
            status.Text = "找不到前景遊戲視窗。請重新選擇。";
            return;
        }
        game = selected;
        keysEnabled = true;
        BindKeys();
    }

    private void SuspendKeys()
    {
        hotkeys?.Bind([]);
        sharedKeyboard?.Stop();
    }

    private void ShowKeyStatus(IReadOnlyList<string> unavailable)
    {
        unavailableKeys = unavailable;
        toggleKeys.Content = keysEnabled ? "停用遊戲快捷鍵" : "啟用遊戲快捷鍵";
        status.Text = !keysEnabled ? "遊戲快捷鍵未啟用" :
            unavailableKeys.Count == 0 ? "遊戲快捷鍵已啟用" :
            $"無法使用 {string.Join("、", unavailableKeys.Select(Hotkeys.Title))}。其他可用的按鍵會繼續運作。";
    }

    private void ToggleOverlay()
    {
        if (overlay.IsVisible) overlay.Hide();
        else
        {
            var desktop = SystemParameters.WorkArea;
            double x = preferences.OverlayLeft ?? (desktop.Left + 20);
            double y = preferences.OverlayTop ?? (desktop.Top + 20);
            if (!double.IsFinite(x) || !double.IsFinite(y) ||
                x < SystemParameters.VirtualScreenLeft || x >= SystemParameters.VirtualScreenLeft + SystemParameters.VirtualScreenWidth - 25 ||
                y < SystemParameters.VirtualScreenTop || y >= SystemParameters.VirtualScreenTop + SystemParameters.VirtualScreenHeight - 30)
            {
                x = desktop.Left + 20;
                y = desktop.Top + 20;
            }
            overlay.Left = x;
            overlay.Top = y;
            overlay.Show();
        }
        toggleOverlay.Content = overlay.IsVisible ? "隱藏浮動視窗" : "顯示浮動視窗";
    }

    private void Edit(Profile profile)
    {
        if (choosingGame) return;
        SuspendKeys();
        try
        {
            var editor = new ProfileEditor(profile) { Owner = this };
            if (editor.ShowDialog() == true && editor.Result is { } updated) SelectSaved(updated);
        }
        finally { BindKeys(); }
    }

    private void SelectSaved(Profile profile)
    {
        int index = preferences.Profiles.FindIndex(p => p.Id == profile.Id);
        if (index < 0) preferences.Profiles.Add(profile);
        else preferences.Profiles[index] = profile;
        preferences.Active = profile.Id;
        ResetTimers();
        UpdateProfiles();
        Rebuild();
        Save();
    }

    private void UpdateProfiles()
    {
        updatingProfiles = true;
        profilePicker.ItemsSource = null;
        profilePicker.ItemsSource = preferences.Profiles;
        profilePicker.SelectedItem = Profile;
        updatingProfiles = false;
    }

    private void Import()
    {
        if (choosingGame) return;
        SuspendKeys();
        try
        {
            var dialog = new OpenFileDialog { Filter = "JSON (*.json)|*.json" };
            if (dialog.ShowDialog(this) == true) SelectSaved(Profiles.Import(dialog.FileName));
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or JsonException or
            ArgumentException or InvalidOperationException or KeyNotFoundException or FormatException)
        {
            MessageBox.Show(this, "無法匯入這個設定檔。請檢查 JSON 格式及快捷鍵。", Title);
        }
        finally { BindKeys(); }
    }

    private void Export()
    {
        if (choosingGame) return;
        SuspendKeys();
        try
        {
            var dialog = new SaveFileDialog { Filter = "JSON (*.json)|*.json", FileName = "SkillTimer.json" };
            if (dialog.ShowDialog(this) == true) Profiles.Export(Profile, dialog.FileName);
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            MessageBox.Show(this, "無法匯出設定檔。", Title);
        }
        finally { BindKeys(); }
    }

    private void Save()
    {
        try { Profiles.Save(preferences); }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            MessageBox.Show(this, "無法儲存設定檔。", Title);
        }
    }
}
