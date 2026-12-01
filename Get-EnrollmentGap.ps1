<#
.SYNOPSIS
    Compare the members of an AD group against a list of enrolled devices and
    report who is missing.
.DESCRIPTION
    Answers "which machines that should be managed are not enrolled yet?"
    without hard-coding any names. You supply the group and a source of truth
    for enrolled devices: either a text/CSV file of device names (-EnrolledPath)
    or your own command that returns them. Requires the ActiveDirectory module
    (RSAT) for -GroupName. Read-only.
.PARAMETER GroupName
    AD group whose computer members should be managed. Required.
.PARAMETER EnrolledPath
    Path to a file listing enrolled device names, one per line (CSV with a
    'DeviceName' column also works). Export this from Intune or Graph yourself.
.OUTPUTS
    One object per group member with an Enrolled flag.
.EXAMPLE
    # export enrolled devices however you like, then:
    .\Get-EnrollmentGap.ps1 -GroupName 'Managed Workstations' -EnrolledPath .\enrolled.txt |
        Where-Object { -not $_.Enrolled }
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$GroupName,
    [Parameter(Mandatory)][string]$EnrolledPath
)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory -ErrorAction Stop

if (-not (Test-Path $EnrolledPath)) { throw "Enrolled list not found: $EnrolledPath" }
$raw = Get-Content $EnrolledPath
$enrolled = if ($raw[0] -match ',|DeviceName') {
    (Import-Csv $EnrolledPath).DeviceName
} else { $raw }
$enrolledSet = [System.Collections.Generic.HashSet[string]]::new(
    [string[]]$enrolled, [System.StringComparer]::OrdinalIgnoreCase)

Get-ADGroupMember -Identity $GroupName |
    Where-Object objectClass -eq 'computer' |
    ForEach-Object {
        [pscustomobject]@{
            Name     = $_.Name
            Enrolled = $enrolledSet.Contains($_.Name)
        }
    } | Sort-Object Enrolled, Name
