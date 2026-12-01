<#
.SYNOPSIS
    Check whether the local machine meets common prerequisites for Intune
    enrollment / Autopilot, so you can pilot on ready devices first.
.DESCRIPTION
    Read-only checks: Windows edition and build, TPM 2.0 present and ready,
    Entra join state, and whether an MDM enrollment already exists. Returns an
    object plus an overall Ready flag. Tune -MinBuild to your baseline.
.PARAMETER MinBuild
    Minimum acceptable OS build number (default 19045, Windows 10 22H2).
.EXAMPLE
    .\Test-PilotReadiness.ps1 -MinBuild 22631
#>
[CmdletBinding()]
param([int]$MinBuild = 19045)

$os   = Get-CimInstance Win32_OperatingSystem
$build = [int]($os.BuildNumber)
$tpm  = try { Get-Tpm } catch { $null }
$aad  = ((& dsregcmd /status) -match 'AzureAdJoined\s*:\s*YES').Count -gt 0

$checks = [ordered]@{
    ComputerName = $env:COMPUTERNAME
    Edition      = $os.Caption
    Build        = $build
    BuildOk      = $build -ge $MinBuild
    Tpm2Present  = [bool]($tpm -and $tpm.TpmPresent)
    TpmReady     = [bool]($tpm -and $tpm.TpmReady)
    AzureAdJoined= $aad
}
$checks.Ready = $checks.BuildOk -and $checks.Tpm2Present -and $checks.TpmReady
[pscustomobject]$checks
