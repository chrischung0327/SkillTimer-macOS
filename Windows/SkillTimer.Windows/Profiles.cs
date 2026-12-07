using System.IO;
using System.Text.Json;

namespace SkillTimer;

internal sealed class Preferences
{
    public List<Profile> Profiles { get; init; } = [];
    public Guid Active { get; set; }
    public bool Voice { get; set; } = true;
    public bool Compact { get; set; } = true;
    public int? OverlaySizePercent { get; set; }
    public int? OverlayTransparencyPercent { get; set; }
    public double? OverlayLeft { get; set; }
    public double? OverlayTop { get; set; }
}

internal static class Profiles
{
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { WriteIndented = true };
    private static readonly string FilePath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Skill Timer", "preferences.json");

    public static Preferences Load()
    {
        try
        {
            var saved = JsonSerializer.Deserialize<Preferences>(File.ReadAllText(FilePath), Json);
            if (saved?.Profiles is { Count: > 0 } && saved.Profiles.All(Valid)) return saved;
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or JsonException) { }
        var starter = Profile.Starter();
        return new Preferences { Profiles = [starter], Active = starter.Id };
    }

    public static void Save(Preferences preferences)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(FilePath)!);
        string temporary = FilePath + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllText(temporary, JsonSerializer.Serialize(preferences, Json));
            File.Move(temporary, FilePath, overwrite: true);
        }
        finally
        {
            if (File.Exists(temporary)) File.Delete(temporary);
        }
    }

    public static void Export(Profile profile, string file) =>
        File.WriteAllText(file, JsonSerializer.Serialize(profile, Json));

    public static Profile Import(string file)
    {
        using var document = JsonDocument.Parse(File.ReadAllText(file));
        var root = document.RootElement;
        if (root.ValueKind != JsonValueKind.Object || !root.TryGetProperty("skills", out var skills) ||
            skills.ValueKind != JsonValueKind.Array || skills.GetArrayLength() is < 1 or > Profile.MaxSkills)
            throw new JsonException("設定檔需要 1 到 9 個技能。");

        var profile = skills[0].GetProperty("key").ValueKind == JsonValueKind.Number
            ? new Profile(root.GetProperty("name").GetString()!, skills.EnumerateArray().Select(ImportMacSkill).ToList())
            : root.Deserialize<Profile>(Json);
        if (!Valid(profile)) throw new JsonException("請檢查秒數與按鍵，且每個按鍵只能綁定一個動作。");
        return profile! with { Id = Guid.NewGuid(), Skills = profile!.Skills.Select(skill => skill with { Id = Guid.NewGuid() }).ToList() };
    }

    private static Skill ImportMacSkill(JsonElement skill)
    {
        int key = skill.GetProperty("key").GetInt32();
        string? label = skill.TryGetProperty("keyLabel", out var recorded) ? recorded.GetString() : null;
        string? converted = key switch
        {
            >= 1 and <= 9 or >= 13 and <= 20 => $"F{key}",
            >= 10 and <= 12 => $"F{key - 3}",
            _ => label switch
            {
                "空白鍵" => "Space", "←" => "Left", "→" => "Right", "↑" => "Up", "↓" => "Down",
                "向前刪除" => "Delete", "Delete" => "Back", "數字區 Enter" => "Return",
                "Page Up" => "PageUp", "Page Down" => "PageDown",
                { Length: 1 } when char.IsAsciiDigit(label[0]) => "D" + label,
                { Length: 5 } when label.StartsWith("數字區 ") && char.IsAsciiDigit(label[^1]) => "NumPad" + label[^1],
                _ => label
            }
        };
        if (Hotkeys.VirtualKey(converted) == 0)
            throw new JsonException("設定檔含有 Windows 無法轉換的 Mac 快捷鍵。");
        return new Skill(skill.GetProperty("name").GetString()!, skill.GetProperty("seconds").GetDouble(), converted!,
            Enum.Parse<TimerMode>(skill.GetProperty("mode").GetString()!, ignoreCase: true),
            skill.GetProperty("secondPhase").GetDouble(), skill.GetProperty("countUp").GetBoolean(),
            skill.GetProperty("speaks").GetBoolean());
    }

    public static bool Valid(Profile? profile)
    {
        if (profile is null || string.IsNullOrWhiteSpace(profile.Name) || profile.Skills is not { Count: >= 1 and <= Profile.MaxSkills })
            return false;
        if (profile.Skills.Any(s => s is null || string.IsNullOrWhiteSpace(s.Name) ||
            !Enum.IsDefined(s.Mode) || s.Seconds is not (>= 1 and <= 86400) ||
            s.SecondPhase is not (>= 1 and <= 86400))) return false;
        var bindings = profile.Skills.Select(s => s.Key).Append(profile.PauseKey).Append(profile.ResetKey)
            .Select(Hotkeys.VirtualKey).ToArray();
        return bindings.All(key => key != 0) && bindings.Distinct().Count() == bindings.Length &&
            profile.Skills.Select(s => s.Id).Distinct().Count() == profile.Skills.Count;
    }
}
