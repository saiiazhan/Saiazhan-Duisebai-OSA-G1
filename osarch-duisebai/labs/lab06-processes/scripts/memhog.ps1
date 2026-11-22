# Optional: push the Windows guest into low memory so that Event 2004 appears
# (only needed if windows-memory-events.ps1 finds nothing from Lab 2).
# Allocates 100 MB at a time and touches every page. Ctrl+C to stop.
# Close other apps first; Windows will grow the page file, which takes a while.
$hold = New-Object System.Collections.ArrayList
$total = 0
while ($true) {
  $b = New-Object byte[] (100MB)
  for ($i = 0; $i -lt $b.Length; $i += 4096) { $b[$i] = 1 }
  [void]$hold.Add($b)
  $total += 100
  "{0}  allocated={1} MB" -f (Get-Date -Format HH:mm:ss), $total
  Start-Sleep -Milliseconds 200
}
