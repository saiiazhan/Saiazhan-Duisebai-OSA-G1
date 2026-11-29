#Requires -Version 5.1
<#
  Lab 7 - CLI dojo: evidence for the five hardest challenges (16-20).

  Run on the Windows guest, in an ELEVATED PowerShell, from the lab07-cli-dojo folder:
      Set-ExecutionPolicy -Scope Process Bypass
      .\scripts\collect-evidence.ps1

  Writes evidence\output-for-five-hardest.txt: every command, then its real output.
  Challenge 20 needs the local user 'dojo' from challenge 12.
#>

$ErrorActionPreference = 'Continue'
$outFile = Join-Path $PSScriptRoot '..\evidence\output-for-five-hardest.txt'
New-Item -ItemType Directory -Force -Path (Split-Path $outFile) | Out-Null
New-Item -ItemType Directory -Force -Path 'C:\dojo' | Out-Null

function Invoke-Step {
    param([string]$Title, [scriptblock]$Command)
    ''
    '=' * 78
    $Title
    'Time: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
    '-' * 78
    foreach ($line in ($Command.ToString().Trim() -split "`r?`n")) { 'PS> ' + $line.Trim() }
    ''
    try   { & $Command 2>&1 | Out-String -Width 220 }
    catch { 'ERROR: ' + $_.Exception.Message }
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

$result = & {
    'Lab 7 - CLI dojo - output for the five hardest challenges'
    'Host:       ' + $env:COMPUTERNAME
    'User:       ' + (whoami)
    'Elevated:   ' + $isAdmin
    'PowerShell: ' + $PSVersionTable.PSVersion
    'OS:         ' + (Get-CimInstance Win32_OperatingSystem).Caption + ' build ' + (Get-CimInstance Win32_OperatingSystem).BuildNumber
    'Collected:  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')

    Invoke-Step '16. Allow inbound ping (ICMPv4 echo request) through the firewall' {
        if (-not (Get-NetFirewallRule -DisplayName 'Dojo - Allow ICMPv4 echo' -ErrorAction SilentlyContinue)) {
            New-NetFirewallRule -DisplayName 'Dojo - Allow ICMPv4 echo' -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow | Out-Null
        }
        Get-NetFirewallRule -DisplayName 'Dojo - Allow ICMPv4 echo' | Select-Object DisplayName, Enabled, Direction, Action
        Get-NetFirewallRule -DisplayName 'Dojo - Allow ICMPv4 echo' | Get-NetFirewallPortFilter | Select-Object Protocol, IcmpType
    }

    Invoke-Step '17. Which services run inside the largest svchost.exe?' {
        $p = (Get-Process svchost | Sort-Object WorkingSet64 -Descending | Select-Object -First 1).Id
        Get-CimInstance Win32_Service -Filter "ProcessId=$p" | Select-Object ProcessId, Name, DisplayName, State
        tasklist /svc /fi "PID eq $p"
    }

    Invoke-Step '18. Export installed programs (name, version, publisher) to CSV' {
        $keys = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
                'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
        Get-ItemProperty $keys -ErrorAction SilentlyContinue | Where-Object DisplayName |
            Select-Object DisplayName, DisplayVersion, Publisher | Sort-Object DisplayName -Unique |
            Export-Csv C:\dojo\software.csv -NoTypeInformation -Encoding UTF8
        'Rows in CSV: ' + (Import-Csv C:\dojo\software.csv).Count
        Get-Content C:\dojo\software.csv -TotalCount 8
    }

    Invoke-Step '19. (docs) Daily 09:00 scheduled task that logs free space on C:' {
        $a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -WindowStyle Hidden -Command "Get-Date | Out-File -Append C:\dojo\disk.log; Get-Volume -DriveLetter C | Out-File -Append C:\dojo\disk.log"'
        $t = New-ScheduledTaskTrigger -Daily -At 9am
        Register-ScheduledTask -TaskName DojoDiskReport -Action $a -Trigger $t -Description 'OSArch Lab 7' -Force | Select-Object TaskName, State
        Start-ScheduledTask -TaskName DojoDiskReport
        Start-Sleep -Seconds 8
        Get-ScheduledTaskInfo -TaskName DojoDiskReport | Select-Object TaskName, LastRunTime, LastTaskResult, NextRunTime
        Get-Content C:\dojo\disk.log -Tail 8
    }

    Invoke-Step '20. (docs) Read-only, inherited access to C:\dojo for user dojo' {
        if (-not (Get-LocalUser -Name dojo -ErrorAction SilentlyContinue)) { 'User dojo does not exist - do challenge 12 first.' }
        icacls C:\dojo /grant 'dojo:(OI)(CI)RX'
        icacls C:\dojo
    }
}

$result | Out-File -FilePath $outFile -Encoding utf8
$result
"`nSaved to $((Resolve-Path $outFile).Path)"
