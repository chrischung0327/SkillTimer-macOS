using System.Windows;

namespace SkillTimer;

internal static class Program
{
    [STAThread]
    public static void Main()
    {
        using var mutex = new Mutex(true, @"Local\SkillTimer.Windows", out bool firstInstance);
        if (!firstInstance)
        {
            MessageBox.Show("技能計時器已在執行。", "技能計時器");
            return;
        }
        new Application { ShutdownMode = ShutdownMode.OnMainWindowClose }.Run(new MainWindow());
    }
}
