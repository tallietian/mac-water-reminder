using Microsoft.Win32;

namespace WaterReminder.WindowsApp.Services;

internal static class StartupManager
{
    private const string RunKeyPath = @"Software\Microsoft\Windows\CurrentVersion\Run";
    private const string ValueName = "TallieWaterReminder";

    public static string? Apply(bool shouldEnable)
    {
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(RunKeyPath, writable: true) ??
                            Registry.CurrentUser.CreateSubKey(RunKeyPath, writable: true);
            if (key is null)
            {
                return "无法打开 Windows 登录启动设置。";
            }

            if (!shouldEnable)
            {
                key.DeleteValue(ValueName, throwOnMissingValue: false);
                return null;
            }

            var executablePath = Environment.ProcessPath;
            if (string.IsNullOrWhiteSpace(executablePath) || !executablePath.EndsWith(".exe", StringComparison.OrdinalIgnoreCase))
            {
                return "当前运行方式不支持登录启动，请使用发布后的 WaterReminder.exe 再开启。";
            }

            key.SetValue(ValueName, $"\"{executablePath}\" --background", RegistryValueKind.String);
            return null;
        }
        catch (Exception error) when (error is UnauthorizedAccessException or System.Security.SecurityException or IOException)
        {
            return $"登录启动设置失败：{error.Message}";
        }
    }
}
