#!/usr/bin/env bash
# Run on the Docker host before creating the dev container.
set -euo pipefail
agent_dir="$HOME/.ssh/dldevtemplate-agent"
mkdir -p "$agent_dir"
chmod 700 "$agent_dir"
export SSH_AUTH_SOCK="$agent_dir/agent.sock"
agent_status=0
ssh-add -l >/dev/null 2>&1 || agent_status=$?
if [ "$agent_status" -eq 2 ]; then
    rm -f "$SSH_AUTH_SOCK"
    eval "$(ssh-agent -a "$SSH_AUTH_SOCK" -s)" >/dev/null
fi
if ! ssh-add -l >/dev/null 2>&1; then
    ssh-add "${DLDEV_SSH_KEY:-$HOME/.ssh/id_ed25519}" || {
        echo 'Load your host key by running bash scripts/prepare_ssh_agent.sh in a host terminal, then reopen the container.' >&2
        exit 1
    }
fi
