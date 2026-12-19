# Lab 10 — The Fleet Report

**Student:** Duisebai Saiazhan
**Pair:** Duisebai / Issayev
**Driver first half:** Duisebai
**Machine:** MacBook-Pro-2026, macOS, PowerShell 7.7.1
**Date:** 19 December 2026

## How to run it
$lab = '/absolute/path/to/labs/lab10-pipeline'
Requirements: macOS, PowerShell 7, and the two input CSV files in the `input/` directory. In `input/staff.csv`, replace only the hostname `CHANGE-ME` for employee E1001 with the actual hostname printed by `[Environment]::MachineName` (on my Mac: `MacBook-Pro-2026`).

From the lab folder:

```powershell
pwsh
./scripts/Get-FleetReport.ps1
```

To verify that the script works from another directory, first set `$lab` to the absolute path of this lab folder, then run:

```powershell
$lab = '/absolute/path/to/labs/lab10-pipeline'
Set-Location $HOME
& (Join-Path $lab 'scripts/Get-FleetReport.ps1')
Get-ChildItem (Join-Path $lab 'output')
```

The script builds its paths from `$PSScriptRoot` and creates both reports without needing manual edits to the output.

## What was wrong with the input

The staff list contained 25 input rows. I inspected the data before applying the cleaning rules. The counts below describe the supplied files; some categories overlap.

| Problem | How I found it | Rows | What the script does |
|---|---|---:|---|
| Duplicate EmployeeId | `Group-Object EmployeeId \| Where-Object Count -gt 1` | 4 rows, 2 extra | Normalises IDs, keeps the first E1007 and E1015, counts two removed rows |
| Inconsistent department names | `Group-Object Department -CaseSensitive` | 8 noncanonical nonempty values | Maps aliases to IT, Finance, HR, Sales or Logistics |
| Leading/trailing spaces | Compared each value with its `.Trim()` result | 3 rows | Trims all fields |
| Uppercase email address | `Where-Object { $_.Email -cmatch '[A-Z]' }` | 1 | Converts email to lower case |
| Empty required fields | `Where-Object { -not $_.EmployeeId -or -not $_.FullName -or -not $_.Department -or -not $_.HireDate -or -not $_.Hostname }` | 3 | Flags missing EmployeeId, Department or Hostname |
| Dates in dd.MM.yyyy format | `Where-Object { $_.HireDate -notmatch '^\d{4}-\d{2}-\d{2}$' }` | 3 repairable | Converts to yyyy-MM-dd |
| Ambiguous or impossible dates | `[datetime]::TryParseExact(...)` with two allowed formats | 2 | Flags 03/04/2023 and 2023-02-30 |
| Hostname has no machine report | Hostname lookup against inventory plus live machine | 3 nonempty unmatched hostnames | Keeps the staff row and adds No machine report |

Department aliases included IT, it, I.T., Information Technology, FIN, finance, Human Resources and sales. The only manual input change is the E1001 hostname.

## Rows

Expected accounting with the supplied data after the hostname replacement (confirm against the console output from the final run):

| Metric | Count |
|---|---:|
| Rows in | 25 |
| Duplicates removed | 2 |
| Rows retained in CSV | 23 |
| Rows flagged | 6 |
| Rows OK | 17 |

**Check: 25 = 17 + 6 + 2.**

A row can have multiple issues. Flagged rows remain in the final CSV and are identified by Status and Issue. The two duplicate records are counted rather than discarded without explanation.

## What I did

1. Collected live system information using PowerShell on my Mac:

   ```powershell
   [Environment]::MachineName
   [Environment]::OSVersion
   sysctl -n hw.memsize
   Get-PSDrive -PSProvider FileSystem
   Get-Uptime
   [Environment]::UserName
   ```

2. Imported staff and inventory using `Import-Csv` and inspected the staff records with `Measure-Object`, `Group-Object` and `Where-Object`.
3. Normalised whitespace, email addresses and employee IDs, mapped department aliases and retained the first duplicate using a hashtable.
4. Validated dates with `TryParseExact` using invariant culture. Only yyyy-MM-dd and dd.MM.yyyy were accepted.
5. Created a hostname lookup table from the inventory and live machine, then joined every retained staff record to its matching machine. Nonmatching records were flagged.
6. Filtered the machines with less than 10 GB free disk or more than 30 days of uptime. Listed machines without owners separately.
7. Sorted by department and employee name, grouped by department, exported objects directly with `Export-Csv` and made HTML tables using `ConvertTo-Html -Fragment`.

## Result

The supplied inventory contains 20 computers; the live measurement adds one more. The initial live measurement on my Mac showed 16 GB of memory, about 124.7 GB free disk space, and about 2.8 days of uptime. These values are collected again whenever the script runs.

The expected report identifies seven machines needing attention based on the supplied inventory (the count may change if the live Mac crosses a threshold), and two machines without staff owners: ALM-OLD-07 and ALM-MTG-01.

## What did not work the first time

The command `brew install --cask powershell` failed because the cask was unavailable in my Homebrew installation. Installing with `brew install powershell` worked, and `$PSVersionTable.PSVersion` confirmed version 7.7.1.

I also entered `else` separately after a completed `if` block in the interactive PowerShell terminal. PowerShell treated it as a separate command and returned an error. I learned to submit the whole conditional together (using `} else {` on the same line when entering it interactively).

## Evidence

- [scripts/Get-FleetReport.ps1](scripts/Get-FleetReport.ps1) — end-to-end script
- [input/staff.csv](input/staff.csv) — input staff records; E1001 hostname updated
- [input/inventory.csv](input/inventory.csv) — machine inventory
- [output/fleet-clean.csv](output/fleet-clean.csv) — all retained records, including flagged rows
- [output/fleet-report.html](output/fleet-report.html) — summary, department groups, attention list, unowned machines and flagged records

