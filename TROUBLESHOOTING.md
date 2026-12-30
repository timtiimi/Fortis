# Troubleshooting Log

## 30 Dec 2026: Setup
- Python was missing: installed 3.12.10
- setup.ps1 aborted on a pip uninstall warning (PowerShell 5.1)
- Fix: wrapped the uninstall calls in Invoke-Native (commit 202a060)

## 31 Dec 2026: Testing
- Via setup.ps1: 229 passed, 10 failed (cause not yet known)
- Full suite run directly: 239 passed
