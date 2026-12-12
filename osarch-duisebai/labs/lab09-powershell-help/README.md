# Lab 9 — The help-system scavenger hunt

Pair: Duisebay / Issayev  
Driver first half: Duisebay  
Machine: macOS host (VMware Fusion), Windows 11 guest, PowerShell 7.7.1  
Date: 12.12.2026  

## Q1
**Answer:** Cmdlet `Stop-Service` with the `-Force` parameter.  
**Path:** `Get-Command *service*` → `Get-Help Stop-Service -Examples` → `Get-Help Stop-Service -Parameter Force`

## Q2
**Answer:** `Get-Command -Noun Process`  
**Path:** `Get-Help Get-Command` → `Get-Help Get-Command -Parameter System.String` (dead end: `System.String` is the argument type, not the parameter name) → `Get-Help Get-Command -Parameter Noun` → `Get-Command -Noun Process`

## Q3
**Answer:** `-Recurse` makes `Get-ChildItem` go into subfolders, and `-Depth` limits how many levels deep it goes.  
**Path:** `Get-Help Get-ChildItem` → `Get-Help Get-ChildItem -Examples` → `Get-Help Get-ChildItem -Parameter Recurse` → `Get-Help Get-ChildItem -Parameter Depth`

## Q4
**Answer:** `Get-ChildItem -Hidden -File` (`-Hidden` filters to hidden items only, and `-File` restricts the output to files rather than directories).  
**Path:** `Get-Help Get-ChildItem -Parameter Force` (dead end: shows hidden items alongside normal ones) → `Get-Help Get-ChildItem -Parameter *` → `Get-Help Get-ChildItem -Parameter Hidden` → `Get-Help Get-ChildItem -Parameter File`

## Q5
**Answer:** `?` stands for `Where-Object`, `%` stands for `ForEach-Object`, and `sort` stands for `Sort-Object`. (Observation: in `Get-Alias ?`, `?` acts as a single-character wildcard and lists all one-character aliases at once, including `%`; using `-Name` checks each alias explicitly.)  
**Path:** `Get-Help Get-Alias -Examples` → `Get-Alias ?` (wildcard matched all 1-char aliases including `?` and `%`) → `Get-Alias -Name '?'` → `Get-Alias -Name '%'` → `Get-Alias -Name 'sort'`

## Q6
**Answer:** Cmdlet `Get-Content` with the `-Tail` parameter (e.g., `Get-Content <path> -Tail 10`).  
**Path:** `Get-Command *content*` → `Get-Help Get-Content -Examples` → `Get-Help Get-Content -Parameter Tail`

## Q7
**Answer:** Topic `about_Comparison_Operators`; the case-sensitive equality operator is `-ceq`.  
**Path:** `Get-Help about_*comparison*` → `Get-Help about_Comparison_Operators` → `Get-Help about_Comparison_Operators | Select-String "ceq"`

## Q8
**Answer:** `WorkingSet64` holds the physical memory (working set) in bytes used by the process (also accessible via the `WS` alias property; `PrivateMemorySize64` and `PagedMemorySize64` hold private/paged memory). Found by piping `Get-Process` into `Get-Member`.  
**Path:** `Get-Help Get-Member -Examples` → `Get-Process | Get-Member -MemberType Property` → `Get-Process | Get-Member *memory*, *working*, WS` → `Get-Help Get-Process -Full`

## Q9
**Answer:** `Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 5 -Property Name, CPU`  
**Path:** `Get-Process | Get-Member *CPU*, *Name*` → `Get-Help Sort-Object -Examples` → `Get-Help Sort-Object -Parameter Descending` → `Get-Command *select*` → `Get-Help Select-Object -Examples`

## Q10
**Answer:** `Test-Connection` with the `-TcpPort` parameter in PowerShell 7 (on Windows, `Test-NetConnection` with the `-Port` parameter also checks TCP ports).  
**Path:** `Get-Command -Verb Test` → `Get-Help Test-Connection -Parameter *port*` → `Get-Help Test-Connection -Parameter TcpPort` → `Get-Help Test-NetConnection -Parameter Port`

## Q11
**Answer:** Cmdlet `Import-Csv` with the `-Delimiter` parameter (e.g., `Import-Csv data.csv -Delimiter ';'`).  
**Path:** `Get-Command *csv*` → `Get-Help Import-Csv -Examples` → `Get-Help Import-Csv -Parameter Delimiter`

## Q12
**Answer:** The scopes are explained in `about_Execution_Policies`. On my machine (`Get-ExecutionPolicy -List`):

