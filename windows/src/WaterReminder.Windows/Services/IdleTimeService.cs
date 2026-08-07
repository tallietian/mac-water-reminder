using System.Runtime.InteropServices;
using WaterReminder.WindowsApp.Interop;

namespace WaterReminder.WindowsApp.Services;

internal static class IdleTimeService
{
    public static double GetIdleSeconds()
    {
        var input = new NativeMethods.LastInputInfo
        {
            Size = (uint)Marshal.SizeOf<NativeMethods.LastInputInfo>(),
        };

        if (!NativeMethods.GetLastInputInfo(ref input))
        {
            return 0;
        }

        var elapsedMilliseconds = unchecked((uint)Environment.TickCount - input.Time);
        return elapsedMilliseconds / 1000d;
    }
}
