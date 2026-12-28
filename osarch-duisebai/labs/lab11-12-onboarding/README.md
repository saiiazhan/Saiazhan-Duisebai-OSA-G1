# Labs 11 + 12 — Onboarding

## How to run it

From the lab folder, open a terminal in `scripts`. Use Ubuntu with sudo or 64-bit Windows PowerShell as Administrator for account creation. Take VM snapshots first. Enter the temporary password only at the secure prompt.

| Operation | Ubuntu | Windows |
|---|---|---|
| Menu | `./tool.sh` | `.\tool.ps1` |
| Help | `./tool.sh -h` | `Get-Help .\tool.ps1 -Examples` |
| Disk | `./tool.sh disk` | `.\tool.ps1 -Action Disk` |
| Sessions | `./tool.sh users` | `.\tool.ps1 -Action Users` |
| Account | `./tool.sh check dabenova` | `.\tool.ps1 -Action Check -UserName dabenova` |
| Create | `sudo ./tool.sh newuser dabenova` | `.\tool.ps1 -Action NewUser -UserName dabenova` |

Run Check, NewUser, Check and NewUser in order. Exit 2 indicates invalid input. Exit 3 means the account already exists and no changes were made.

## End state

| Item | Linux | Windows | Why |
|---|---|---|---|
| Account | dabenova | dabenova | A personal login identifies the employee who made a change. |
| Groups | dabenova + staff | Users + staff | The personal group isolates Linux files. Users allows standard Windows tasks. Staff lets both systems assign access to shared employee files. |
| Administrator rights | No sudo membership | No Administrators membership | Routine office work requires no system changes. |
| Home | /home/dabenova, mode 750 | Profile created on first logon | The owner can edit files, the private group can read and enter, and other users cannot browse the Linux home. Windows creates the profile at sign-in. |
| Password | Temporary, change at first login | Temporary, change at first login | The employee replaces the password known to the administrator. |

## Which shell was easier

- Disk — Bash takes less work because df -h includes units and percentages in one command.
- Users — Bash who runs directly. PowerShell has to check the exit code of the external quser command.
- Check — Bash id prints group membership on one line. In Windows the membership fields appear near the end of net user.
- NewUser — PowerShell makes it easy to pass a secure password directly to New-LocalUser. Bash needs a separate passwd step after useradd.

## What did not work the first time

The first invalid-action test in PowerShell produced a type error because the catch block named an unavailable exception class. Catching ParameterBindingException instead let the tool print one useful line and return exit code 2.
