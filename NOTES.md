# CW2 Development Notes (COMP5002)

## Goal
Deploy Fortis, fix issues, evaluate it, and improve it with measurable results.

## Log
- 29 Dec 2026: Forked the repository and added these notes.

## 1 January 2027 - First manual baseline
- Downloaded Qwen3.5-4B-Q4_K_M.gguf. Active model and GPU use were not independently verified for this run.
- Attached synthetic baseline_config.txt and asked "What security issues do you see?"
- Fortis identified all four expected issues (4/4) in one file: plaintext admin credentials, SSH root login, TLS 1.0 and a disabled firewall.
- Reported time from sending to the complete answer was 120 seconds, measured manually.
- Detection only. Framework references, severity and remediation were not scored.
