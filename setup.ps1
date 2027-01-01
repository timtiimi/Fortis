# Fortis Desktop setup script (Windows)
# Usage:  right-click -> Run with PowerShell, or:  powershell -ExecutionPolicy Bypass -File setup.ps1
param([switch]$EngineOnly, [switch]$NoLaunch)
$ErrorActionPreference = "Stop"

function Invoke-Native {
    param([scriptblock]$Command)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try { & $Command } finally { $ErrorActionPreference = $prev }
}

Write-Host ""
Write-Host "  Fortis - Cybersecurity Advisor : setup" -ForegroundColor Cyan
Write-Host "  ----------------------------------------" -ForegroundColor DarkGray

# 1. Python check
$py = $null
foreach ($c in @("python", "py")) {
    try {
        $v = & $c --version 2>$null
        if ($v -match "Python 3\.(1[0-4]|[0-9])") { $py = $c; break }
    } catch {}
}
if (-not $py) {
    Write-Host ""
    Write-Host "  [X] Python 3.10+ not found." -ForegroundColor Red
    Write-Host "      Install it from https://www.python.org/downloads/" -ForegroundColor Yellow
    Write-Host "      IMPORTANT: tick 'Add python.exe to PATH' in the installer." -ForegroundColor Yellow
    Read-Host "  Press Enter to exit"
    exit 1
}
Write-Host "  [ok] $(& $py --version)"

# 2. venv
Set-Location $PSScriptRoot
if (-not (Test-Path ".venv\Scripts\python.exe")) {
    Write-Host "  [..] Creating virtual environment (one-time)..."
    & $py -m venv .venv
    if ($LASTEXITCODE -ne 0) { Write-Host "  [X] venv creation failed" -ForegroundColor Red; Read-Host "  Press Enter to exit"; exit 1 }
} else {
    Write-Host "  [ok] Virtual environment exists"
}
$venvPy = ".\.venv\Scripts\python.exe"

# 3. dependencies (skipped when already present)
$probe = Invoke-Native { & $venvPy -c "import fastapi, chromadb, fitz, docx, pptx, openpyxl, reportlab, huggingface_hub, uvicorn, multipart, rank_bm25, matplotlib, webview, pytest" 2>$null }
if ($LASTEXITCODE -ne 0) {
    Write-Host "  [..] Installing dependencies (first run only, ~5 min)..."
    & $venvPy -m pip install --disable-pip-version-check -r requirements-dev.txt
    if ($LASTEXITCODE -ne 0) { Write-Host "  [X] Dependency install failed - check internet connection" -ForegroundColor Red; Read-Host "  Press Enter to exit"; exit 1 }
    Write-Host "  [ok] Dependencies installed"
} else {
    Write-Host "  [ok] Dependencies present"
}

# 4. Verify existing installations too: a CPU wheel can import successfully.
$marker = Join-Path $PSScriptRoot ".llama-cuda-ok"
function Test-LlamaImport {
    Invoke-Native { & $venvPy -c "from engine.windows_cuda import configure_cuda_path; configure_cuda_path(); import llama_cpp" 2>$null } | Out-Null
    return ($LASTEXITCODE -eq 0)
}

function Test-LlamaGpu {
    Invoke-Native { & $venvPy -m engine.windows_cuda 2>$null } | Out-Null
    return ($LASTEXITCODE -eq 0)
}

