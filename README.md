# AICode Stack

OpenCode, Oh-My-OpenCode, opencode-mem, OpenViking, LangGraph, and Ralphy installed and connected. When possible, services run in **k3s** in the **aicode** namespace.

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│  Your machine (CLI / IDE)                                                │
│  ┌─────────────┐   ┌──────────────────┐   ┌─────────────────────────┐  │
│  │ Ralphy      │──▶│ OpenCode         │──▶│ Oh-My-OpenCode (agents)  │  │
│  │ (Ralph loop)│   │ (AI coding agent)│   │ opencode-mem (local mem) │  │
│  └─────────────┘   └────────┬─────────┘   └─────────────────────────┘  │
│                             │ MCP (remote)                              │
└─────────────────────────────┼───────────────────────────────────────────┘
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  k3s namespace: aicode                                                   │
│  ┌─────────────┐   ┌─────────────┐   ┌─────────────────────────────┐  │
│  │ OpenViking  │   │ Redis       │   │ PostgreSQL + LangGraph       │  │
│  │ :1933       │   │ :6379       │   │ (optional agent server)      │  │
│  │ memory/     │   │ (streaming) │   │                              │  │
│  │ vector/     │   └─────────────┘   └─────────────────────────────┘  │
│  │ semantic    │                                                       │
│  └─────────────┘                                                       │
└─────────────────────────────────────────────────────────────────────────┘
```

- **OpenCode**: CLI AI coding agent (75+ LLM providers).
- **Oh-My-OpenCode**: Multi-agent orchestration (Planner, Builder, Tester, Reviewer) and workflow hooks.
- **opencode-mem**: Persistent local memory (vector DB, user profile, web UI at :4747).
- **OpenViking**: Context DB in k3s — memory, semantic search, vector DB, skills; exposed via MCP to OpenCode.
- **LangGraph**: Multi-agent orchestration and durable execution (Redis + PostgreSQL in k3s; optional LangGraph server).
- **Ralphy**: Ralph Wiggum loop — runs OpenCode in a loop until task completion (fresh context each iteration).

## 1. Deploy to k3s (namespace `aicode`)

Prerequisites: k3s (or kubectl) and Docker (for pulling images).

```bash
# Create namespace and deploy OpenViking, Redis, PostgreSQL
kubectl apply -k /root/aicode/k8s

# Or apply step by step
kubectl apply -f /root/aicode/k8s/namespace.yaml
kubectl apply -f /root/aicode/k8s/openviking-configmap.yaml
kubectl apply -f /root/aicode/k8s/openviking-deployment.yaml
kubectl apply -f /root/aicode/k8s/redis.yaml
kubectl apply -f /root/aicode/k8s/postgres.yaml
```

Before applying:

1. **OpenViking API keys**: Edit `k8s/openviking-configmap.yaml` and set `embedding.dense.api_key` and `vlm.api_key`, **or** create a Secret from `k8s/openviking-secret.example.yaml`, fill in your OpenAI (or other provider) key, apply it, then in `openviking-deployment.yaml` uncomment the `valueFrom.secretKeyRef` env for the API key so the container uses the secret. Without valid keys, OpenViking pod may stay not Ready (embedding calls will 401).
2. **Optional**: Uncomment `langgraph-server.yaml` in `k8s/kustomization.yaml` if you want the LangGraph server (and ensure the image exists / you build with `langgraph build`).

Check pods:

```bash
kubectl -n aicode get pods
kubectl -n aicode get svc
```

Port-forward OpenViking to use from your machine:

```bash
kubectl port-forward -n aicode svc/openviking 1933:1933
export OPENVIKING_URL=http://localhost:1933
```

### Web UI access (big_test_vps, IP allowlist 162.19.136.91)

When deployed on **big_test_vps**, Traefik Ingress exposes OpenViking and restricts access to **162.19.136.91**:

- **OpenViking** (API + MCP): `http://162-19-136-91.nip.io/` (only from 162.19.136.91)

The host `162-19-136-91.nip.io` resolves to 162.19.136.91. If your VPS has a different IP, edit `k8s/ingress.yaml` and change the `host` to your VPS nip.io (e.g. `57-129-90-209.nip.io`). Redeploy with `./scripts/deploy-all.sh`.

