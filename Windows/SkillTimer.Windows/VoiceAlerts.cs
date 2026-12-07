using System.Globalization;
using System.Speech.Synthesis;

namespace SkillTimer;

internal sealed class VoiceAlerts : IDisposable
{
    private readonly Dictionary<Guid, SpeechSynthesizer> players = [];
    private readonly string? voiceName;

    public VoiceAlerts()
    {
        try
        {
            using var probe = new SpeechSynthesizer();
            voiceName = probe.GetInstalledVoices(CultureInfo.GetCultureInfo("zh-TW"))
                .FirstOrDefault(voice => voice.Enabled)?.VoiceInfo.Name;
        }
        catch (Exception ex) when (ex is InvalidOperationException or PlatformNotSupportedException) { }
    }

    public bool Available => voiceName is not null;

    public void Warn(Skill skill)
    {
        if (voiceName is null) return;
        try
        {
            if (!players.TryGetValue(skill.Id, out var player))
            {
                player = new SpeechSynthesizer();
                players.Add(skill.Id, player);
                player.SelectVoice(voiceName);
                player.Rate = 3;
            }
            player.SpeakAsyncCancelAll();
            player.SpeakAsync($"{skill.Name}，五秒後。");
        }
        catch (InvalidOperationException) { }
    }

    public void Cancel(Skill skill)
    {
        if (players.TryGetValue(skill.Id, out var player)) player.SpeakAsyncCancelAll();
    }

    public void Stop()
    {
        foreach (var player in players.Values) player.SpeakAsyncCancelAll();
    }

    public void Dispose()
    {
        foreach (var player in players.Values) player.Dispose();
        players.Clear();
    }
}
