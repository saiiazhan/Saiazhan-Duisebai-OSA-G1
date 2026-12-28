<#
.SYNOPSIS
Cleans the HR staff export and builds a report by department.
.DESCRIPTION
Normalises names, department labels and dates. Deduplicates valid email
addresses and keeps questionable records marked for review.
.PARAMETER InputPath
Source UTF-8 comma-separated CSV.
.PARAMETER OutputDir
Destination for staff-clean.csv and staff-report.html.
.EXAMPLE
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
#>
param(
    [Parameter(Mandatory)][string]$InputPath,
    [Parameter(Mandatory)][string]$OutputDir
)
$ErrorActionPreference = 'Stop'
function Clean([string]$Value) { ($Value.Trim() -replace '\s+', ' ') }
function Encode([string]$Value) { [Net.WebUtility]::HtmlEncode($Value) }
try {
    if (!(Test-Path -LiteralPath $InputPath -PathType Leaf)) {
        Write-Output "Input file not found: $InputPath"
        exit 1
    }
    $rows = @(Import-Csv -LiteralPath $InputPath -Encoding UTF8)
    if (!$rows.Count) { throw 'The input has no staff rows.' }
    $fields = 'EmployeeID','FullName','Email','Department','Position','HireDate','Salary'
    foreach ($field in $fields) {
        if ($field -notin $rows[0].PSObject.Properties.Name) { throw "Missing column: $field" }
    }
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $formats = [string[]]@('yyyy-MM-dd','d.M.yyyy','M/d/yyyy')
    $seen = @{}
    $duplicates = 0
    $cleaned = @(foreach ($row in $rows) {
        $issues = @()
        foreach ($field in $fields) {
            $row.$field = Clean $row.$field
            if (!$row.$field) { $issues += "Missing $field" }
        }
        $row.Email = $row.Email.ToLowerInvariant()
        $valid = $row.Email -match '^[^@\s]+@[^@\s]+\.[^@\s]+$'
        if ($row.Email -and !$valid) { $issues += 'Invalid email' }
        $row.FullName = $culture.TextInfo.ToTitleCase($row.FullName.ToLowerInvariant())
        $row.Department = switch -Regex ($row.Department) {
            '^$' { 'Unassigned'; break }
            '^(it|i\.t\.|information technology)$' { 'IT'; break }
            '^(hr|human resources)$' { 'HR'; break }
            '^(fin|finance)$' { 'Finance'; break }
            '^(ops|operations)$' { 'Operations'; break }
            '^sales$' { 'Sales'; break }
            default { $_ }
        }
        $date = [datetime]::MinValue
        if ([datetime]::TryParseExact($row.HireDate,$formats,$culture,[Globalization.DateTimeStyles]::None,[ref]$date)) {
            $row.HireDate = $date.ToString('yyyy-MM-dd',$culture)
        } elseif ($row.HireDate) { $issues += 'Invalid HireDate' }
        if ($row.Salary -and $row.Salary -notmatch '^[0-9]+$') { $issues += 'Invalid Salary' }

        # Only collapse records that agree after normalisation.
        if ($valid -and $seen.ContainsKey($row.Email)) {
            $first = $seen[$row.Email]
            $different = @($fields | Where-Object { $row.$_ -cne $first.$_ })
            if (!$different.Count) { $duplicates++; continue }
            $issues += 'Conflicting email'
            if ($first.ReviewReason -notlike '*Conflicting email*') {
                $first.ReviewReason = ($first.ReviewReason + '; Conflicting email').TrimStart('; ')
            }
        } elseif ($valid) { $seen[$row.Email] = $row }
        $row | Add-Member -NotePropertyName ReviewReason -NotePropertyValue ($issues -join '; ')
        $row
    })
    $cleaned = @($cleaned | Sort-Object Department,EmployeeID)
    $flagged = @($cleaned | Where-Object ReviewReason).Count
    $summary = "Rows in: $($rows.Count) | Duplicates removed: $duplicates | Rows flagged: $flagged | Rows out: $($cleaned.Count)"
    $groups = $cleaned | Group-Object Department
    function SalaryTotal($staff) {
        $sum = ($staff | Where-Object { $_.Salary -match '^[0-9]+$' } | Measure-Object Salary -Sum).Sum
        '{0:N0}' -f [decimal]$sum
    }
    $html = @(
@'
<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Staff by department</title>
<style>
body{background:#f5f7f9;color:#18344a;font:15px/1.45 "Segoe UI",sans-serif;margin:4% auto;padding:0 3%;max-width:1180px}
h1{font-size:36px;letter-spacing:-1px;margin:.2em 0}h2{margin:2em 0 .5em}
small{font-weight:bold;color:#006b65;letter-spacing:2px}
div{overflow:auto}table{border-collapse:collapse;width:100%;background:white;font-variant-numeric:tabular-nums}
th,td{padding:10px;text-align:left;border-bottom:1px solid #dce4ea}th{background:#15374c;color:white}
tr.review{background:#fff0ce}tr.total{font-weight:bold;background:#d9f2ed}
td:nth-child(5){white-space:nowrap}a{color:#00645d}
@media print{body{margin:0;font-size:10px}tr,h2{break-inside:avoid}h2{break-after:avoid}div{overflow:visible}}
</style></head><body><small>HR / STAFF REGISTER</small><h1>Staff by department</h1>
'@
        "<p>$summary</p>"
        '<p>Totals include flagged employees. Salary sums use the source units. Check the highlighted records with HR.</p>'
        '<table><tr><th>Department</th><th>Employees</th><th>Salary total</th><th>Review</th></tr>'
        foreach ($g in $groups) {
            $count = @($g.Group | Where-Object ReviewReason).Count
            "<tr><td><a href='#d$($g.Group[0].EmployeeID -replace '\D','')'>$(Encode $g.Name)</a></td><td>$($g.Count)</td><td>$(SalaryTotal $g.Group)</td><td>$count</td></tr>"
        }
        "<tr class='total'><td>All staff</td><td>$($cleaned.Count)</td><td>$(SalaryTotal $cleaned)</td><td>$flagged</td></tr></table>"
        foreach ($g in $groups) {
            "<h2 id='d$($g.Group[0].EmployeeID -replace '\D','')'>$(Encode $g.Name) ($($g.Count))</h2>"
            '<div><table><tr><th>ID</th><th>Name</th><th>Email</th><th>Position</th><th>Hire date</th><th>Salary</th><th>Review</th></tr>'
            foreach ($item in $g.Group) {
                if ($item.ReviewReason) { '<tr class="review">' } else { '<tr>' }
                foreach ($col in 'EmployeeID','FullName','Email','Position','HireDate','Salary','ReviewReason') {
                    "<td>$(Encode $item.$col)</td>"
                }
                '</tr>'
            }
            '</table></div>'
        }
        '</body></html>'
    )
    $csv = Join-Path $OutputDir 'staff-clean.csv'
    $report = Join-Path $OutputDir 'staff-report.html'
    foreach ($target in @($csv,$report)) {
        if ((Test-Path -LiteralPath $target) -and ((Resolve-Path -LiteralPath $target).Path -eq (Resolve-Path -LiteralPath $InputPath).Path)) { throw 'Choose a separate output directory.' }
    }
    if (!(Test-Path -LiteralPath $OutputDir)) { New-Item -Type Directory -Path $OutputDir | Out-Null }
    $cleaned | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
    $html | Set-Content -LiteralPath $report -Encoding UTF8
    $summary
} catch {
    Write-Output ("Report failed: " + ($_.Exception.Message -replace '[\r\n]+',' '))
    exit 1
}
