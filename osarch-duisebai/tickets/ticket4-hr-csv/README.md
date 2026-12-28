# Ticket 4 — Monthly HR staff report

## 1. What was asked

From Aliya B. (HR), subject “staff list”

> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed

HR needs to repeat the same checks each month and trace questionable rows back to the original export. Five pairs look different in the raw file but agree after cleaning. Four other records need HR input.

- **Identity.** Can employees share an address? I assumed each valid work email identifies one person. I also checked every field before dropping a repeat. A shared address with conflicting details needs review. Rows without an email stay separate.
- **Totals.** Does HR need headcount, salary or both? I included both and counted flagged records so staff do not disappear from the totals. Salary values use the file's units. HR should confirm the currency and pay period before using these figures for payroll.
- **Dates.** Does 4/12/2022 mean April 12 or December 4? Values such as 8/19/2024 support month-first slash dates. Dotted dates use day first, as in 18.07.2022. I kept impossible dates visible for correction.
- **Names and departments.** I assumed all seven columns are required. I used title case for names and combined department aliases. HR should confirm unusual capitalization and the department of employee 1040. Unassigned is a reporting label.

## 3. What I did

Keep [the source](input/staff-raw.csv) unchanged. From the ticket folder, run these commands in PowerShell.

```powershell
Get-Help .\Build-StaffReport.ps1 -Full
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```

The script trims whitespace, lowercases emails and converts valid dates to ISO format before comparing rows. IT includes I.T. and Information Technology, HR includes Human Resources, FIN maps to Finance and Ops maps to Operations. The [clean CSV](output/staff-clean.csv) keeps the source columns plus ReviewReason. The [HTML report](output/staff-report.html) links each department to its staff list. Use a new output folder each month to preserve earlier reports.

The five repeated IDs were 1001, 1005, 1011, 1020 and 1033. The 47 input rows yielded 42 records, matching the number of distinct source IDs.

| Department | Employees | Salary total | Review |
|---|---:|---:|---:|
| Finance | 8 | 4,110,000 | 1 |
| HR | 7 | 2,850,000 | 0 |
| IT | 11 | 6,180,000 | 1 |
| Operations | 7 | 3,220,000 | 0 |
| Sales | 8 | 3,590,000 | 1 |
| Unassigned | 1 | 450,000 | 1 |
| **Total** | **42** | **20,400,000** | **4** |

Ask HR for the email of 1039, department of 1040, full name of 1041 and correct hire date of 1042. February 31 is invalid.

## 4. Evidence

- [PowerShell help](evidence/get-help-output.txt) shows the input and output parameters and an example.
- [Missing input](evidence/missing-file-error.txt) shows the message and exit code 1.
- [Partner run](evidence/run-on-another-machine.txt) is the required record of a second computer processing the original CSV.

## 5. What I would do differently

I would ask HR to confirm that EmployeeID is permanent and add an effective date to the export. This would make it possible to distinguish job changes from conflicting duplicates and handle new email addresses across months.
