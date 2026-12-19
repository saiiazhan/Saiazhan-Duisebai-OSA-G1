# Lab 10 checklist (week 13)

## Evidence files
- [ ] `../scripts/Get-FleetReport.ps1`: the script
- [ ] `../output/fleet-clean.csv`: cleaned data with a Flag column
- [ ] `../output/fleet-report.html`: HTML report grouped by department

## Notes
The script assumes columns Name, Department, Email and optionally HireDate. If your file differs, edit `$required` and the column names near the top, and extend `$deptMap` after inspecting the real department values.
Date ambiguity (03/04/2024) cannot be fixed by code: look at the data, state your assumption, flag what you cannot resolve.
Not yet: script only works from your own folder (it uses $PSScriptRoot, so it should work anywhere), or an output missing.
Never put Format-Table in the middle of a pipeline you export from.

## Before you submit
- [ ] Folder name is lowercase, hyphens, two-digit number
- [ ] README follows the template and "What did not work the first time" holds a REAL problem
- [ ] Every evidence file listed exists, and text evidence starts with the command that produced it
- [ ] No passwords, keys or secrets anywhere
- [ ] Canvas link points to THIS folder (labs/<this-folder>), not the repo root
