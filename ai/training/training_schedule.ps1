param(
    [ValidateSet('Apply', 'Status', 'Check', 'Install', 'Uninstall')]
    [string]$Action = 'Status',
    [string]$RunDir = ''
)
# The daily pause for mob training (training.json "schedule": by default off from 08:00 to 14:00 New York time).
#   -Action Apply      stops training in paused hours and starts it in training hours. It does nothing when
#                      training is already as it should be, so running it often, late or twice is harmless. It
#                      only resumes a run that has trained before (trainer.json in the run folder), and never
#                      starts one held by a manual stop (a HOLD file, written by stop_training.ps1 and cleared by
#                      start_training.ps1). Actions and errors go to <run folder>\schedule.log.
#                      While training runs, Apply then has the health guard (health_guard.py, training.json "guard")
#                      look it over, and restarts it or goes back to an older checkpoint when the guard says so.
#   -Action Status     what Apply would do now, and whether the scheduled tasks are installed (the default).
#   -Action Check      tests the pause decisions and the HOLD file in a temporary folder. Changes nothing else.
#   -Action Install    registers two Windows scheduled tasks for this user (no administrator rights): one runs
#                      Apply every check_minutes while the user is signed in (so a reboot or a missed time is
#                      caught within that), the other runs it once a day at pause_until and may wake the
#                      computer for it. Both run hidden. Install only on the computer that trains.
#   -Action Uninstall  removes both tasks. Training itself is left as it is.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'training_common.ps1')

$TaskName = 'Mob training schedule'
$WakeTaskName = 'Mob training schedule (wake)'

function Write-ScheduleLog([string]$Folder, [string]$Text) {
    $line = "$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')) $Text"
    try { Add-Content -Path (Join-Path $Folder 'schedule.log') -Value $line -Encoding utf8 } catch { }
    $line
}

function Invoke-ScheduleApply {
    $settings = Get-TrainingSettings
    $folder = Resolve-RunDir $RunDir $settings
    if (-not (Test-Path (Join-Path $folder 'trainer.json'))) {
        "No trained run in $folder; the schedule only resumes a run that has trained before."
        return
    }
    $running = @(Get-TrainingProcesses $folder).Count -gt 0
    $held = Test-Path (Join-Path $folder 'HOLD')
    $step = Get-ScheduleStep $settings.schedule ([datetime]::UtcNow) $running $held
    if ($step.Do -eq 'none') {
        "Nothing to do: $($step.Why)."
        if ($running) { Invoke-Guard $settings $folder }
        return
    }
    $script = if ($step.Do -eq 'stop') { 'stop_training.ps1' } else { 'start_training.ps1' }
    Write-ScheduleLog $folder "$(if ($step.Do -eq 'stop') { 'Stopping' } else { 'Starting' }) training: $($step.Why)."
    try {
        $arguments = @{ RunDir = $folder }
        if ($step.Do -eq 'stop') { $arguments.Scheduled = $true }
        $output = & (Join-Path $PSScriptRoot $script) @arguments 2>&1 | Out-String
        foreach ($line in ($output -split "`r?`n" | Where-Object { $_.Trim() -and $_ -notlike 'Waiting for*' })) {
            Write-ScheduleLog $folder "  $line"
        }
    } catch {
        Write-ScheduleLog $folder "  Failed: $($_.Exception.Message)"
        exit 1
    }
}

# One look by the health guard at a running training. Returns its answer, or nothing when training is not to be
# judged now: it is stopping, held by a manual stop, in paused hours, or no longer running.
function Get-GuardVerdict($Settings, [string]$Folder, [switch]$Confirmed) {
    if ((Test-Path (Join-Path $Folder 'STOP')) -or (Test-Path (Join-Path $Folder 'HOLD'))) { return }
    if ($Settings.schedule -and [bool]$Settings.schedule.enabled -and (Test-SchedulePaused $Settings.schedule ([datetime]::UtcNow))) { return }
    $running = @(Get-TrainingProcesses $Folder)
    if ($running.Count -eq 0) { return }
    $record = Get-Content (Join-Path $Folder 'processes.json') -Raw | ConvertFrom-Json
    $started = ([datetime]$record.started).ToUniversalTime() - [datetime]::SpecifyKind([datetime]'1970-01-01', [DateTimeKind]::Utc)
    $arguments = @('check', '--run-dir', $Folder,
        '--trainer', [int](@($running | Where-Object { $_.Role -eq 'trainer' }).Count -gt 0),
        '--workers', @($running | Where-Object { $_.Role -like 'worker*' }).Count,
        '--expected', @($record.processes | Where-Object { $_.role -like 'worker*' }).Count,
        '--started', [long]$started.TotalSeconds)
    if ($Confirmed) { $arguments += '--confirmed' }
    Invoke-GuardScript $Settings $arguments | Select-Object -Last 1 | ConvertFrom-Json
}

