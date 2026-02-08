# cleanup-portforward scripts 🔧

Small utilities to detect and clean stale `kubectl port-forward` processes bound to a local port.

PowerShell (Windows):

```powershell
# Dry run - show what will be removed
.
./cleanup-portforward.ps1 -DryRun

# Force remove without prompt on default port 8080
.
./cleanup-portforward.ps1 -Force

# Check a different port
.
./cleanup-portforward.ps1 -Port 18080
```

Bash (Linux/macOS):

```bash
# Default port 8080
./cleanup-portforward.sh

# Use different port
./cleanup-portforward.sh 18080
```

Notes:
- PowerShell script uses `Get-NetTCPConnection` and inspects the command line to avoid killing non-kubectl listeners.
- Bash script prefers `lsof`, otherwise falls back to `ss` + `ps`.
- You can add the PowerShell script to your PowerShell profile as a function or alias for convenience.
