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
- Model picker shows only "Downloading" with no progress indicator
- It allows parallel downloads; real progress appears only in the terminal
- Engine installed as CPU-only after the CUDA wheel failed

### Action taken
- Stopped the parallel downloads and cleared partial files to recover disk space

### Follow-up
- Downloaded Qwen3.5 4B and completed the manual baseline recorded in NOTES.md.

## Windows CUDA verification (1 January 2027)

- The original llama-cpp-python 0.3.38 imported but reported no GPU offload support. Setup previously treated import success as sufficient to write the CUDA marker.
- Tested 0.3.37 from the cu130 index separately. Windows could not load llama.dll until NVIDIA dependencies and a process-local DLL path were configured. Qwen3.5 4B then offloaded 33/33 layers.
- Codex assisted with diagnosis, setup changes and verification. The new setup checks GPU support before marking CUDA ready. The original installation failure was not reproduced.
- In the Fortis virtual environment, the engine answered a short capital-of-France prompt with PARIS and reported full offload on the RTX 5050. This was a smoke test. The security prompt has not been timed again.
- Initial sandbox checks stalled and were stopped. With normal Windows access, direct pytest passed 239 tests in 16.12 s. Running powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 -NoLaunch passed 239 tests in 19.01 s. Both runs had two warnings. The earlier ten report failures remain unexplained.
- CPU-only hardware was not tested. Use -EngineOnly to skip tests and app launch when troubleshooting installation.
