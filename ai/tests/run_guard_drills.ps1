param(
    [int]$Workers = 3,
    [switch]$Keep
)
# End-to-end drills of the training health guard in a throwaway run folder (never the real run), with real trainers and
# workers and the same command the scheduled task runs: a healthy run is left alone, a killed trainer is restarted, a
# frozen one is ended and restarted, a broken network is rolled back, and the fourth failure stops training for good.
# Takes about 20 minutes, far longer on a busy computer. It needs its own small settings, so it writes training.local.json for as long as it runs and
# refuses to start where that file exists (a computer that trains).
$ErrorActionPreference = 'Stop'
$training = Join-Path (Split-Path $PSScriptRoot -Parent) 'training'
. (Join-Path $training 'training_common.ps1')
$localSettings = Join-Path $training 'training.local.json'
if (Test-Path $localSettings) { throw "$localSettings exists, so this may be a computer that trains. The drills replace it and do not run here." }
$base = Join-Path $env:TEMP ("mob-guard-drills-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$run = Join-Path $base 'run'
$failures = 0
function Check([bool]$Condition, [string]$Label) {
    if ($Condition) { "PASS $Label" } else { "FAIL $Label"; $script:failures++ }
}
function Get-Updates {
    $metrics = Join-Path $run 'logs\metrics.jsonl'
    if (Test-Path $metrics) { @(Get-Content $metrics).Count } else { 0 }
}
function Wait-Until([scriptblock]$Condition, [int]$Seconds) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $deadline) { if (& $Condition) { return $true }; Start-Sleep -Seconds 2 }
    $false
}
# What the scheduled task runs, in the same hidden way. (Reading its output through a pipe would wait for the training it
# starts, which holds the pipe open.)
function Invoke-Apply {
    $script:task = Start-Process -FilePath (Join-Path $env:WINDIR 'System32\wscript.exe') -PassThru `
        -ArgumentList @('//B', '//Nologo', "`"$(Join-Path $training 'training_schedule.vbs')`"", "`"$run`"")
    if (-not $script:task.WaitForExit(1800000)) { throw 'The schedule check did not finish in 30 minutes.' }
    $log = Join-Path $run 'schedule.log'
    if (Test-Path $log) { Get-Content $log -Tail 5 | ForEach-Object { "  | $_" } | Out-Host }
}
function Get-GuardState { Get-Content (Join-Path $run 'guard\state.json') -Raw | ConvertFrom-Json }
function Get-Actions {
    $state = Join-Path $run 'guard\state.json'
    if (-not (Test-Path $state)) { return @() }
    @((Get-Content $state -Raw | ConvertFrom-Json).actions | ForEach-Object { $_.action })
}
function Get-TrainerId { [int](Get-Content (Join-Path $run 'trainer.json') -Raw | ConvertFrom-Json).pid }

