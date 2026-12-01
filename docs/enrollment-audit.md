# Auditing Intune enrollment

Three questions come up constantly when you roll Intune out across a fleet:

1. Is *this* machine Entra-joined and MDM-enrolled?
2. Which machines that are *supposed* to be managed aren't enrolled yet?
3. Is a given machine *ready* to enroll?

The three scripts here answer exactly those, read-only, with no organization
names baked in — you pass the group and point at your own enrolled-device
export.

## Per-machine state — `Get-EnrollmentState.ps1`

Parses `dsregcmd /status` and the `HKLM:\SOFTWARE\Microsoft\Enrollments` hive
and returns one object: join state, whether an MDM enrollment exists, its
discovery URL, and the enrollment GUID. Run it locally, or fan it out to
machines you administer with `Invoke-Command -ComputerName`.

```powershell
.\Get-EnrollmentState.ps1
```

`dsregcmd`'s user-state fields are only populated when it runs as the logged-on
user, so run it in the user's context for those.

## The gap — `Get-EnrollmentGap.ps1`

Compares the computer members of an AD group against a list of enrolled devices
and flags the ones that are missing. It does **not** talk to Intune itself;
export the enrolled devices however you like (the Intune portal or Microsoft
Graph, e.g. `Get-MgDeviceManagementManagedDevice`) into a text or CSV file,
then:

```powershell
.\Get-EnrollmentGap.ps1 -GroupName 'Managed Workstations' -EnrolledPath .\enrolled.txt |
    Where-Object { -not $_.Enrolled }
```

Keeping the export separate means the script carries no names and the list you
feed it never has to be committed (`.gitignore` excludes it).

## Readiness — `Test-PilotReadiness.ps1`

Checks OS edition and build, TPM 2.0 presence and readiness, and Entra join
state, then returns an overall `Ready` flag so you can pilot on green devices
before widening the ring.

```powershell
.\Test-PilotReadiness.ps1 -MinBuild 22631   # require Windows 11 23H2+
```

## Requirements

- `Get-EnrollmentGap.ps1` needs the **ActiveDirectory** module (RSAT).
- The enrolled-device export is yours to produce; the Microsoft Graph
  PowerShell SDK (`Microsoft.Graph.DeviceManagement`) is the usual source.
- All three scripts are read-only. Run them with the least privilege that lets
  the query succeed.
