#!/usr/bin/env bash
# Install Ralphy (Ralph Wiggum loop) and wire to OpenCode.
# Ralphy runs OpenCode in a loop: run agent -> check completion -> repeat until done.
set -e

echo "==> Ralphy (Ralph Wiggum loop) installer"

# Option A: Ralph (TypeScript) - OpenCode adapter
RALPH_REPO="${RALPH_REPO:-wiggumdev/ralph}"
if command -v npm &>/dev/null; then
  if ! command -v ralph &>/dev/null; then
    echo "==> Installing ralph (wiggumdev/ralph) via npm..."
    npm install -g ralph-wiggum 2>/dev/null || npm install -g git+https://github.com/${RALPH_REPO}.git 2>/dev/null || true
  fi
  if command -v ralph &>/dev/null; then
    echo "    ralph CLI: $(which ralph)"
  fi
fi

# Option B: Ralphy Go port (zero-dep, fast)
if command -v go &>/dev/null; then
  if ! command -v ralphy &>/dev/null; then
    echo "==> Installing Ralphy (Go)..."
    go install github.com/wltechblog/ralphy@latest 2>/dev/null || true
  fi
  if command -v ralphy &>/dev/null; then
    echo "    ralphy CLI: $(which ralphy)"
  fi
fi

# Option C: Super Ralphy (enhanced with sub-agents, skills, browser automation)
echo "==> For Super Ralphy (sashabogi/super-ralphy): clone and install from repo"
echo "    git clone https://github.com/sashabogi/super-ralphy.git && cd super-ralphy && npm install"

echo ""
echo "==> Ensure OpenCode is installed and configured (run scripts/install-opencode-stack.sh first)."
echo "    Ralph/Ralphy use OpenCode as the underlying agent; set OPENCODE or use default 'opencode'."
echo "    Example: ralph run 'Implement feature X'  # or ralphy equivalent"
echo ""
