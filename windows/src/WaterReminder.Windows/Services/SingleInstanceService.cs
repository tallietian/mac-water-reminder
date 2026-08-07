using System.Threading;
using WaterReminder.WindowsApp.Interop;

namespace WaterReminder.WindowsApp.Services;

internal sealed class SingleInstanceService : IDisposable
{
    private const string MutexName = "Local\\Tallie.WaterReminder.Windows.v1";
    private const string ShowMessageName = "Tallie.WaterReminder.Windows.Show.v1";
    private readonly Mutex _mutex;

    public SingleInstanceService()
    {
        _mutex = new Mutex(initiallyOwned: true, MutexName, out var createdNew);
        IsPrimaryInstance = createdNew;
        ShowMessageId = NativeMethods.RegisterWindowMessage(ShowMessageName);
    }

    public bool IsPrimaryInstance { get; }
    public uint ShowMessageId { get; }

    public void RequestPrimaryWindow()
    {
        if (ShowMessageId != 0)
        {
            NativeMethods.PostMessage((nint)NativeMethods.HwndBroadcast, ShowMessageId, 0, 0);
        }
    }

    public void Dispose()
    {
        if (IsPrimaryInstance)
        {
            try
            {
                _mutex.ReleaseMutex();
            }
            catch (ApplicationException)
            {
                // The process is already exiting and no longer owns the mutex.
            }
        }

        _mutex.Dispose();
    }
}