# Runs health_guard.py. Its errors go to a file, so one line on stderr cannot end this script.
function Invoke-GuardScript($Settings, [object[]]$Arguments) {
    $errors = [IO.Path]::GetTempFileName()
    $before = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = & $Settings.python (Join-Path $PSScriptRoot 'health_guard.py') @Arguments 2>$errors
        $script:GuardExit = $LASTEXITCODE
        if ($script:GuardExit -notin @(0, 2)) {
            $last = Get-Content $errors | Where-Object { "$_".Trim() } | Select-Object -Last 1
            throw "health_guard.py $($Arguments[0]) failed ($script:GuardExit): $last $output"
        }
        $output
    } finally {
        $ErrorActionPreference = $before
        Remove-Item $errors -ErrorAction SilentlyContinue
    }
}

# Has the health guard judge a running training, and does what it decides: a restart, a rollback to a healthy
# checkpoint, or (once its limits are used up) a stop that holds until Start Training runs. It looks twice, a few
# minutes apart, and everything that keeps the schedule from starting training keeps the guard from it too.
function Invoke-Guard($Settings, [string]$Folder) {
    if (-not $Settings.guard -or [string]$Settings.guard.mode -notin @('act', 'watch')) { return }
    try {
        $verdict = Get-GuardVerdict $Settings $Folder
        if (-not $verdict) { return }
        if ($verdict.action -eq 'none') { "Health guard: $(if (@($verdict.findings).Count) { @($verdict.findings) -join ', ' } else { 'all well' })."; return }
        Start-Sleep -Seconds ([int]$verdict.confirm_seconds)
        $verdict = Get-GuardVerdict $Settings $Folder -Confirmed
        if (-not $verdict -or $verdict.action -eq 'none') { return }
        $action = [string]$verdict.action
        Write-ScheduleLog $Folder "Health guard: $action. $($verdict.why)"
        $stop = Join-Path $PSScriptRoot 'stop_training.ps1'
        if ($action -eq 'stop') {
            Invoke-GuardScript $Settings @('record', '--run-dir', $Folder, '--action', 'stop', '--why', $verdict.why) | Out-Null
            & $stop -RunDir $Folder | Where-Object { $_ -notlike 'Waiting for*' } | ForEach-Object { Write-ScheduleLog $Folder "  $_" }
            return
        }
        & $stop -RunDir $Folder -Scheduled | Where-Object { $_ -notlike 'Waiting for*' } | ForEach-Object { Write-ScheduleLog $Folder "  $_" }
        if ($action -eq 'rollback') {
            $said = Invoke-GuardScript $Settings @('rollback', '--run-dir', $Folder, '--why', $verdict.why) | Select-Object -Last 1
            Write-ScheduleLog $Folder "  $said"
            if ($script:GuardExit -eq 2) {
                Invoke-GuardScript $Settings @('record', '--run-dir', $Folder, '--action', 'stop', '--why', "$($verdict.why) $said") | Out-Null
                New-Item -ItemType File -Force -Path (Join-Path $Folder 'HOLD') | Out-Null
                return
            }
        } else {
            Invoke-GuardScript $Settings @('record', '--run-dir', $Folder, '--action', 'restart', '--why', $verdict.why) | Out-Null
        }
        # Someone may have stopped training, or the pause begun, while it was stopping.
        $step = Get-ScheduleStep $Settings.schedule ([datetime]::UtcNow) $false (Test-Path (Join-Path $Folder 'HOLD'))
        $off = -not $Settings.schedule -or -not [bool]$Settings.schedule.enabled
        if ($step.Do -ne 'start' -and -not ($off -and -not (Test-Path (Join-Path $Folder 'HOLD')))) {
            Write-ScheduleLog $Folder "  Not started again now: $($step.Why)."
            return
        }
        $started = & (Join-Path $PSScriptRoot 'start_training.ps1') -RunDir $Folder | Select-Object -First 1
        Write-ScheduleLog $Folder "  $started"
    } catch {
        Write-ScheduleLog $Folder "Health guard failed: $($_.Exception.Message)"
    }
}

