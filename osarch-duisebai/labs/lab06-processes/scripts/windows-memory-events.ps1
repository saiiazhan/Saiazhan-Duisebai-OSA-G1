# Lab 6, step 37: the Windows equivalent of the kernel's OOM record.
# Low-memory events come from Resource-Exhaustion-Detector (Event ID 2004)
# in the System log. Run in PowerShell; -> windows-memory-events.txt
$out = Join-Path $PSScriptRoot "windows-memory-events.txt"
& {
  "Windows memory events on $env:COMPUTERNAME, $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
  ""
  "PS> Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Resource-Exhaustion-Detector'} -MaxEvents 5 | Format-List TimeCreated,Id,LevelDisplayName,Message"
  try {
    Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Resource-Exhaustion-Detector'} -MaxEvents 5 -ErrorAction Stop |
      Format-List TimeCreated,Id,LevelDisplayName,Message | Out-String -Width 200
  } catch { "No Resource-Exhaustion-Detector events found: $($_.Exception.Message)" }
  ""
  "PS> Get-WinEvent -FilterHashtable @{LogName='System'; Id=26} -MaxEvents 5   (Application Popup: 'system is low on virtual memory')"
  try {
    Get-WinEvent -FilterHashtable @{LogName='System'; Id=26} -MaxEvents 5 -ErrorAction Stop |
      Format-List TimeCreated,Id,ProviderName,Message | Out-String -Width 200
  } catch { "No Event ID 26 found." }
} | Out-File -Encoding utf8 $out
"Written $out"
