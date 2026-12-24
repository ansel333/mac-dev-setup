#!/usr/bin/env bash
set -euo pipefail

echo "==> [1/6] Running privilege and architecture guardrail checks..."
if [ "$(id -u)" -eq 0 ]; then
  echo "Error: Running as root/sudo is strictly prohibited." >&2
  exit 1
fi

ARCH=$(uname -m)
echo "System architecture detected: ${ARCH}"

echo "==> [2/6] Ensuring core directories exist..."
mkdir -p ~/.config/mise ~/.local/bin ~/Applications ~/.copilot/skills

echo "==> [3/6] Applying mise configuration and installing tools..."
if command -v mise >/dev/null 2>&1; then
  cat <<'EOF' > ~/.config/mise/config.toml
[tools]
"aqua:martinvonz/jj" = "latest"
"aqua:Wilfred/difftastic" = "latest"
"aqua:ast-grep/ast-grep" = "latest"
"aqua:casey/just" = "latest"
"aqua:Orange-OpenSource/hurl" = "latest"
"aqua:sharkdp/bat" = "latest"
"aqua:eza-community/eza" = "latest"

[settings]
legacy_version_file = false
experimental = true
jobs = 4
EOF
  mise install -y
else
  echo "Warning: mise not found in PATH. Install mise first (https://mise.jdx.dev)." >&2
fi

echo "==> [4/6] Configuring Jujutsu and Git semantic diff..."
if [ -d ".git" ] && [ ! -d ".jj" ]; then
  jj git init --colocate
  echo "/.jj/" >> .git/info/exclude
  echo "Jujutsu co-located repository initialized."
fi
git config --global alias.dft '-c diff.external=difft diff'

echo "==> [5/6] Linking Copilot skills..."
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -d "${REPO_ROOT}/skills/bunx-utilities" ]; then
  ln -sfn "${REPO_ROOT}/skills/bunx-utilities" ~/.copilot/skills/bunx-utilities
  echo "Skills successfully linked to ~/.copilot/skills/bunx-utilities"
fi

echo "==> [6/6] Probing local stdio MCP..."
if command -v bun >/dev/null 2>&1; then
  PROBE_RESP=$(printf '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}\n' | bun run "${REPO_ROOT}/mcp/probe-stdio.ts" | jq -r '.result.serverInfo.name')
  if [ "${PROBE_RESP}" = "probe-stdio" ]; then
    echo "MCP stdio probe PASSED."
  else
    echo "Warning: MCP probe output unexpected: ${PROBE_RESP}" >&2
  fi
else
  echo "Skipping MCP probe: Bun runtime is not installed."
fi

echo "=========================================================="
echo " Bootstrap Complete: Environment is ready for Agent execution."
echo "=========================================================="
