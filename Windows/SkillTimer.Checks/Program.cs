using SkillTimer;

static void Check(bool passed, string detail)
{
    if (!passed) throw new InvalidOperationException(detail);
}

Check(OverlayAppearance.Size(null, true) == 100 && OverlayAppearance.Size(null, false) == 130,
    "Existing overlay sizes migrate to percentages.");
Check(OverlayAppearance.Size(500, true) == 180 && OverlayAppearance.Size(0, true) == 60,
    "Overlay scale stays within supported settings.");
Check(OverlayAppearance.Transparency(48) == 48 && OverlayAppearance.Transparency(120) == 90 &&
    OverlayAppearance.Transparency(-3) == 0, "Overlay transparency stays within supported settings.");

var profile = Profile.Starter();
var timers = new Timers();
var a = profile.Skills[0];
var b = profile.Skills[1];
var shield = profile.Skills[^1];

Check(shield.Name == "聖盾" && shield.Seconds == 75, "Starter profile includes the 75-second shield.");
timers.Start(a, 60);
timers.Start(b, 0);
Check(timers.Warnings(profile.Skills, 144.9).Count() == 0, "Warnings wait until the five-second window.");
Check(timers.Warnings(profile.Skills, 145).Select(s => s.Name).SequenceEqual(["魅惑", "白蛇"]),
    "Overlapping skills produce separate warnings.");
Check(!timers.Warnings(profile.Skills, 145.1).Any(), "Each skill warns once per cycle.");
Check(timers.Read(a, 145).Urgent, "Last five seconds are urgent.");
Check(timers.Read(a, 150).Seconds == 90, "Loop begins a new countdown.");
Check(timers.Warnings(profile.Skills, 235).Single().Id == a.Id, "A new loop can warn.");

timers.TogglePause(236);
var frozen = timers.Read(a, 300);
Check(frozen == timers.Read(a, 310), "Paused timers remain frozen.");
timers.TogglePause(310);
Check(frozen == timers.Read(a, 310), "Resuming preserves elapsed time.");
timers.TogglePause(311);
timers.Reset();
Check(!timers.Paused && !timers.Read(a, 312).Running, "Reset clears both timers and pause.");
timers.Start(shield, 312);
Check(timers.Read(shield, 312).Seconds == 75 && timers.Read(shield, 312).Running,
    "Skill can start immediately after reset.");

var once = new Skill("單次", 20, "A", TimerMode.Once);
timers.Start(once, 400);
Check(!timers.Warnings([once], 419.5).Any(), "Expired warnings are not played late.");
Check(timers.Read(once, 420).Completed && !timers.Read(once, 480).Running, "One-shot timer stays completed.");
var dual = new Skill("雙階段", 12, "B", TimerMode.Alternate, SecondPhase: 20, CountUp: true);
timers.Start(dual, 500);
Check(timers.Read(dual, 512).Seconds == 0 && timers.Read(dual, 516).Seconds == 4, "Second phase counts up.");
Check(timers.Warnings([dual], 527).Single().Id == dual.Id, "Second phase has its own warning.");
timers.Stop(dual);
Check(!timers.Read(dual, 527).Running, "Stop clears a single timer.");
Console.WriteLine("Passed Windows timer checks for warnings, overlap, restart, pause, reset, count-up and both timer phases.");