## 2. Install OpenCode + Oh-My-OpenCode + opencode-mem (local)

Run on your machine (Linux/macOS):

```bash
cd /root/aicode
chmod +x scripts/*.sh
./scripts/install-opencode-stack.sh
```

Then:

1. Set API keys: `export OPENAI_API_KEY=...` (or `ANTHROPIC_API_KEY`, etc.) and run `opencode init`.
2. Copy and edit OpenCode config to enable OpenViking MCP:
   - Copy `config/opencode.json.example` to `~/.config/opencode/opencode.json`.
   - If OpenViking is port-forwarded: use `"url": "http://localhost:1933/mcp"` in the `mcp.openviking` entry.
3. Optional: copy `config/opencode-mem.jsonc.example` to `~/.config/opencode/opencode-mem.jsonc` and set `memoryApiKey` (e.g. `env://OPENAI_API_KEY`).

## 3. Install Ralphy (Ralph Wiggum loop)

```bash
./scripts/install-ralphy.sh
```

Ralphy/Ralph uses OpenCode as the agent. Ensure `opencode` is on PATH and configured; then run your task in a loop, e.g.:

```bash
ralph run "Implement feature X"
# or with Go ralphy (if installed): ralphy ...
```

## 4. Connect everything

| From        | To           | How |
|------------|--------------|-----|
| OpenCode   | OpenViking   | MCP remote server in `opencode.json`: `mcp.openviking.url` = `http://localhost:1933/mcp` (with port-forward) or your OpenViking URL. |
| OpenCode   | opencode-mem | Plugin `opencode-mem` in `plugin` array; config in `opencode-mem.jsonc`. |
| OpenCode   | Oh-My-OpenCode | Plugin `oh-my-opencode` in `plugin` array. |
| Ralphy     | OpenCode     | Ralphy invokes the OpenCode CLI each iteration. |
| LangGraph  | (optional)   | Use Redis/PostgreSQL in `aicode` for LangGraph Platform; deploy LangGraph server and point your graphs at it. |

## 5. Quick verification

- **OpenViking**: `curl http://localhost:1933/health` (with port-forward).
- **OpenCode**: `opencode run "Hello"` then `opencode` for interactive.
- **opencode-mem UI**: After running OpenCode with the plugin, open `http://127.0.0.1:4747`.

## Files

- `k8s/` — k3s manifests (namespace `aicode`, OpenViking, Redis, Postgres, optional LangGraph server). Use `openviking-secret.example.yaml` (copy to `openviking-secret.yaml`, add keys) for API keys.
- `scripts/install-opencode-stack.sh` — Install OpenCode, Oh-My-OpenCode, opencode-mem and print MCP instructions.
- `scripts/install-ralphy.sh` — Install Ralph/Ralphy (npm or Go).
- `config/` — Example OpenCode and opencode-mem configs.
- `.env.example` — Backend API keys (OpenRouter, etc.). Copy to `.env` and set `OPENROUTER_API_KEY`.

## License

This repository is licensed under the [MIT License](LICENSE).

Used projects and their licenses: [OpenCode](https://open-code.ai/docs/en), [Oh-My-OpenCode](https://ohmyopencode.com/) (see project license), [opencode-mem](https://github.com/tickernelz/opencode-mem) (MIT), [OpenViking](https://github.com/volcengine/OpenViking) (Apache 2.0), [LangGraph](https://docs.langchain.com/langgraph-platform/deploy-standalone-server), [Ralph](https://github.com/wiggumdev/ralph) / [Ralphy](https://github.com/wltechblog/ralphy). This repo only contains configuration, deployment, and glue scripts; use and distribution of those projects are governed by their respective licenses.

## References

- [OpenCode](https://open-code.ai/docs/en) · [Oh-My-OpenCode](https://ohmyopencode.com/) · [opencode-mem](https://github.com/tickernelz/opencode-mem)
- [OpenViking](https://github.com/volcengine/OpenViking) (memory, semantic search, vector DB, MCP)
- [LangGraph](https://docs.langchain.com/langgraph-platform/deploy-standalone-server) (agents, self-hosted)
- [Ralph Wiggum loop](https://ralph-wiggum.ai/) · [wiggumdev/ralph](https://github.com/wiggumdev/ralph) · [Ralphy Go](https://github.com/wltechblog/ralphy)
