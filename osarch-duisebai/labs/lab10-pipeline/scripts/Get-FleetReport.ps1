# Lab 10 — The Fleet Report (PowerShell 7 on macOS)
# Run from any working directory. Input/output paths are relative to this script.
$ErrorActionPreference = 'Stop'

# 1. Paths and imports
$lab = Split-Path -Parent $PSScriptRoot
$inputDir = Join-Path $lab 'input'
$out = Join-Path $lab 'output'
$staff = @(Import-Csv (Join-Path $inputDir 'staff.csv'))
$inventory = @(Import-Csv (Join-Path $inputDir 'inventory.csv'))
New-Item -ItemType Directory -Path $out -Force | Out-Null

# 2. Collect live machine information (same fields as inventory.csv)
if (-not $IsMacOS) {
    throw 'This version is for macOS. Run it using PowerShell 7 on a Mac.'
}

$live = [PSCustomObject]@{
    Hostname = [Environment]::MachineName
    OS = [Environment]::OSVersion.VersionString
    MemoryGB = [math]::Round([long](sysctl -n hw.memsize) / 1GB, 1)
    FreeDiskGB = [math]::Round((Get-PSDrive -Name '/').Free / 1GB, 1)
    UptimeDays = [math]::Round((Get-Uptime).TotalDays, 1)
    LastUser = [Environment]::UserName
    ReportedAt = Get-Date -Format 'yyyy-MM-dd HH:mm'
}

if ($staff | Where-Object { $_.Hostname.Trim() -eq 'CHANGE-ME' }) {
    throw "Edit input/staff.csv: replace CHANGE-ME in E1001 with this machine's hostname ($($live.Hostname))."
}
$allMachines = @($inventory) + @($live)
$machineMap = @{}
foreach ($pc in $allMachines) {
    $machineMap[$pc.Hostname.Trim()] = $pc
}

# 3. Clean, deduplicate, validate and join
$departmentMap = @{
    'it' = 'IT'
    'i.t.' = 'IT'
    'information technology' = 'IT'
    'finance' = 'Finance'
    'fin' = 'Finance'
    'hr' = 'HR'
    'human resources' = 'HR'
    'sales' = 'Sales'
    'logistics' = 'Logistics'
}

$formats = [string[]]@('yyyy-MM-dd', 'dd.MM.yyyy')
$seen = @{}
$duplicates = 0

$joined = @(foreach ($person in $staff) {
    # Normalise all staff fields before checking duplicates.
    $id = ([string]$person.EmployeeId).Trim().ToUpperInvariant()
    $name = ([string]$person.FullName).Trim()
    $department = ([string]$person.Department).Trim()
    $email = ([string]$person.Email).Trim().ToLowerInvariant()
    $hostname = ([string]$person.Hostname).Trim()
    $hireDate = ([string]$person.HireDate).Trim()

    # Keep the first occurrence of a nonempty ID.
    if ($id -and $seen.ContainsKey($id)) {
        $duplicates++
        continue
    }
    if ($id) {
        $seen[$id] = $true
    }

    $issues = @()

    # Required fields and canonical department names
    if (-not $id) { $issues += 'Missing EmployeeId' }
    if (-not $name) { $issues += 'Missing FullName' }
    if (-not $department) {
        $issues += 'Missing Department'
    } elseif ($departmentMap.ContainsKey($department.ToLowerInvariant())) {
        $department = $departmentMap[$department.ToLowerInvariant()]
    } else {
        $issues += 'Unknown Department'
    }
    if (-not $hostname) { $issues += 'Missing Hostname' }

    # Accept only the two specified date formats, not locale-dependent guesses.
    if (-not $hireDate) {
        $issues += 'Missing HireDate'
    } else {
        $date = [datetime]::MinValue
        $valid = [datetime]::TryParseExact(
            $hireDate,
            $formats,
            [System.Globalization.CultureInfo]::InvariantCulture,
            [System.Globalization.DateTimeStyles]::None,
            [ref]$date
        )
        if ($valid) {
            $hireDate = $date.ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
        } else {
            $issues += 'Invalid HireDate'
        }
    }

    # Join using the hostname. An unmatched person remains in the result.
    $pc = $null
    if ($hostname) {
        if ($machineMap.ContainsKey($hostname)) {
            $pc = $machineMap[$hostname]
        } else {
            $issues += 'No machine report'
        }
    }

    $status = if ($issues.Count -gt 0) { 'FLAGGED' } else { 'OK' }

    [PSCustomObject]@{
        EmployeeId = $id
        FullName = $name
        Department = $department
        Email = $email
        Hostname = $hostname
        HireDate = $hireDate
        OS = if ($null -ne $pc) { $pc.OS } else { $null }
        MemoryGB = if ($null -ne $pc) { [double]$pc.MemoryGB } else { $null }
        FreeDiskGB = if ($null -ne $pc) { [double]$pc.FreeDiskGB } else { $null }
        UptimeDays = if ($null -ne $pc) { [double]$pc.UptimeDays } else { $null }
        Status = $status
        Issue = $issues -join '; '
    }
})

