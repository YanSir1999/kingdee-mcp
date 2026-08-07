# Kingdee MCP

[English](README.en.md) | [中文](README.md)

MCP Server for Kingdee K3Cloud ERP. Connect AI assistants (Cursor, Claude Desktop, Claude Code, Cline, Cherry Studio, and any MCP-compatible client) to your ERP via the [Model Context Protocol](https://modelcontextprotocol.io/).

```
AI assistant (Cursor / Claude / …)
        │  MCP (stdio / SSE)
        ▼
    kingdee-mcp
        │  Kingdee Web API SDK
        ▼
   Kingdee K3Cloud
```

## Features

- **15 MCP tools**: query, pagination / file export / date chunking, view details, metadata; plus save, submit, audit, unaudit, delete, push, and more
- **Generic `form_id`**: one tool set works across materials, customers, sales/purchase orders, stock in/out, etc.
- **Readonly / readwrite modes**: in `readonly`, write tools are removed from the tool list (with a runtime guard as backup)
- **Auto session recovery**: re-login automatically when the Kingdee session expires
- **Multiple transports**: `stdio` (local IDE), `sse` / `streamable-http` (remote)
- **Docker-friendly**: listens on `0.0.0.0:8181` by default; works with cloud load balancers (e.g. Alibaba Cloud CLB)

## Requirements

- Python 3.10+
- A reachable Kingdee K3Cloud environment
- An integration user account (prefer a dedicated account with least privilege)

## Quick Start

### 1. Install

```bash
git clone https://github.com/YanSir1999/kingdee-mcp.git
cd kingdee-mcp

python -m venv .venv
# Windows
.venv\Scripts\activate
# macOS / Linux
source .venv/bin/activate

pip install -e .
```

### 2. Configure environment variables

```bash
cp .env.example .env
```

Edit `.env`:

| Variable | Required | Description |
|----------|----------|-------------|
| `KD_SERVER_URL` | Yes | Kingdee base URL, preferably ending with `/k3cloud/` |
| `KD_ACCT_ID` | Yes | Account set ID |
| `KD_USERNAME` | Yes | Integration user |
| `KD_PASSWORD` | Recommended | Password (`ValidateUser` login) |
| `FASTMCP_HOST` | No | SSE bind address; use `0.0.0.0` for Docker/CLB |
| `FASTMCP_PORT` | No | SSE port, default `8181` |
| `MCP_MODE` | No | `readonly` (default) or `readwrite` |
| `MCP_API_KEY` | No | Bearer token for SSE/HTTP; unset = no auth |
| `MCP_ISSUER_URL` | No | Public issuer URL when `MCP_API_KEY` is enabled |
| `MCP_ALLOWED_HOSTS` | No | Comma-separated Host allowlist; fixes remote `421 Invalid Host header` |

### 3. Run locally (stdio)

```bash
kingdee-mcp
# or
kingdee-mcp --transport stdio --mode readonly
```

## Client Configuration

### Cursor (local stdio)

Example `.cursor/mcp.json`:

```json
{
  "mcpServers": {
    "kingdee-mcp": {
      "command": "D:\\workspace\\kingdee-mcp\\.venv\\Scripts\\kingdee-mcp.exe",
      "cwd": "D:\\workspace\\kingdee-mcp"
    }
  }
}
```

Credentials are loaded from the project-root `.env`; no need to put secrets in JSON.

### Cursor (remote SSE)

```json
{
  "mcpServers": {
    "kingdee-mcp-remote": {
      "url": "https://your-domain.example.com/sse"
    }
  }
}
```

With `MCP_API_KEY` enabled:

```json
{
  "mcpServers": {
    "kingdee-mcp-remote": {
      "url": "https://your-domain.example.com/sse",
      "headers": {
        "Authorization": "Bearer your-secret-api-key"
      }
    }
  }
}
```

### Claude Desktop / other MCP clients

```json
{
  "mcpServers": {
    "kingdee-mcp": {
      "command": "kingdee-mcp",
      "args": ["--mode", "readonly"],
      "env": {
        "KD_SERVER_URL": "https://your-server/k3cloud/",
        "KD_ACCT_ID": "your_acct_id",
        "KD_USERNAME": "your_username",
        "KD_PASSWORD": "your_password"
      }
    }
  }
}
```

## Docker

### Build

```bash
docker build -t kingdee-mcp:local .
```

Image defaults:

- Transport: `sse`
- Mode: `readonly`
- Port: `8181`
- Bind: `0.0.0.0`

### Compose

A generic `docker-compose.yml` is included (local `build`, no private registry):

```bash
docker compose up -d --build
```

### Load balancer (e.g. Alibaba Cloud CLB)

Typical topology:

```
Client https://your-domain/sse
    → CLB (443)
    → Backend ECS/container :8181
    → kingdee-mcp (SSE)
```

Suggested `.env`:

```env
FASTMCP_HOST=0.0.0.0
FASTMCP_PORT=8181
MCP_ALLOWED_HOSTS=your-domain.example.com,localhost:*,127.0.0.1:*
MCP_ISSUER_URL=https://your-domain.example.com
MCP_MODE=readonly
```

Smoke test:

```bash
curl -i -N -H "Accept: text/event-stream" https://your-domain.example.com/sse
```

A healthy response is `200` with an `event: endpoint` frame.

## Available Tools

### Query tools (`readonly` / `readwrite`)

| Tool | Description |
|------|-------------|
| `query_bill` | Query bills (2D array) |
| `query_bill_json` | Query bills (JSON objects with field keys) |
| `count_bill` | Estimate row count |
| `query_bill_all` | Auto-paginate until done |
| `query_bill_to_file` | Paginate and stream to file (ndjson/csv) |
| `query_bill_range` | Date chunking + pagination |
| `view_bill` | View a single bill |
| `query_metadata` | Form metadata |

### Write tools (`readwrite` only)

| Tool | Description |
|------|-------------|
| `save_bill` | Save / create |
| `submit_bill` | Submit |
| `audit_bill` | Audit |
| `unaudit_bill` | Un-audit |
| `delete_bill` | Delete |
| `execute_operation` | Custom ops (forbid / enable, etc.) |
| `push_bill` | Push / convert |

Common `form_id` examples:

| FormId | Description |
|--------|-------------|
| `BD_MATERIAL` | Material |
| `BD_Customer` | Customer |
| `BD_Supplier` | Supplier |
| `SAL_SaleOrder` | Sales order |
| `PUR_PurchaseOrder` | Purchase order |
| `PRD_MO` | Production order |
| `STK_InStock` / `STK_OutStock` | Stock in / out |

## Readonly Mode

Default is `MCP_MODE=readonly` (or `--mode readonly`):

1. Write tools are **removed** from the MCP tool list
2. Direct calls still return `只读模式：写入操作已禁用` (readonly: write disabled)

```bash
kingdee-mcp --mode readonly          # query only
kingdee-mcp --mode readwrite         # enable writes
```

## Example Prompts

- "List yesterday's sales orders"
- "Show purchase order 20260806JX-01"
- "What is payment condition code 023?"
- "Count this month's sales orders"

## Debugging

```bash
# MCP Inspector (remote SSE)
npx @modelcontextprotocol/inspector https://your-domain.example.com/sse

# Unit tests
pip install -e ".[dev]"
pytest
```

## Project Layout

```
kingdee-mcp/
├── src/kingdee_mcp/
│   ├── server.py              # MCP server and tools
│   └── form_id_reference.py   # Common FormId reference
├── tests/
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── LICENSE
├── NOTICE
├── SECURITY.md
├── pyproject.toml
├── README.md
└── README.en.md
```

## Security Tips

- Never commit `.env` (see [SECURITY.md](SECURITY.md))
- Prefer `MCP_MODE=readonly` in production
- For remote SSE, set `MCP_API_KEY` and `MCP_ALLOWED_HOSTS`
- Use a dedicated Kingdee integration user with least privilege

## Acknowledgments

This project is inspired by and benefits from:

- [adamzhang1987/kingdee-k3cloud-mcp](https://github.com/adamzhang1987/kingdee-k3cloud-mcp)
- [Model Context Protocol Python SDK](https://github.com/modelcontextprotocol/python-sdk)
- [kingdee-cdp-webapi-sdk](https://pypi.org/project/kingdee-cdp-webapi-sdk/)

See [NOTICE](NOTICE) for attribution details.

## License

[Apache License 2.0](LICENSE)
