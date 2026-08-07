# Security Policy

## Reporting a Vulnerability

If you discover a security issue in this project, please **do not** open a public GitHub Issue.

Instead, contact the maintainer privately (repository owner / YanSir) with:

- A description of the issue
- Steps to reproduce
- Potential impact

We will acknowledge receipt as soon as possible and work on a fix.

## Security Notes for Operators

- Never commit `.env` or real Kingdee credentials to Git.
- Prefer `MCP_MODE=readonly` in production.
- When exposing SSE/HTTP, set `MCP_API_KEY` and configure `MCP_ALLOWED_HOSTS` for your public domain.
- Use a dedicated Kingdee integration user with least privilege.