Add-Type -Namespace Drill -Name Native -MemberDefinition '[DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr handle);'
$python = (Get-TrainingSettings).python
$clock = (Get-ScheduleClock (Get-TrainingSettings).schedule ([datetime]::UtcNow))
$settings = [pscustomobject]@{
    run_name = 'guard-drills'
    workers = $Workers
    schedule = [pscustomobject]@{ pause_from = $clock.AddHours(8).ToString('HH:mm'); pause_until = $clock.AddHours(9).ToString('HH:mm') }
    shards = [pscustomobject]@{ rows = 1024 }
    trainer = [pscustomobject]@{ batch_rows = 32768; minibatch_sequences = 512; checkpoint_minutes = 0.2; benchmark_milestones = $false
                                 learning_rate = 0.00001; max_learning_rate = 0.00001 }
    guard = [pscustomobject]@{ mode = 'act'; stall_minutes = 2; confirm_seconds = 5; restarts_per_6h = 2; good_every_minutes = 0; min_free_gb = 1 }
}
try {
    New-Item -ItemType Directory -Force -Path $run | Out-Null
    $settings | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 $localSettings
    & (Join-Path $training 'start_training.ps1') -RunDir $run -Workers $Workers | Out-Host

    'A healthy run'
    Check (Wait-Until { (Get-Updates) -ge 25 } 900) "the drill run trains ($(Get-Updates) updates)"
    Start-Sleep -Seconds 15
    $ids = @(Get-TrainingProcesses $run | ForEach-Object { $_.Process.Id })
    Invoke-Apply
    $same = @(Get-TrainingProcesses $run | ForEach-Object { $_.Process.Id })
    Check ("$ids" -eq "$same" -and @((Get-GuardState).findings).Count -eq 0 -and @(Get-Actions).Count -eq 0) 'a healthy run is left alone'
    $good = @(Get-ChildItem (Join-Path $run 'guard\good') -Filter 'ckpt_*.pt' -ErrorAction SilentlyContinue)
    Check ($good.Count -eq 1) "and its checkpoint is copied aside ($($good.Name))"

    'A killed trainer'
    Stop-Process -Id (Get-TrainerId) -Force -Confirm:$false
    Check (Wait-Until { @(Get-TrainingProcesses $run | Where-Object { $_.Role -eq 'trainer' }).Count -eq 0 } 20) 'the trainer dies while the workers live on'
    Check (@(Get-TrainingProcesses $run).Count -eq $Workers) "all $Workers workers are still there"
    Invoke-Apply
    $before = Get-Updates
    Check ("$(Get-Actions)" -eq 'restart' -and @(Get-TrainingProcesses $run).Count -eq $Workers + 1) 'the guard restarts training'
    Check (Wait-Until { (Get-Updates) -gt $before + 2 } 600) 'and it trains on'
    Check (-not (Test-Path (Join-Path $run 'HOLD'))) 'without holding the schedule'

    'A frozen trainer'
    $frozen = Get-TrainerId
    $handle = (Get-Process -Id $frozen).Handle
    [Drill.Native]::NtSuspendProcess($handle) | Out-Null
    Start-Sleep -Seconds 140
    Invoke-Apply
    $before = Get-Updates
    Check ("$(Get-Actions)" -eq 'restart restart') 'the guard restarts a trainer that makes no updates'
    Check (-not (Get-Process -Id $frozen -ErrorAction SilentlyContinue)) 'the frozen trainer is gone'
    Check (Wait-Until { (Get-Updates) -gt $before + 2 } 600) 'and training goes on'

    'A broken network'
    & (Join-Path $training 'stop_training.ps1') -RunDir $run -Scheduled | Out-Null
    $poison = Join-Path $base 'poison.py'
    @'
import sys
from pathlib import Path
sys.path.insert(0, sys.argv[2])
import safe_files as S
folder = Path(sys.argv[1]) / "checkpoints"
state, path = S.load_checkpoint(folder)
for name in state["critic"]:
    state["critic"][name] = state["critic"][name] * 1e25
state["version"] += 1
S.save_checkpoint(folder, state, state["version"], 5)
print(f"Poisoned checkpoint {state['version']}")
'@ | Set-Content -Encoding ascii $poison
    & $python $poison $run $training | Out-Host
    & (Join-Path $training 'start_training.ps1') -RunDir $run -Workers $Workers | Out-Null
    Check (Wait-Until { (Get-Content (Join-Path $run 'trainer.json') -Raw | ConvertFrom-Json).state -eq 'broken' } 600) 'a trainer whose network overflows discards its updates and gives up'
    Start-Sleep -Seconds 3
    Invoke-Apply
    $before = Get-Updates
    Check ("$(Get-Actions)" -eq 'restart restart rollback') 'the guard rolls back'
    $moved = @(Get-ChildItem (Join-Path $run 'guard') -Directory -Filter 'rollback_*' | ForEach-Object { Get-ChildItem $_.FullName -Filter 'ckpt_*.pt' })
    Check ($moved.Count -gt 0) "what it replaced is kept ($($moved.Count) checkpoints)"
    Check (Wait-Until { (Get-Updates) -gt $before + 2 } 600) 'and the healthy network trains on'
    $state = Get-Content (Join-Path $run 'trainer.json') -Raw | ConvertFrom-Json
    Check ($state.discarded_updates -eq 0) 'with no discarded updates'

    'One failure too many'
    Stop-Process -Id (Get-TrainerId) -Force -Confirm:$false
    Start-Sleep -Seconds 3
    Invoke-Apply
    Check ("$(Get-Actions)" -eq 'restart restart rollback stop' -and @(Get-TrainingProcesses $run).Count -eq 0) 'after its limit the guard stops training'
    Invoke-Apply
    Check ((Test-Path (Join-Path $run 'HOLD')) -and @(Get-TrainingProcesses $run).Count -eq 0) 'and it stays stopped until someone starts it'
    $errors = @(Get-ChildItem (Join-Path $run 'logs') -Filter '*.err' | Select-String -Pattern 'SCRIPT ERROR|Traceback|Parse Error')
    Check ($errors.Count -eq 0) 'no script errors in any log'
    if ($errors.Count -gt 0) { $errors | Select-Object -First 5 | ForEach-Object { "  $_" } }
    'guard.log:'
    Get-Content (Join-Path $run 'guard\guard.log') | ForEach-Object { "  $_" }
}
finally {
    # A check that is still going could start training again after the clean-up.
    if ($script:task -and -not $script:task.HasExited) { 'Waiting for the schedule check to end before cleaning up...'; $script:task.WaitForExit() }
    foreach ($entry in @(Get-TrainingProcesses $run)) { Stop-Process -Id $entry.Process.Id -Force -Confirm:$false -ErrorAction SilentlyContinue }
    Remove-Item $localSettings -ErrorAction SilentlyContinue
    if (-not $Keep) { Start-Sleep -Seconds 2; Remove-Item -Recurse -Force $base -ErrorAction SilentlyContinue } else { "Kept $base" }
}
if ($failures -gt 0) { throw "$failures guard drill check(s) failed." }
'Guard drills passed.'
exit 0
