namespace SkillTimer;

public static class OverlayAppearance
{
    public const int MinimumSize = 60;
    public const int MaximumSize = 180;
    public const int MinimumTransparency = 0;
    public const int MaximumTransparency = 90;

    public static int Size(int? value, bool wasCompact) =>
        Math.Clamp(value ?? (wasCompact ? 100 : 130), MinimumSize, MaximumSize);

    public static int Transparency(int? value) =>
        Math.Clamp(value ?? 5, MinimumTransparency, MaximumTransparency);
}