# 4. Filter, sort and group
$attention = @($allMachines | Where-Object {
    [double]$_.FreeDiskGB -lt 10 -or [double]$_.UptimeDays -gt 30
})
$owners = @($joined.Hostname)
$unowned = @($allMachines | Where-Object { $_.Hostname -notin $owners })
$sorted = @($joined | Sort-Object Department, FullName)
$groups = @($sorted | Group-Object Department)
$flagged = @($sorted | Where-Object Status -eq 'FLAGGED')
$ok = @($sorted | Where-Object Status -eq 'OK')

if ($staff.Count -ne ($duplicates + $flagged.Count + $ok.Count)) {
    throw 'Row accounting failed: rows in must equal OK + flagged + duplicates.'
}

# 5. Export CSV directly from objects (no Format-Table in the pipeline)
$sorted | Export-Csv (Join-Path $out 'fleet-clean.csv') -NoTypeInformation -Encoding utf8BOM

# 6. Build HTML fragments
$sections = @()
$sections += '<h1>Fleet Report</h1>'
$sections += "<p>Rows in: $($staff.Count)</p>"
$sections += "<p>Duplicates removed: $duplicates</p>"
$sections += "<p>Rows OK: $($ok.Count)</p>"
$sections += "<p>Rows flagged: $($flagged.Count)</p>"
$sections += "<p>Check: $($staff.Count) = $($ok.Count) + $($flagged.Count) + $duplicates</p>"

foreach ($group in $groups) {
    $groupName = if ($group.Name) { $group.Name } else { 'Unknown Department' }
    $groupName = [System.Net.WebUtility]::HtmlEncode($groupName)
    $sections += ($group.Group | ConvertTo-Html -Fragment -PreContent "<h2>$groupName ($($group.Count))</h2>")
}

$sections += ($attention | ConvertTo-Html -Fragment -Property Hostname, OS, FreeDiskGB, UptimeDays -PreContent "<h2>Needs attention ($($attention.Count))</h2>")
$sections += ($unowned | ConvertTo-Html -Fragment -Property Hostname, OS, MemoryGB, FreeDiskGB, UptimeDays, LastUser, ReportedAt -PreContent "<h2>Machines without owners ($($unowned.Count))</h2>")
$sections += ($flagged | ConvertTo-Html -Fragment -Property EmployeeId, FullName, Department, Hostname, Issue -PreContent "<h2>Flagged rows ($($flagged.Count))</h2>")

$head = @'
<meta charset="utf-8">
<title>Fleet Report</title>
<style>
body {
    font-family: Arial, sans-serif;
    margin: 30px;
    background: #f4f6f8;
    color: #222;
}
h1, h2 { color: #5b1a2a; }
table {
    border-collapse: collapse;
    width: 100%;
    background: white;
    margin-bottom: 30px;
}
th, td {
    border: 1px solid #ddd;
    padding: 10px;
    text-align: left;
    overflow-wrap: anywhere;
}
th {
    background-color: #5b1a2a;
    color: white;
}
tr:nth-child(even) { background: #fbf8f9; }
</style>
'@

ConvertTo-Html -Head $head -Body $sections | Set-Content (Join-Path $out 'fleet-report.html') -Encoding utf8

Write-Host "Rows in: $($staff.Count); duplicates: $duplicates; OK: $($ok.Count); flagged: $($flagged.Count)"
Write-Host "Needs attention: $($attention.Count); machines without owners: $($unowned.Count)"
Write-Host "Reports saved in: $out"
