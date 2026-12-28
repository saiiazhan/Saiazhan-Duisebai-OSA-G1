<#
.SYNOPSIS
Shows disk usage, sessions or an account, or creates a standard staff account.
.PARAMETER Action
Disk, Users, Check or NewUser. Omit all arguments for the menu.
.PARAMETER UserName
Local name required for Check and NewUser.
.EXAMPLE
.\tool.ps1 -Action Disk
.EXAMPLE
.\tool.ps1 -Action Check -UserName dabenova
.EXAMPLE
.\tool.ps1 -Action NewUser -UserName dabenova
#>
param([string]$Action, [string]$UserName)
$ErrorActionPreference = 'Stop'
function Fail([string]$Message, [int]$Code = 2) {
    Write-Output "tool.ps1: $Message"
    exit $Code
}
function Show-Disk { Get-PSDrive -PSProvider FileSystem }
function Show-Users {
    quser.exe
    if ($LASTEXITCODE -ne 0) { exit 1 }
}
function Show-Account {
    $info = net.exe user $UserName 2>&1
    if ($LASTEXITCODE -ne 0) { Fail "Cannot find local account '$UserName'." 1 }
    $info
}
function Add-Employee {
    if (Get-LocalUser -Name $UserName -ErrorAction SilentlyContinue) {
        Fail "Account '$UserName' already exists - nothing changed." 3
    }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Fail 'Run PowerShell as Administrator to create an account.' 1
    }
    $users = Get-LocalGroup -SID 'S-1-5-32-545'
    if (-not (Get-LocalGroup -Name staff -ErrorAction SilentlyContinue)) {
        New-LocalGroup -Name staff | Out-Null
    }
    $pw = Read-Host 'Temporary password' -AsSecureString
    try { $account = New-LocalUser -Name $UserName -Password $pw }
    finally { $pw.Dispose() }
    foreach ($group in @($users.Name, 'staff')) {
        if ((Get-LocalGroupMember -Group $group).SID -notcontains $account.SID) {
            Add-LocalGroupMember -Group $group -Member $account
        }
    }
    net.exe user $UserName /logonpasswordchg:yes
    if ($LASTEXITCODE -ne 0) { Fail 'Account created. Check the password change policy.' 1 }
    "Created $UserName. Change the password at first login."
}
# Validate inside the script so a bad action can return one line and exit 2.
function Invoke-Entry {
    param([ValidateSet('Disk','Users','Check','NewUser')][string]$Action)
    switch ($Action) {
        Disk    { Show-Disk }
        Users   { Show-Users }
        Check   { Show-Account }
        NewUser { Add-Employee }
    }
}
if ($args.Count) { Fail 'Use -Action Disk, Users, Check or NewUser and optionally -UserName.' }
if ($PSBoundParameters.Count -eq 0) {
    '1 Disk usage | 2 Logged-on users | 3 Check account | 4 New user'
    $Action = Read-Host 'Choice'
    if ($Action -match '^[1-4]$') {
        $Action = @('Disk','Users','Check','NewUser')[([int]$Action - 1)]
    }
    if ($Action -in 'Check','NewUser') { $UserName = Read-Host 'User name' }
}
if ($Action -in 'Check','NewUser') {
    if (!$UserName) { Fail 'Give a user name, e.g. -UserName dabenova.' }
    if (-not ($UserName -cmatch '^[a-z][a-z0-9]{2,15}$') -or $UserName.Contains("`n")) {
        Fail 'Use 3-16 lowercase letters or digits starting with a letter.'
    }
} elseif ($UserName) { Fail 'Use -UserName only with Check or NewUser.' }
try { Invoke-Entry -Action $Action }
catch [System.Management.Automation.ParameterBindingException] {
    Fail 'Choose -Action Disk, Users, Check or NewUser.'
}
catch { Fail ($_.Exception.Message -replace '[\r\n]+',' ') 1 }
exit 0
