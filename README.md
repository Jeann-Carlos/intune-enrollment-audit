# Intune Enrollment Audit

Three small, read-only PowerShell scripts for rolling out Microsoft Intune
across a Windows fleet: check a machine's enrollment state, find the gap
between who *should* be managed and who *is*, and test whether a machine is
ready to enroll.

Built from scratch and fully parameterized. No organization names, hosts, IPs,
tenant IDs, or credentials are embedded anywhere — you pass your own group name
and your own exported device list.

## Scripts

```
Get-EnrollmentState.ps1    Entra-join + MDM state for the local (or a remote) machine
Get-EnrollmentGap.ps1      AD group members vs. an enrolled-device list -> who's missing
Test-PilotReadiness.ps1    OS build / TPM 2.0 / join-state prerequisite check
docs/enrollment-audit.md   how each one works and how to feed it data
```

## Quick start

```powershell
# Is this machine enrolled?
.\Get-EnrollmentState.ps1

# Is this machine ready to enroll? (require Windows 11 23H2+)
.\Test-PilotReadiness.ps1 -MinBuild 22631

# Who in a group isn't enrolled? (export enrolled devices yourself first)
.\Get-EnrollmentGap.ps1 -GroupName 'Managed Workstations' -EnrolledPath .\enrolled.txt |
    Where-Object { -not $_.Enrolled }
```

See [docs/enrollment-audit.md](docs/enrollment-audit.md) for details, including
where the enrolled-device export comes from (the Intune portal or Microsoft
Graph).

## Requirements

- Windows PowerShell 5.1 or PowerShell 7.
- `Get-EnrollmentGap.ps1` needs the ActiveDirectory module (RSAT).
- Everything is read-only; run with least privilege.

## Keep real data out

The `.gitignore` excludes `*.csv`, `*.log`, and `enrolled.txt` on purpose. Your
exported device and user lists have real host and user names in them — keep
them out of the repo, and pass them in at runtime.

## License

Released under the MIT license. See [`LICENSE`](LICENSE).
