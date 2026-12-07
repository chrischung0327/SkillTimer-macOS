using System.Text.Json.Serialization;

namespace SkillTimer;

[JsonConverter(typeof(JsonStringEnumConverter<TimerMode>))]
public enum TimerMode { Loop, Once, Alternate }

public sealed record Skill(string Name, double Seconds, string Key,
    TimerMode Mode = TimerMode.Loop, double SecondPhase = 30, bool CountUp = false, bool Speaks = true)
{
    public Guid Id { get; init; } = Guid.NewGuid();
}

public sealed record Profile(string Name, List<Skill> Skills, string PauseKey = "F10", string ResetKey = "F11")
{
    public const int MaxSkills = 9;
    public Guid Id { get; init; } = Guid.NewGuid();

    public static Profile Starter() => new("首領技能",
    [
        new("魅惑", 90, "F1"), new("白蛇", 150, "F2"), new("黑雷", 30, "F3"),
        new("反盾", 110, "F4"), new("活屍", 120, "F5"), new("小怪", 185, "F6"),
        new("聖盾", 75, "F7")
    ]);
}

public readonly record struct Reading(int Seconds, double Remaining, bool Running, bool Completed)
{
    public bool Urgent => Running && Remaining <= 5;
    public string Display => $"{Seconds / 60}:{Seconds % 60:00}";
}

public sealed class Timers
{
    private sealed class Run(double start)
    {
        public double Start { get; } = start;
        public double AnnouncedSegment { get; set; } = -1;
    }

    private readonly Dictionary<Guid, Run> runs = [];
    private double pausedAt;
    private double pausedDuration;
    public bool Paused { get; private set; }

    public void Start(Skill skill, double now)
    {
        if (!Paused) runs[skill.Id] = new Run(EffectiveTime(now));
    }

    public void Stop(Skill skill) => runs.Remove(skill.Id);

    public void Reset()
    {
        runs.Clear();
        Paused = false;
        pausedDuration = 0;
    }

    public void TogglePause(double now)
    {
        if (Paused) pausedDuration += now - pausedAt;
        else pausedAt = now;
        Paused = !Paused;
    }

    public Reading Read(Skill skill, double now) => Snapshot(skill, now).Reading;

    public IEnumerable<Skill> Warnings(IEnumerable<Skill> skills, double now)
    {
        if (Paused) yield break;
        foreach (var skill in skills)
        {
            if (!skill.Speaks || !runs.TryGetValue(skill.Id, out var run)) continue;
            var (reading, segment) = Snapshot(skill, now);
            if (!reading.Urgent || reading.Remaining < 4.4 || run.AnnouncedSegment == segment) continue;
            run.AnnouncedSegment = segment;
            yield return skill;
        }
    }

    private double EffectiveTime(double now) => (Paused ? pausedAt : now) - pausedDuration;

    private (Reading Reading, double Segment) Snapshot(Skill skill, double now)
    {
        if (!runs.TryGetValue(skill.Id, out var run))
            return (new Reading(skill.CountUp ? 0 : (int)Math.Ceiling(skill.Seconds), skill.Seconds, false, false), 0);

        double elapsed = Math.Max(0, EffectiveTime(now) - run.Start);
        double cycle = skill.Mode == TimerMode.Alternate ? skill.Seconds + skill.SecondPhase : skill.Seconds;
        double round = skill.Mode == TimerMode.Once ? 0 : Math.Floor(elapsed / cycle);
        double offset = elapsed - round * cycle;
        bool second = skill.Mode == TimerMode.Alternate && offset >= skill.Seconds;
        double length = second ? skill.SecondPhase : skill.Seconds;
        double remaining = Math.Max(0, length - (second ? offset - skill.Seconds : offset));
        int seconds = skill.CountUp ? (int)Math.Floor(length - remaining) : (int)Math.Ceiling(remaining);
        return (new Reading(seconds, remaining, remaining > 0, remaining == 0), round * 2 + (second ? 1 : 0));
    }
}
