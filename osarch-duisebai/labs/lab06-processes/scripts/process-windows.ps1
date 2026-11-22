# Lab 6, step 33 (Windows side): text evidence for the figures Task Manager
# and Process Explorer show.
# Usage (PowerShell):  .\process-windows.ps1 -Name PING    (or -Id 1234)
#   -> process-windows.txt next to the script; copy it into evidence/
param([string]$Name, [int]$Id)
$out = Join-Path $PSScriptRoot "process-windows.txt"

if ($Id) { $p = Get-Process -Id $Id } else { $p = Get-Process -Name $Name | Select-Object -First 1 }
$pid_ = $p.Id

& {
  "Process $pid_ on $env:COMPUTERNAME, $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
  ""
  "PS> Get-Process -Id $pid_ | Format-List Id,ProcessName,Handles,Threads,WorkingSet64,PrivateMemorySize64,PagedMemorySize64,VirtualMemorySize64,StartTime"
  Get-Process -Id $pid_ | Format-List Id,ProcessName,Handles,@{n='Threads';e={$_.Threads.Count}},WorkingSet64,PrivateMemorySize64,PagedMemorySize64,VirtualMemorySize64,StartTime | Out-String
  "PS> Get-CimInstance Win32_Process -Filter `"ProcessId=$pid_`" | Format-List ProcessId,ParentProcessId,CommandLine,HandleCount,WorkingSetSize,PrivatePageCount"
  $w = Get-CimInstance Win32_Process -Filter "ProcessId=$pid_"
  $w | Format-List ProcessId,ParentProcessId,CommandLine,HandleCount,WorkingSetSize,PrivatePageCount | Out-String
  "PS> parent process"
  $pp = Get-CimInstance Win32_Process -Filter "ProcessId=$($w.ParentProcessId)"
  if ($pp) { $pp | Format-List ProcessId,Name,CommandLine | Out-String } else { "Parent $($w.ParentProcessId) no longer exists (Windows does not re-parent orphans)." }
} | Out-File -Encoding utf8 $out

"Written $out"
