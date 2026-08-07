using System.Text;
using System.Text.Json;
using WaterReminder.Core.Models;

namespace WaterReminder.Core.Services;

public sealed class LocalStore
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        PropertyNameCaseInsensitive = true,
        WriteIndented = true,
    };

    private readonly object _gate = new();
    private readonly string _dataFilePath;
    private string _currentDateKey;

    public LocalStore(string? dataDirectory = null)
    {
        var directory = dataDirectory ?? Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "Tallie",
            "WaterReminder");
        Directory.CreateDirectory(directory);
        _dataFilePath = Path.Combine(directory, "data.json");
        Data = LoadData();
        NormalizeData();
        _currentDateKey = ScheduleCalculator.DateKey(DateTime.Now);
        PruneOldRecords();
    }

    public event EventHandler? Changed;
    public event EventHandler? SettingsChanged;

    public AppData Data { get; private set; }
    public AppSettings Settings => Data.Settings;
    public string DataFilePath => _dataFilePath;

    public int TodayTotal
    {
        get
        {
            RefreshForNewDayIfNeeded();
            lock (_gate)
            {
                return Data.WaterRecords.TryGetValue(_currentDateKey, out var entries)
                    ? entries.Where(entry => entry.AmountMl > 0).Sum(entry => entry.AmountMl)
                    : 0;
            }
        }
    }

    public int TodayEntryCount
    {
        get
        {
            RefreshForNewDayIfNeeded();
            lock (_gate)
            {
                return Data.WaterRecords.TryGetValue(_currentDateKey, out var entries) ? entries.Count : 0;
            }
        }
    }

    public void AddWater(int amountMl)
    {
        if (amountMl <= 0)
        {
            return;
        }

        RefreshForNewDayIfNeeded();
        lock (_gate)
        {
            if (!Data.WaterRecords.TryGetValue(_currentDateKey, out var entries))
            {
                entries = [];
                Data.WaterRecords[_currentDateKey] = entries;
            }

            entries.Add(new WaterEntry { Timestamp = DateTime.Now, AmountMl = amountMl });
            PruneOldRecordsLocked();
            SaveLocked();
        }

        Changed?.Invoke(this, EventArgs.Empty);
    }

    public bool UndoLastWaterEntry()
    {
        RefreshForNewDayIfNeeded();
        var removed = false;
        lock (_gate)
        {
            if (Data.WaterRecords.TryGetValue(_currentDateKey, out var entries) && entries.Count > 0)
            {
                entries.RemoveAt(entries.Count - 1);
                if (entries.Count == 0)
                {
                    Data.WaterRecords.Remove(_currentDateKey);
                }

                SaveLocked();
                removed = true;
            }
        }

        if (removed)
        {
            Changed?.Invoke(this, EventArgs.Empty);
        }

        return removed;
    }

    public WellnessSummary TodayWellnessSummary()
    {
        RefreshForNewDayIfNeeded();
        lock (_gate)
        {
            return Data.WellnessRecords.TryGetValue(_currentDateKey, out var summary)
                ? summary.Clone()
                : new WellnessSummary();
        }
    }

    public void RecordWellnessDue(string type) => IncrementWellness(type, completed: false);

    public void RecordWellnessCompletion(string type) => IncrementWellness(type, completed: true);

    public IReadOnlyList<DaySummary> LastSevenDaySummaries()
    {
        RefreshForNewDayIfNeeded();
        lock (_gate)
        {
            var result = new List<DaySummary>(7);
            foreach (var key in ScheduleCalculator.LastSevenDateKeys(DateTime.Now))
            {
                var date = DateTime.ParseExact(key, "yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);
                var total = Data.WaterRecords.TryGetValue(key, out var entries)
                    ? entries.Where(entry => entry.AmountMl > 0).Sum(entry => entry.AmountMl)
                    : 0;
                Data.WellnessRecords.TryGetValue(key, out var wellness);
                result.Add(new DaySummary
                {
                    DateKey = key,
                    Date = date,
                    TotalMl = total,
                    EyeDue = wellness?.EyeDue ?? 0,
                    EyeCompleted = wellness?.EyeCompleted ?? 0,
                    MovementDue = wellness?.MovementDue ?? 0,
                    MovementCompleted = wellness?.MovementCompleted ?? 0,
                });
            }

            return result;
        }
    }

    public bool SaveSettings(AppSettings settings)
    {
        if (settings.Validate() is not null)
        {
            return false;
        }

        lock (_gate)
        {
            Data.Settings = settings.Clone();
            SaveLocked();
        }

        SettingsChanged?.Invoke(this, EventArgs.Empty);
        Changed?.Invoke(this, EventArgs.Empty);
        return true;
    }

    public void CommitReminderState()
    {
        lock (_gate)
        {
            SaveLocked();
        }

        Changed?.Invoke(this, EventArgs.Empty);
    }

    public void RefreshForNewDayIfNeeded()
    {
        var today = ScheduleCalculator.DateKey(DateTime.Now);
        if (today == _currentDateKey)
        {
            return;
        }

        lock (_gate)
        {
            _currentDateKey = today;
            PruneOldRecordsLocked();
            SaveLocked();
        }

        Changed?.Invoke(this, EventArgs.Empty);
    }

    private void IncrementWellness(string type, bool completed)
    {
        RefreshForNewDayIfNeeded();
        lock (_gate)
        {
            if (!Data.WellnessRecords.TryGetValue(_currentDateKey, out var summary))
            {
                summary = new WellnessSummary();
                Data.WellnessRecords[_currentDateKey] = summary;
            }

            switch (type)
            {
                case "eye" when completed:
                    summary.EyeCompleted++;
                    break;
                case "eye":
                    summary.EyeDue++;
                    break;
                case "movement" when completed:
                    summary.MovementCompleted++;
                    break;
                case "movement":
                    summary.MovementDue++;
                    break;
                default:
                    return;
            }

            PruneOldRecordsLocked();
            SaveLocked();
        }

        Changed?.Invoke(this, EventArgs.Empty);
    }

    private AppData LoadData()
    {
        if (!File.Exists(_dataFilePath))
        {
            return new AppData();
        }

        try
        {
            var json = File.ReadAllText(_dataFilePath, Encoding.UTF8);
            return JsonSerializer.Deserialize<AppData>(json, JsonOptions) ?? new AppData();
        }
        catch (Exception error) when (error is JsonException or IOException or UnauthorizedAccessException)
        {
            _ = error;
            PreserveUnreadableDataFile();
            return new AppData();
        }
    }

    private void NormalizeData()
    {
        Data.Settings ??= new AppSettings();
        Data.WaterRecords ??= new Dictionary<string, List<WaterEntry>>();
        Data.WellnessRecords ??= new Dictionary<string, WellnessSummary>();
        Data.ReminderState ??= new ReminderState();
        if (Data.Settings.Validate() is not null)
        {
            Data.Settings = new AppSettings();
        }
    }

    private void PreserveUnreadableDataFile()
    {
        try
        {
            var backup = Path.Combine(
                Path.GetDirectoryName(_dataFilePath)!,
                $"data.unreadable-{DateTime.Now:yyyyMMdd-HHmmss}.json");
            File.Copy(_dataFilePath, backup, overwrite: false);
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException)
        {
            _ = error;
            // Loading must remain possible even if a recovery copy cannot be created.
        }
    }

    private void PruneOldRecords()
    {
        lock (_gate)
        {
            PruneOldRecordsLocked();
        }
    }

    private void PruneOldRecordsLocked()
    {
        var retained = ScheduleCalculator.LastSevenDateKeys(DateTime.Now).ToHashSet(StringComparer.Ordinal);
        foreach (var key in Data.WaterRecords.Keys.Where(key => !retained.Contains(key)).ToArray())
        {
            Data.WaterRecords.Remove(key);
        }

        foreach (var key in Data.WellnessRecords.Keys.Where(key => !retained.Contains(key)).ToArray())
        {
            Data.WellnessRecords.Remove(key);
        }
    }

    private void SaveLocked()
    {
        var json = JsonSerializer.Serialize(Data, JsonOptions);
        var temporaryPath = _dataFilePath + ".tmp";
        File.WriteAllText(temporaryPath, json, new UTF8Encoding(encoderShouldEmitUTF8Identifier: false));

        if (File.Exists(_dataFilePath))
        {
            var previousPath = _dataFilePath + ".previous";
            try
            {
                File.Replace(temporaryPath, _dataFilePath, previousPath, ignoreMetadataErrors: true);
                return;
            }
            catch (PlatformNotSupportedException)
            {
                // The Windows build supports File.Replace; this fallback keeps core tests portable.
            }
            catch (IOException)
            {
                // Antivirus or sync tools can briefly block replacement; retry with an atomic move.
            }
        }

        File.Move(temporaryPath, _dataFilePath, overwrite: true);
    }
}
