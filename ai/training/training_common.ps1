# Shared by start_training.ps1, stop_training.ps1, training_status.ps1 and training_schedule.ps1.

# training.json, with training.local.json (one computer's own paths and worker count, not committed) on top.
# Sections such as episodes and trainer merge key by key.
function Get-TrainingSettings {
    $settings = Get-Content (Join-Path $PSScriptRoot 'training.json') -Raw | ConvertFrom-Json
    $localPath = Join-Path $PSScriptRoot 'training.local.json'
    if (Test-Path $localPath) {
        $local = Get-Content $localPath -Raw | ConvertFrom-Json
        foreach ($property in $local.PSObject.Properties) {
            $current = $settings.PSObject.Properties[$property.Name]
            if ($current -and $current.Value -is [pscustomobject] -and $property.Value -is [pscustomobject]) {
                foreach ($inner in $property.Value.PSObject.Properties) {
                    $current.Value | Add-Member -NotePropertyName $inner.Name -NotePropertyValue $inner.Value -Force
                }
            } else {
                $settings | Add-Member -NotePropertyName $property.Name -NotePropertyValue $property.Value -Force
            }
        }
    }
    $settings
}

function Resolve-RunDir([string]$RunDir, $Settings) {
    if ($RunDir) { return $RunDir }
    if ($Settings.run_dir) { return $Settings.run_dir }
    Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Godot\mob-training\run'
}

# The training processes recorded by start_training.ps1 that are still running.
function Get-TrainingProcesses([string]$RunDir) {
    $path = Join-Path $RunDir 'processes.json'
    if (-not (Test-Path $path)) { return @() }
    $record = Get-Content $path -Raw | ConvertFrom-Json
    $running = @()
    foreach ($entry in $record.processes) {
        $process = Get-Process -Id $entry.pid -ErrorAction SilentlyContinue
        # A recorded id can be reused by an unrelated program after a reboot; match the start time too.
        if ($process -and $process.StartTime.ToString('o') -eq $entry.started) {
            $running += [pscustomobject]@{ Role = $entry.role; Process = $process }
        }
    }
    $running
}

# The daily pause (training.json "schedule"): training stops from pause_from until pause_until on the clock of
# the Windows time zone named in timezone ("Eastern Standard Time" follows daylight saving, so 08:00 is 08:00 on
# New York clocks all year). A window may run past midnight (22:00 to 06:00); equal times never pause.
function ConvertTo-ScheduleMinutes([string]$Clock) {
    if ($Clock -notmatch '^([01]\d|2[0-3]):([0-5]\d)$') { throw "Schedule times are HH:MM in 24-hour time (got '$Clock')." }
    [int]$Matches[1] * 60 + [int]$Matches[2]
}

# The schedule's wall clock at a UTC moment.
function Get-ScheduleClock($Schedule, [datetime]$Utc) {
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById([string]$Schedule.timezone)
    [TimeZoneInfo]::ConvertTimeFromUtc([datetime]::SpecifyKind($Utc, [DateTimeKind]::Utc), $zone)
}

# Whether training is meant to be paused at a UTC moment.
function Test-SchedulePaused($Schedule, [datetime]$Utc) {
    $clock = Get-ScheduleClock $Schedule $Utc
    $now = $clock.Hour * 60 + $clock.Minute
    $from = ConvertTo-ScheduleMinutes ([string]$Schedule.pause_from)
    $until = ConvertTo-ScheduleMinutes ([string]$Schedule.pause_until)
    if ($from -eq $until) { return $false }
    if ($from -lt $until) { return ($now -ge $from -and $now -lt $until) }
    return ($now -ge $from -or $now -lt $until)
}

# What the schedule does now: Do is 'stop', 'start' or 'none', Why says why. Held means a HOLD file is in the run
# folder (a manual stop), which keeps the schedule from starting training; it never keeps training from pausing.
function Get-ScheduleStep($Schedule, [datetime]$Utc, [bool]$Running, [bool]$Held) {
    if (-not $Schedule -or -not [bool]$Schedule.enabled) { return [pscustomobject]@{ Do = 'none'; Why = 'the schedule is off' } }
    if (Test-SchedulePaused $Schedule $Utc) {
        if ($Running) { return [pscustomobject]@{ Do = 'stop'; Why = 'paused hours' } }
        return [pscustomobject]@{ Do = 'none'; Why = 'paused hours, training stopped' }
    }
    if ($Running) { return [pscustomobject]@{ Do = 'none'; Why = 'training hours, training running' } }
    if ($Held) { return [pscustomobject]@{ Do = 'none'; Why = 'training hours, but held by a manual stop (Start Training clears it)' } }
    [pscustomobject]@{ Do = 'start'; Why = 'training hours' }
}

# One line describing the schedule, for status output.
function Get-ScheduleSummary($Schedule, [string]$RunDir) {
    if (-not $Schedule -or -not [bool]$Schedule.enabled) { return 'Schedule: off' }
    $clock = Get-ScheduleClock $Schedule ([datetime]::UtcNow)
    $paused = Test-SchedulePaused $Schedule ([datetime]::UtcNow)
    $held = Test-Path (Join-Path $RunDir 'HOLD')
    "Schedule: paused $($Schedule.pause_from)-$($Schedule.pause_until) $($Schedule.timezone); there it is $($clock.ToString('HH:mm')), $(if ($paused) { 'paused hours' } else { 'training hours' })$(if ($held) { '; held by a manual stop' })"
}
