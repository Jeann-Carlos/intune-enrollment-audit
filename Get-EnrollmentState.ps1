<#
.SYNOPSIS
    Report the local machine's Entra ID join and MDM (Intune) enrollment state.
.DESCRIPTION
    Reads dsregcmd and the Enrollments registry hive and returns one object:
    whether the device is Entra joined / hybrid joined, whether an MDM
    enrollment exists, and the MDM's URLs. Read-only; no changes are made.
    Run as the logged-on user for dsregcmd's user-state fields.
.OUTPUTS
    PSCustomObject with AzureAdJoined, DomainJoined, EnterpriseJoined,
    MdmEnrolled, MdmUrl, EnrollmentId, DeviceId, TenantName.
.EXAMPLE
    .\Get-EnrollmentState.ps1
.EXAMPLE
    # audit several machines you administer
    'PC1','PC2' | ForEach-Object {
        Invoke-Command -ComputerName $_ -FilePath .\Get-EnrollmentState.ps1
    }
#>
[CmdletBinding()]
param()

# --- dsregcmd /status, parsed into a hashtable of "Key : Value" lines ---
$ds = @{}
foreach ($line in (& dsregcmd /status 2>$null)) {
    if ($line -match '^\s*([A-Za-z0-9 _-]+?)\s*:\s*(.+?)\s*$') {
        $ds[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}
$yes = { param($k) ($ds[$k] -eq 'YES') }

# --- Enrollments hive: find the MDM enrollment (has an enrollment GUID) ---
$mdm = $null
$base = 'HKLM:\SOFTWARE\Microsoft\Enrollments'
if (Test-Path $base) {
    $mdm = Get-ChildItem $base -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -match '^[0-9A-Fa-f-]{36}$' } |
        ForEach-Object { Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue } |
        Where-Object { $_.ProviderID -or $_.DiscoveryServiceFullURL -or $_.UPN } |
        Select-Object -First 1
}

[pscustomobject]@{
    ComputerName     = $env:COMPUTERNAME
    AzureAdJoined    = & $yes 'AzureAdJoined'
    DomainJoined     = & $yes 'DomainJoined'
    EnterpriseJoined = & $yes 'EnterpriseJoined'
    MdmEnrolled      = [bool]$mdm
    MdmUrl           = if ($mdm) { $mdm.DiscoveryServiceFullURL } else { $null }
    EnrollmentId     = if ($mdm) { $mdm.PSChildName } else { $null }
    DeviceId         = $ds['DeviceId']
    TenantName       = $ds['TenantName']
}