- `MachinePolicy`: Undefined
- `UserPolicy`: Undefined
- `Process`: Undefined
- `CurrentUser`: Undefined
- `LocalMachine`: RemoteSigned

**Path:** `Get-Command *ExecutionPolicy*` → `Get-Help Get-ExecutionPolicy -Examples` → `Get-ExecutionPolicy -List` → `Get-Help about_*Execution*` → `Get-Help about_Execution_Policies`

## Q13
**Answer:** Cmdlet `Get-WinEvent` with `-LogName System -MaxEvents 20` (`Get-WinEvent -LogName System -MaxEvents 20`).  
**Path:** `Get-Command *Event*` → `Get-Help Get-WinEvent -Examples` → `Get-Help Get-WinEvent -Parameter LogName` → `Get-Help Get-WinEvent -Parameter MaxEvents`

## Q14
**Answer:** It returns a `System.DateTime` object, and the `AddDays` method gives the date 30 days from now (e.g., `(Get-Date).AddDays(30)`).  
**Path:** `Get-Help Get-Date -Examples` → `Get-Date | Get-Member` → `Get-Date | Get-Member -MemberType Method Add*`

## Q15
**Answer:** The `-WhatIf` parameter (a risk-mitigation common parameter), documented in `about_CommonParameters`.  
**Path:** `Get-Help about_*Common*` → `Get-Help about_CommonParameters` → `Get-Help Stop-Service -Parameter WhatIf`

---

## Step 3 — Three questions in CMD

### Q3 (subfolders and depth)
**CMD command:** `dir /s`  
**Path:** `help` → `dir /?` (found `/S` — "Displays files in specified directory and all subdirectories")  
**Equivalent for depth?** I could not find one in `dir /?` — none of the switches on that help screen mentions depth or accepts a subdirectory level limit, though from `dir /?` alone I cannot prove no external tool or script workaround exists in CMD.

### Q4 (hidden files only)
**CMD command:** `dir /a:h-d`  
**Path:** `help` → `dir /?` (checked `/A[[:]attributes]`: `H` selects hidden items, `-D` excludes directories)

### Q6 (last lines of a file)
**CMD command:** I could not find a single-switch `-Tail` equivalent in these three help screens (`type /?`, `more /?`, `find /?`), but a working two-step workaround can be built from them:
1. `find /c /v "" evidence\cmd-equivalents.txt` — counts total lines in the file (`N`).
2. `more +<N-10> evidence\cmd-equivalents.txt` — skips the first `N - 10` lines and prints the last 10 lines.

**Path:** `help` → `type /?` (prints a file with no switches) → `more /?` (found `+n` to start displaying at line `n`) → `find /?` (found `/C` and `/V` to count all lines, then tested the two-step combination on `evidence\cmd-equivalents.txt`)

Evidence: [evidence/cmd-equivalents.txt](evidence/cmd-equivalents.txt) — CMD help output used for Q3, Q4, Q6.

## What did not work the first time
- **Q2:** In the `SYNTAX` block of `Get-Help Get-Command`, I saw `[-Noun <System.String[]>]` and ran `Get-Help Get-Command -Parameter System.String`, which returned an error saying no parameter matched `System.String`. It turned out that `<System.String[]>` is the argument's data type rather than the parameter's name, so I ran `Get-Help Get-Command -Parameter Noun` instead and got the right description.
- **Q4:** I first checked `Get-Help Get-ChildItem -Parameter Force` thinking `-Force` would show hidden files. Reading the help output revealed that `-Force` lists hidden items *together with* normal visible items rather than hidden files exclusively, so I ran `Get-Help Get-ChildItem -Parameter *` to inspect all parameters and found `-Hidden` and `-File`.

## Closing paragraph
CMD was harder to get answers out of than PowerShell, and the exact moment it got hard was on Q3 and Q6 when a capability was missing from the obvious command's help screen. In PowerShell, `Get-Help Get-ChildItem -Examples` and `-Parameter` explained `-Recurse`, `-Depth`, `-Hidden`, and `-File` in full sentences with examples. In CMD, `dir /?` is a single screen of terse one-letter switches with no examples: for Q4 I had to combine attribute codes into `dir /a:h-d` (`H` selects hidden items, `-D` excludes directories), and for Q3 nothing in `dir /?` mentioned depth, so reading the help alone could not even prove whether another CMD mechanism existed. On Q6, `Get-Command *content*` and `Get-Help Get-Content -Parameter Tail` led straight to `-Tail 10` in PowerShell, whereas in CMD I could not find a tail flag across `type /?`, `more /?`, and `find /?`, and instead had to piece together a manual two-step workaround (`find /c /v ""` to count total lines, followed by `more +n` to skip from the top).
