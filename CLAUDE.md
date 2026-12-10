# n8n Self-Hosted Docker Setup - Project Context

## Project Overview
Clean, minimal Docker Compose setup for running n8n locally with Render deployment compatibility.

## Key Files
- `docker-compose.yml` — Main orchestration (n8n v1.106.1, SQLite, volume `n8n_data`)
- `.env` — Local secrets (gitignored). Copy from `.env.example`
- `.env.example` — Template with all variables documented
- `.gitignore` — Excludes `.env`, override files, OS artifacts
- `README.md` — Full docs: local commands, Render deployment, troubleshooting

## Local Development
```bash
docker compose up -d      # Start (http://localhost:5678)
docker compose down       # Stop
docker compose restart    # Restart
docker compose logs -f    # Follow logs
docker compose pull       # Pull newer image
```

## Critical Configuration
| Variable | Local Value | Render Value |
|----------|-------------|--------------|
| `N8N_ENCRYPTION_KEY` | **Required** — generate with `openssl rand -base64 32` | **Must match local** |
| `N8N_HOST` | `localhost` | `your-app.onrender.com` |
| `N8N_PROTOCOL` | `http` | `https` |
| `WEBHOOK_URL` | `http://localhost:5678/` | `https://your-app.onrender.com/` |
| `N8N_SECURE_COOKIE` | `false` | `true` |
| `TZ` | `Asia/Kolkata` | `Asia/Kolkata` |

## Data Persistence
- Docker volume `n8n_data` → `/home/node/.n8n` (SQLite + workflows + credentials)
- Survives `docker compose down`, NOT `docker compose down -v`
- Backup: `docker run --rm -v n8n_data:/data -v $(pwd):/backup alpine tar czf /backup/n8n-backup.tar.gz -C /data .`

## Render Deployment
1. Push repo → Create Web Service (Docker runtime)
2. Add **Persistent Disk**: name `n8n-data`, mount `/home/node/.n8n`, min 1GB
3. Set env vars per table above
4. Free tier: spins down after 15min idle; no persistence without paid disk

## Version Management
- Image pinned in `docker-compose.yml`: `n8nio/n8n:1.106.1`
- Update deliberately: check releases → test locally → update tag

## Common Issues
- **"Encryption key not set"** → Set `N8N_ENCRYPTION_KEY` in `.env`
- **Port conflict** → Change `N8N_PORT` in `.env` and `WEBHOOK_URL`
- **Webhooks fail on Render** → Verify `WEBHOOK_URL` exact match + trailing `/`
- **Data lost on Render** → Persistent disk not attached/mounted correctly

## Architecture Decisions
- SQLite for simplicity (file in volume), PostgreSQL ready via env vars
- No `latest` tag — pinned stable version
- No deprecated env vars (e.g., `N8N_BASIC_AUTH_*` not used)
- Health check on `/healthz` for Render compatibility
- `restart: unless-stopped` for resilience