function Show-ScheduleStatus {
    $settings = Get-TrainingSettings
    $folder = Resolve-RunDir $RunDir $settings
    Get-ScheduleSummary $settings.schedule $folder
    "Run folder: $folder$(if (-not (Test-Path (Join-Path $folder 'trainer.json'))) { ' (has not trained: the schedule leaves it alone)' })"
    $running = @(Get-TrainingProcesses $folder).Count -gt 0
    $step = Get-ScheduleStep $settings.schedule ([datetime]::UtcNow) $running (Test-Path (Join-Path $folder 'HOLD'))
    "Apply would: $($step.Do) ($($step.Why))"
    foreach ($name in @($TaskName, $WakeTaskName)) {
        $task = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
        if ($task) {
            $info = $task | Get-ScheduledTaskInfo
            "Task '$name': $($task.State), last run $($info.LastRunTime) (result $($info.LastTaskResult)), next $($info.NextRunTime)"
        } else {
            "Task '$name': not installed"
        }
    }
    $log = Join-Path $folder 'schedule.log'
    if (Test-Path $log) { 'Last schedule actions:'; Get-Content $log -Tail 6 | ForEach-Object { "  $_" } }
}

# The action both tasks run: Apply, hidden. wscript runs the launcher without a window; without it, PowerShell's
# own hidden window style is used, which can flash briefly.
function New-ScheduleAction([string]$Folder) {
    $script = Join-Path $PSScriptRoot 'training_schedule.ps1'
    $wscript = Join-Path $env:WINDIR 'System32\wscript.exe'
    if (Test-Path $wscript) {
        return New-ScheduledTaskAction -Execute $wscript -Argument "//B //Nologo `"$(Join-Path $PSScriptRoot 'training_schedule.vbs')`" `"$Folder`"" -WorkingDirectory $PSScriptRoot
    }
    New-ScheduledTaskAction -Execute 'powershell.exe' -WorkingDirectory $PSScriptRoot `
        -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`" -Action Apply -RunDir `"$Folder`""
}

# The two tasks, built but not registered: every check_minutes all day, and once a day at pause_until on the
# schedule's clock (in this computer's time) allowed to wake the computer.
function New-ScheduleTasks($Settings, [string]$Folder) {
    $schedule = $Settings.schedule
    if (-not $schedule -or -not [bool]$schedule.enabled) { throw 'The schedule is off in training.json ("schedule": {"enabled": true, ...}).' }
    $null = Test-SchedulePaused $schedule ([datetime]::UtcNow)
    $minutes = [int]$schedule.check_minutes
    if ($minutes -lt 1 -or $minutes -gt 60) { throw "check_minutes must be 1-60 (got $minutes)." }
    $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
    $options = @{ StartWhenAvailable = $true; MultipleInstances = 'IgnoreNew'; ExecutionTimeLimit = (New-TimeSpan -Hours 1)
                  AllowStartIfOnBatteries = $true; DontStopIfGoingOnBatteries = $true }
    # A daily trigger at midnight that repeats every check_minutes for one day.
    $daily = New-ScheduledTaskTrigger -Daily -At (Get-Date).Date
    $daily.Repetition = (New-ScheduledTaskTrigger -Once -At (Get-Date).Date -RepetitionInterval (New-TimeSpan -Minutes $minutes) -RepetitionDuration (New-TimeSpan -Days 1)).Repetition
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById([string]$schedule.timezone)
    $today = (Get-ScheduleClock $schedule ([datetime]::UtcNow)).Date
    $resume = [TimeZoneInfo]::ConvertTimeToUtc($today.AddMinutes((ConvertTo-ScheduleMinutes ([string]$schedule.pause_until))), $zone).ToLocalTime()
    $wake = New-ScheduledTaskTrigger -Daily -At $resume
    @(
        [pscustomobject]@{ Name = $TaskName; When = "every $minutes minutes"; Task = (New-ScheduledTask -Action (New-ScheduleAction $Folder) -Trigger $daily -Principal $principal `
            -Settings (New-ScheduledTaskSettingsSet @options) `
            -Description "Pauses mob training $($schedule.pause_from)-$($schedule.pause_until) $($schedule.timezone) (ai\training\training_schedule.ps1). Remove with training_schedule.ps1 -Action Uninstall.") },
        [pscustomobject]@{ Name = $WakeTaskName; When = "daily at $($resume.ToString('HH:mm')) on this computer's clock"; Task = (New-ScheduledTask -Action (New-ScheduleAction $Folder) -Trigger $wake -Principal $principal `
            -Settings (New-ScheduledTaskSettingsSet @options -WakeToRun) `
            -Description "Resumes mob training at $($schedule.pause_until) $($schedule.timezone), waking the computer if it may. Remove with training_schedule.ps1 -Action Uninstall.") }
    )
}

function Install-Schedule {
    $settings = Get-TrainingSettings
    $folder = Resolve-RunDir $RunDir $settings
    foreach ($entry in New-ScheduleTasks $settings $folder) {
        Register-ScheduledTask -TaskName $entry.Name -InputObject $entry.Task -Force | Out-Null
        "Installed '$($entry.Name)' ($($entry.When)) for $env:USERDOMAIN\$env:USERNAME, run folder $folder."
    }
    $zone = [TimeZoneInfo]::FindSystemTimeZoneById([string]$settings.schedule.timezone)
    if ([TimeZoneInfo]::Local.Id -ne $zone.Id) {
        "Note: this computer's time zone ($([TimeZoneInfo]::Local.Id)) is not $($zone.Id). The wake time can be an hour off across a daylight-saving change; the regular check still pauses and resumes on time while the computer is awake. Install again to reset it."
    }
    'Training runs only while this user is signed in (locked is fine). The tasks never change power settings: if wake timers are off, training resumes the next time the computer wakes.'
    Show-ScheduleStatus
}

function Uninstall-Schedule {
    foreach ($name in @($TaskName, $WakeTaskName)) {
        if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) {
            Unregister-ScheduledTask -TaskName $name -Confirm:$false
            "Removed '$name'."
        } else {
            "'$name' was not installed."
        }
    }
}

function Test-Schedule {
    $script:failed = 0
    function Expect([bool]$Ok, [string]$Label) {
        if ($Ok) { "PASS $Label" } else { "FAIL $Label"; $script:failed++ }
    }
    function At([string]$Utc) { [datetime]::SpecifyKind([datetime]::ParseExact($Utc, 'yyyy-MM-dd HH:mm', $null), [DateTimeKind]::Utc) }
    $day = [pscustomobject]@{ enabled = $true; timezone = 'Eastern Standard Time'; pause_from = '08:00'; pause_until = '14:00'; check_minutes = 15 }
    # Winter (EST, UTC-5) and summer (EDT, UTC-4) clocks, and both 2026 daylight-saving days (8 March, 1 November).
    $cases = @(
        @('2026-11-30 12:59', $false, '07:59 EST'), @('2026-11-30 13:00', $true, '08:00 EST'),
        @('2026-11-30 18:59', $true, '13:59 EST'), @('2026-11-30 19:00', $false, '14:00 EST'),
        @('2026-11-30 05:00', $false, 'midnight EST'),
        @('2026-07-01 11:59', $false, '07:59 EDT'), @('2026-07-01 12:00', $true, '08:00 EDT'),
        @('2026-07-01 17:59', $true, '13:59 EDT'), @('2026-07-01 18:00', $false, '14:00 EDT'),
        @('2026-03-08 12:00', $true, '08:00 EDT on the spring change day'), @('2026-03-08 11:59', $false, '07:59 EDT on the spring change day'),
        @('2026-11-01 13:00', $true, '08:00 EST on the autumn change day'), @('2026-11-01 12:00', $false, '07:00 EST on the autumn change day')
    )
    foreach ($case in $cases) {
        Expect ((Test-SchedulePaused $day (At $case[0])) -eq $case[1]) "$($case[2]) is $(if ($case[1]) { 'paused' } else { 'training' }) ($($case[0]) UTC)"
    }
    $night = [pscustomobject]@{ enabled = $true; timezone = 'Eastern Standard Time'; pause_from = '22:00'; pause_until = '06:00' }
    Expect ((Test-SchedulePaused $night (At '2026-11-30 04:00')) -and (Test-SchedulePaused $night (At '2026-11-30 10:59')) -and
            -not (Test-SchedulePaused $night (At '2026-11-30 11:00')) -and -not (Test-SchedulePaused $night (At '2026-11-30 17:00'))) 'a pause past midnight (22:00-06:00) covers 23:00 and 05:59, not 06:00 or noon'
    $never = [pscustomobject]@{ enabled = $true; timezone = 'Eastern Standard Time'; pause_from = '08:00'; pause_until = '08:00' }
    Expect (-not (Test-SchedulePaused $never (At '2026-11-30 13:00'))) 'equal times never pause'
    $bad = $false
    try { $null = ConvertTo-ScheduleMinutes '8am' } catch { $bad = $true }
    Expect $bad 'a time that is not HH:MM is refused'

    $paused, $open = (At '2026-11-30 15:00'), (At '2026-11-30 20:00')
    Expect ((Get-ScheduleStep $day $paused $true $false).Do -eq 'stop') 'paused hours stop a running training'
    Expect ((Get-ScheduleStep $day $paused $true $true).Do -eq 'stop') 'paused hours stop training even when held'
    Expect ((Get-ScheduleStep $day $paused $false $false).Do -eq 'none') 'paused hours leave a stopped training stopped'
    Expect ((Get-ScheduleStep $day $open $false $false).Do -eq 'start') 'training hours start a stopped training'
    Expect ((Get-ScheduleStep $day $open $false $true).Do -eq 'none') 'training hours do not start a training held by a manual stop'
    Expect ((Get-ScheduleStep $day $open $true $false).Do -eq 'none') 'training hours leave a running training alone'
    $off = [pscustomobject]@{ enabled = $false; timezone = 'Eastern Standard Time'; pause_from = '08:00'; pause_until = '14:00' }
    Expect ((Get-ScheduleStep $off $paused $true $false).Do -eq 'none' -and (Get-ScheduleStep $null $paused $true $false).Do -eq 'none') 'a schedule that is off or missing does nothing'

    $settings = Get-TrainingSettings
    $configured = $settings.schedule
    $readable = $false
    try { $null = Test-SchedulePaused $configured ([datetime]::UtcNow); $readable = $true } catch { }
    Expect ($readable -and [int]$configured.check_minutes -ge 1 -and [int]$configured.check_minutes -le 60) "training.json's schedule reads ($($configured.pause_from)-$($configured.pause_until) $($configured.timezone), every $($configured.check_minutes) minutes)"

    # The tasks as Install would register them (built in memory only).
    $tasks = @(New-ScheduleTasks $settings 'C:\example run')
    $every = $tasks[0].Task.Triggers[0].Repetition
    Expect ($tasks.Count -eq 2 -and $every.Interval -eq "PT$([int]$configured.check_minutes)M" -and $every.Duration -eq 'P1D') "the regular task repeats every $($configured.check_minutes) minutes all day ($($every.Interval), $($every.Duration))"
    Expect (-not $tasks[0].Task.Settings.WakeToRun -and $tasks[1].Task.Settings.WakeToRun) 'only the daily resume task may wake the computer'
    Expect (@($tasks | Where-Object { $_.Task.Settings.MultipleInstances -eq 'IgnoreNew' -and $_.Task.Principal.RunLevel -eq 'Limited' -and $_.Task.Principal.LogonType -eq 'Interactive' }).Count -eq 2) 'both tasks run one at a time, for this user, without administrator rights'
    $wakeAt = [datetime]$tasks[1].Task.Triggers[0].StartBoundary
    $wakeClock = Get-ScheduleClock $configured $wakeAt.ToUniversalTime()
    Expect ($wakeClock.ToString('HH:mm') -eq [string]$configured.pause_until) "the resume task fires at $($configured.pause_until) on the schedule's clock (local $($wakeAt.ToString('HH:mm')))"
    $argument = $tasks[0].Task.Actions[0].Arguments
    Expect ($argument -like '*training_schedule*' -and $argument -like '*C:\example run*') 'the tasks run the schedule on the configured run folder'

    # The HOLD file, in a temporary run folder with no processes: a manual stop writes it, a scheduled stop does not.
    $temp = Join-Path ([IO.Path]::GetTempPath()) ("schedule-check-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $temp | Out-Null
    try {
        & (Join-Path $PSScriptRoot 'stop_training.ps1') -RunDir $temp -TimeoutSeconds 1 -Scheduled | Out-Null
        Expect (-not (Test-Path (Join-Path $temp 'HOLD'))) 'a scheduled stop leaves no HOLD file'
        & (Join-Path $PSScriptRoot 'stop_training.ps1') -RunDir $temp -TimeoutSeconds 1 | Out-Null
        Expect (Test-Path (Join-Path $temp 'HOLD')) 'a manual stop writes the HOLD file'
        $held = Get-ScheduleStep $day $open $false (Test-Path (Join-Path $temp 'HOLD'))
        Expect ($held.Do -eq 'none') 'that HOLD file keeps the schedule from starting training'
        $script:RunDir = $temp
        $applied = Invoke-ScheduleApply | Out-String
        Expect ($applied -like '*No trained run*') 'Apply never starts a run folder that has not trained'
    } finally {
        Remove-Item -Recurse -Force -Path $temp -Confirm:$false -ErrorAction SilentlyContinue
    }
    if ($script:failed) { "FAILED ($script:failed)"; exit 1 }
    'PASSED'
}

switch ($Action) {
    'Apply' { Invoke-ScheduleApply }
    'Status' { Show-ScheduleStatus }
    'Check' { Test-Schedule }
    'Install' { Install-Schedule }
    'Uninstall' { Uninstall-Schedule }
}