$gpuReady = $false
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    $devices = Invoke-Native { & nvidia-smi -L 2>$null }
    if ($LASTEXITCODE -eq 0 -and $devices -match 'GPU \d+:') {
        $gpuReady = Test-LlamaGpu
        if (-not $gpuReady) {
            Write-Host "  [..] Installing CUDA 13 libraries and llama.cpp..."
            # Resolve dependencies from PyPI, but only accept the engine from the CUDA index.
            Invoke-Native { & $venvPy -m pip install --disable-pip-version-check --only-binary :all: numpy diskcache jinja2 typing-extensions "nvidia-cublas>=13,<14" "nvidia-cuda-runtime>=13,<14" }
            if ($LASTEXITCODE -eq 0) {
                Invoke-Native { & $venvPy -m pip install --disable-pip-version-check --only-binary :all: --no-deps --force-reinstall --index-url https://abetlen.github.io/llama-cpp-python/whl/cu130 llama-cpp-python==0.3.37 }
                if ($LASTEXITCODE -eq 0) { $gpuReady = Test-LlamaGpu }
            }
            if (-not $gpuReady) { Write-Warning "CUDA not verified. Falling back to CPU." }
        }
    }
}

if ($gpuReady) {
    New-Item -ItemType File -Path $marker -Force | Out-Null
    Write-Host "  [ok] GPU offload supported"
} else {
    if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker }
    $ok = Test-LlamaImport
    if ($ok) {
        Write-Host "  [ok] Using existing engine in CPU mode"
    } else {
        Write-Host "       Trying the prebuilt CPU wheel..."
        Invoke-Native { & $venvPy -m pip install --disable-pip-version-check --only-binary :all: --force-reinstall --no-deps llama-cpp-python --extra-index-url https://abetlen.github.io/llama-cpp-python/whl/cpu }
        if ($LASTEXITCODE -eq 0) {
            Invoke-Native { & $venvPy -m pip install --disable-pip-version-check llama-cpp-python }
            $ok = Test-LlamaImport
        }
    }
    if (-not $ok) {
        $hasMsvc = $false
        try {
            $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
            if (Test-Path $vswhere) {
                $vs = Invoke-Native { & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null }
                if ($vs) { $hasMsvc = $true }
            }
            if (-not $hasMsvc -and (Get-Command cl.exe -ErrorAction SilentlyContinue)) { $hasMsvc = $true }
        } catch {}
        if ($hasMsvc) {
            Write-Host "       No prebuilt wheel - compiling from source with the detected MSVC toolchain (needs CMake+nmake)..."
            & $venvPy -m pip install --disable-pip-version-check --quiet llama-cpp-python
            if ((Test-LlamaImport)) { $ok = $true }
        }
        if ($ok) {
            Write-Host "  [ok] Engine installed (CPU, built from source)"
        } else {
            Write-Host "  [X] No prebuilt llama-cpp-python wheel for $(& $py --version) on this system." -ForegroundColor Red
            Write-Host "      Options:" -ForegroundColor Yellow
            Write-Host "        1. Install Python 3.13 (has prebuilt wheels) and rerun setup." -ForegroundColor Yellow
            Write-Host "        2. Install Visual Studio Build Tools (Desktop development with C++) and rerun." -ForegroundColor Yellow
            Write-Host "        3. Use the community Windows wheel collection (cp314) from: llama-cpp-wheels on Hugging Face." -ForegroundColor Yellow
            Read-Host "  Press Enter to exit"
            exit 1
        }
    }
}
if ($EngineOnly) { return }
# 5. offline self-test (fast, no model download)
Write-Host "  [..] Running offline sanity tests..."
$env:EMBEDDING_BACKEND = "hash-stub"
Invoke-Native { & $venvPy -m pytest desktop\tests\ -q --no-header 2>&1 } | Select-Object -Last 15
if ($LASTEXITCODE -ne 0) {
    Write-Host "  [X] Self-test failed - see output above" -ForegroundColor Red
    Read-Host "  Press Enter to exit"
    exit 1
}
Remove-Item Env:EMBEDDING_BACKEND -ErrorAction SilentlyContinue
Write-Host "  [ok] Self-tests passed"
if ($NoLaunch) { return }

Write-Host ""
Write-Host "  Setup complete. Starting Fortis..." -ForegroundColor Green
Write-Host "  (First chat message downloads the AI model - about 3.4 GB, one time.)"
Write-Host ""
& $venvPy desktop\app.py
