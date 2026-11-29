#!/usr/bin/env bash
set -euo pipefail

failed=0
for tool in bash git docker nvidia-smi; do
    if command -v "$tool" >/dev/null 2>&1; then
        printf 'OK: %s is installed\n' "$tool"
    else
        printf 'MISSING: %s\n' "$tool" >&2
        failed=1
    fi
done

if command -v docker >/dev/null 2>&1; then
    if runtimes="$(docker info --format '{{json .Runtimes}}')"; then
        echo "OK: Docker daemon is accessible"
        if [[ "$runtimes" == *'"nvidia"'* ]]; then
            echo "OK: NVIDIA Container Toolkit runtime is registered with Docker"
        else
            echo "MISSING: Docker's NVIDIA runtime. Install/configure NVIDIA Container Toolkit and restart Docker." >&2
            failed=1
        fi
    else
        echo "FAILED: Cannot access Docker. Start the daemon and check your Docker permissions." >&2
        failed=1
    fi
fi

if command -v nvidia-smi >/dev/null 2>&1; then
    if nvidia-smi --query-gpu=name,driver_version --format=csv,noheader; then
        echo "OK: NVIDIA driver can access the GPU"
    else
        echo "FAILED: NVIDIA driver cannot access the GPU." >&2
        failed=1
    fi
fi

if (( failed )); then
    echo "Host checks failed. Fix the issues above before opening the Dev Container." >&2
    exit 1
fi

echo "Host checks passed. Verify CUDA/PyTorch compatibility with the toy example inside the container."
