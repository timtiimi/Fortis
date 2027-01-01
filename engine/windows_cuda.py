"""Locate pip-installed CUDA libraries without changing the system PATH."""
import os
import sys
from pathlib import Path


def configure_cuda_path() -> None:
    if sys.platform != "win32":
        return
    dll_dir = Path(sys.prefix) / "Lib/site-packages/nvidia/cu13/bin/x86_64"
    path = os.environ.get("PATH", "")
    # llama-cpp-python loads its DLLs using the Windows PATH search order.
    if dll_dir.is_dir() and str(dll_dir) not in path.split(os.pathsep):
        os.environ["PATH"] = str(dll_dir) + os.pathsep + path


if __name__ == "__main__":
    configure_cuda_path()
    import llama_cpp

    llama_cpp.llama_backend_init()
    sys.exit(0 if llama_cpp.llama_supports_gpu_offload() else 1)
