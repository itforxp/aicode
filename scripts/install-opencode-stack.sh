#!/usr/bin/env bash
# Install OpenCode + Oh-My-OpenCode + opencode-mem and connect to aicode stack (e.g. OpenViking in k3s).
set -e

OPENCODE_CONFIG_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
OPENVIKING_URL="${OPENVIKING_URL:-http://localhost:1933}"   # override to http://openviking.aicode.svc:1933 or port-forward URL

echo "==> OpenCode stack installer (OpenCode + Oh-My-OpenCode + opencode-mem)"
echo "    OPENCODE_CONFIG_DIR=$OPENCODE_CONFIG_DIR"
echo "    OPENVIKING_URL=$OPENVIKING_URL"

# 1) OpenCode
if ! command -v opencode &>/dev/null; then
  echo "==> Installing OpenCode..."
  curl -fsSL https://opencode.ai/install | bash
  export PATH="$HOME/.local/bin:$PATH"
else
  echo "==> OpenCode already installed: $(opencode --version 2>/dev/null || true)"
fi

# 2) Oh-My-OpenCode
if ! npm list -g oh-my-opencode &>/dev/null 2>/dev/null; then
  echo "==> Installing Oh-My-OpenCode..."
  if command -v bunx &>/dev/null; then
    bunx oh-my-opencode install
  else
    npm install -g oh-my-opencode
  fi
else
  echo "==> Oh-My-OpenCode already installed"
fi

# 3) Ensure global OpenCode config dir exists
mkdir -p "$OPENCODE_CONFIG_DIR"

# 4) OpenCode main config: plugins (Oh-My-OpenCode + opencode-mem)
OPENCODE_JSON="$OPENCODE_CONFIG_DIR/opencode.json"
if [[ ! -f "$OPENCODE_JSON" ]]; then
  echo "==> Creating $OPENCODE_JSON with plugins..."
  cat > "$OPENCODE_JSON" << EOF
{
  "plugin": ["oh-my-opencode", "opencode-mem"]
}
EOF
else
  echo "==> Found existing $OPENCODE_JSON"
  echo "    Ensure it includes: \"plugin\": [\"oh-my-opencode\", \"opencode-mem\"]"
fi

# 5) Add OpenViking as remote MCP in opencode.json (semantic search / memory)
if [[ -n "$OPENVIKING_URL" ]] && [[ -f "$OPENCODE_JSON" ]]; then
  echo "==> Add OpenViking MCP manually to $OPENCODE_JSON:"
  echo "    \"mcp\": { \"openviking\": { \"type\": \"remote\", \"url\": \"$OPENVIKING_URL/mcp\", \"enabled\": true } }"
fi

echo ""
echo "==> Done. Next steps:"
echo "    1. Set API keys (e.g. OPENAI_API_KEY, ANTHROPIC_API_KEY) and run: opencode init"
echo "    2. Optional: configure opencode-mem at $OPENCODE_CONFIG_DIR/opencode-mem.jsonc"
echo "    3. If OpenViking runs in k3s, port-forward and set OPENVIKING_URL:"
echo "       kubectl port-forward -n aicode svc/openviking 1933:1933"
echo "       export OPENVIKING_URL=http://localhost:1933"
echo "    4. Run: opencode"
echo ""
