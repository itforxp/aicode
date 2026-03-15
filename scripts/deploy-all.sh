#!/usr/bin/env bash
# Deploy full aicode stack to k3s: create OpenViking config secret from .env, then apply all manifests.
set -e

AICODE_ROOT="${AICODE_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$AICODE_ROOT"

if [[ ! -f .env ]]; then
  echo "Missing .env. Copy .env.example and set OPENROUTER_API_KEY."
  exit 1
fi

# Load .env and export OPENROUTER_API_KEY (no spaces around =)
set -a
source .env
set +a

if [[ -z "$OPENROUTER_API_KEY" ]]; then
  echo "OPENROUTER_API_KEY is not set in .env"
  exit 1
fi

# Generate ov.conf with key and create/update secret (so OpenViking has api_key in config)
echo "==> Creating openviking-config secret from .env..."
TMP_CONF=$(mktemp)
trap 'rm -f "$TMP_CONF"' EXIT
sed "s|OPENROUTER_API_KEY_PLACEHOLDER|$OPENROUTER_API_KEY|g" k8s/ov.conf.template > "$TMP_CONF"
kubectl create secret generic openviking-config \
  --from-file=ov.conf="$TMP_CONF" \
  -n aicode \
  --dry-run=client -o yaml | kubectl apply -f -

echo "==> Applying k8s manifests..."
kubectl apply -k k8s

echo "==> Restarting OpenViking to pick up config..."
kubectl -n aicode rollout restart deployment/openviking

echo ""
echo "Done. Check: kubectl -n aicode get pods"
echo "Port-forward OpenViking: kubectl port-forward -n aicode svc/openviking 1933:1933"
echo ""
