# Troubleshooting Log

## 30 Dec 2026: Setup
- Python was missing: installed 3.12.10
- setup.ps1 aborted on a pip uninstall warning (PowerShell 5.1)
- Fix: wrapped the uninstall calls in Invoke-Native (commit 202a060)

## 31 Dec 2026: Testing
- Via setup.ps1: 229 passed, 10 failed (cause not yet known)
- Full suite run directly: 239 passed

## 1 Jan 2027: First launch and model setup
### Completed
- Deployed and launched the Fortis web app at 127.0.0.1:8757
- Seeded the framework corpus and downloaded the bge-small embedding model

### Issues diagnosed
- Model picker shows only "Downloading..." with no progress indicator
- It allows parallel downloads; real progress appears only in the terminal
- Engine installed as CPU-only after the CUDA wheel failed

### Action taken
- Stopped the parallel downloads and cleared partial files to recover disk space

### Next steps
- Download Qwen3.5 4B, run a baseline security review, investigate GPU support