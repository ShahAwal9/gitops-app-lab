<#
.SYNOPSIS
Detect and clean up stale kubectl port-forward processes listening on a local port.

.DESCRIPTION
This script finds processes that are listening on a specified local TCP port and
terminates those that appear to be `kubectl port-forward` processes.

.PARAMETER Port
Local port to check (default: 8080).

.PARAMETER Force
Skip interactive confirmation and terminate detected processes.

.PARAMETER DryRun
Show what would be done without terminating processes.

.EXAMPLE
# Dry run on default port 8080
.
./cleanup-portforward.ps1 -DryRun

.EXAMPLE
# Kill detected kubectl port-forward processes on port 8080
.
./cleanup-portforward.ps1 -Force
#>

param(
    [int]
    $Port = 8080,

    [switch]
    $Force,

    [switch]
    $DryRun
)

function Get-ListenerProcesses($port) {
    Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue |
      Select-Object -ExpandProperty OwningProcess -Unique
}

$pids = Get-ListenerProcesses -port $Port
if (-not $pids) {
    Write-Host "No listeners found on port $Port." -ForegroundColor Green
    exit 0
}

$targets = foreach ($pid in $pids) {
    $proc = Get-CimInstance Win32_Process -Filter "ProcessId=$pid" -ErrorAction SilentlyContinue
    [pscustomobject]@{
        Pid = $pid
        Name = $proc.Name
        CommandLine = ($proc.CommandLine -replace "\s+"," ")
        IsKubectlPortForward = (($proc.Name -match 'kubectl') -and ($proc.CommandLine -match 'port-forward'))
    }
}

Write-Host "Listeners found on port $Port:" -ForegroundColor Cyan
$targets | Format-Table -AutoSize

$toKill = $targets | Where-Object { $_.IsKubectlPortForward }
if (-not $toKill) {
    Write-Host "No kubectl port-forward processes detected on port $Port. Nothing to do." -ForegroundColor Yellow
    exit 0
}

Write-Host "`nkubectl port-forward processes to be removed:" -ForegroundColor Cyan
$toKill | Format-Table -AutoSize

if ($DryRun) {
    Write-Host "Dry run only; no processes will be terminated." -ForegroundColor Yellow
    exit 0
}

if (-not $Force) {
    $ans = Read-Host "Terminate these processes? (y/N)"
    if ($ans -notin @('y','Y')) {
        Write-Host "Aborted by user." -ForegroundColor Yellow
        exit 0
    }
}

foreach ($t in $toKill) {
    try {
        Stop-Process -Id $t.Pid -Force -ErrorAction Stop
        Write-Host "Terminated PID $($t.Pid) ($($t.Name))." -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to terminate PID $($t.Pid): $_"
    }
}

Write-Host "Done." -ForegroundColor Green
exit 0
