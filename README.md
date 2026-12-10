# n8n Self-Hosted with Docker Compose

A clean, minimal Docker setup for running n8n locally with future Render deployment compatibility.

## Quick Start

```bash
# 1. Copy environment template
cp .env.example .env

# 2. Generate encryption key (required)
openssl rand -base64 32
# Paste the output into .env as N8N_ENCRYPTION_KEY

# 3. Start n8n
docker compose up -d

# 4. Access n8n at http://localhost:5678
```

## Commands

| Command | Description |
|---------|-------------|
| `docker compose up -d` | Start n8n in background |
| `docker compose down` | Stop and remove containers |
| `docker compose restart` | Restart n8n |
| `docker compose logs -f` | Follow logs |
| `docker compose pull` | Pull latest image |
| `./backup.sh` | Create timestamped backup of n8n data (keeps last 7) |

## Data Persistence

All n8n data (workflows, credentials, executions) is stored in the Docker volume `n8n_data` at `/home/node/.n8n` inside the container.

- **Survives container restarts**: ✅
- **Survives `docker compose down`**: ✅
- **Survives `docker compose down -v`**: ❌ (volumes removed)
- **Backup (Linux/macOS)**: `docker run --rm -v n8n_data:/data -v $(pwd):/backup alpine tar czf /backup/n8n-backup.tar.gz -C /data .`
- **Backup (Windows Git Bash)**: `docker run --rm -v n8n_data:/data -v "$(cygpath -m "$(pwd)")":/backup alpine tar czf /backup/n8n-backup.tar.gz -C /data .`
- **Automated backup (recommended)**: Use `./backup.sh` (creates timestamped backups, keeps last 7)

## Environment Variables

| Variable | Required | Local Default | Render Value |
|----------|----------|---------------|--------------|
| `TZ` | No | `Asia/Kolkata` | `Asia/Kolkata` |
| `N8N_HOST` | No | `localhost` | `your-app.onrender.com` |
| `N8N_PORT` | No | `5678` | (Render sets `PORT`) |
| `N8N_PROTOCOL` | No | `http` | `https` |
| `WEBHOOK_URL` | No | `http://localhost:5678/` | `https://your-app.onrender.com/` |
| `N8N_ENCRYPTION_KEY` | **YES** | (generate) | (same key) |
| `N8N_SECURE_COOKIE` | No | `false` | `true` |
| `DB_TYPE` | No | `sqlite` | `sqlite` or `postgresdb` |
| `EXECUTIONS_MODE` | No | `regular` | `regular` |

## Render Deployment

### Prerequisites
- Render account
- Git repository (GitHub, GitLab, Bitbucket)

### Setup

1. **Push this repo to Git**

2. **Create a new Web Service on Render**
   - Connect your repository
   - Runtime: **Docker**
   - Render will use the `docker-compose.yml` (or create a `Dockerfile` - see below)

3. **Configure Environment Variables on Render**
   
   | Variable | Value |
   |----------|-------|
   | `TZ` | `Asia/Kolkata` |
   | `N8N_HOST` | `your-app-name.onrender.com` |
   | `N8N_PROTOCOL` | `https` |
   | `WEBHOOK_URL` | `https://your-app-name.onrender.com/` |
   | `N8N_ENCRYPTION_KEY` | **Same key from local .env** |
   | `N8N_SECURE_COOKIE` | `true` |
   | `DB_TYPE` | `sqlite` (or `postgresdb` for PostgreSQL) |

4. **Add a Persistent Disk** (Required for SQLite!)
   - In Render dashboard → your service → Disks → Add Disk
   - Name: `n8n-data`
   - Mount Path: `/home/node/.n8n`
   - Size: Minimum 1 GB (adjust based on workflow/execution volume)
   
   ⚠️ **Without a persistent disk, all data is lost on every deploy/restart on Render free tier.**

5. **Deploy**

### Render Free Tier Limitations

| Limitation | Impact |
|------------|--------|
| **Spins down after 15 min inactivity** | First request after idle takes 30-60s to wake up |
| **No persistent storage without paid disk** | SQLite data lost on every deploy without disk |
| **512 MB RAM** | May struggle with large workflows |
| **Shared CPU** | Variable performance |
| **No custom domains on free** | Must use `*.onrender.com` |

### PostgreSQL on Render (Optional)

For production workloads, use Render's managed PostgreSQL:

1. Create a PostgreSQL database on Render
2. Update environment variables:
   ```env
   DB_TYPE=postgresdb
   DB_POSTGRESDB_HOST=your-db-host
   DB_POSTGRESDB_PORT=5432
   DB_POSTGRESDB_DATABASE=your-db-name
   DB_POSTGRESDB_USER=your-db-user
   DB_POSTGRESDB_PASSWORD=your-db-password
   DB_POSTGRESDB_SSL_MODE=require
   ```
3. Remove the persistent disk (PostgreSQL handles persistence)

### Alternative: Dockerfile for Render

If Render doesn't use `docker-compose.yml` directly, create a `Dockerfile`:

```dockerfile
FROM n8nio/n8n:1.106.1

# Render sets PORT env var, n8n uses N8N_PORT
ENV N8N_PORT=5678

# Health check for Render
HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
  CMD wget -q --spider http://localhost:5678/healthz || exit 1

USER node
```

## Production Hardening (Included)

The `docker-compose.yml` includes several production-ready features:

| Feature | Purpose |
|---------|---------|
| **Log rotation** (`max-size: 10m, max-file: 3`) | Prevents unbounded log growth filling disk |
| **Graceful shutdown** (`stop_grace_period: 30s`) | Allows active executions to complete before container stops |
| **Health check** on `/healthz` | Enables Render/container orchestration to detect unhealthy containers |
| **Fixed internal port (5678)** | Avoids port mapping mismatch when changing host port via `N8N_PORT` |
| **Configurable `N8N_SECURE_COOKIE`** | Works correctly on both HTTP (local) and HTTPS (Render) |

### Render Free Tier Notes

- **Spins down after 15 min inactivity** — first request after idle takes 30-60s
- **Requires Persistent Disk** (Settings → Disks → Add Disk, mount `/home/node/.n8n`)
- **No custom domains on free tier** — uses `*.onrender.com`
- **512 MB RAM** — may struggle with large workflows; consider paid plan for production

## Troubleshooting

### "Encryption key not set" error
- Ensure `N8N_ENCRYPTION_KEY` is set in `.env`
- Key must be identical across restarts

### Port already in use
- Change `N8N_PORT` in `.env` (e.g., `5679`)
- Update `WEBHOOK_URL` accordingly

### Webhooks not working on Render
- Verify `WEBHOOK_URL` matches your Render URL exactly (including trailing `/`)
- Ensure `N8N_PROTOCOL=https` and `N8N_SECURE_COOKIE=true`

### Data lost after restart
- Local: Check volume with `docker volume ls`
- Render: Ensure persistent disk is attached and mounted at `/home/node/.n8n`

## Version Pinning

The n8n version is pinned in `docker-compose.yml`:
```yaml
image: n8nio/n8n:1.106.1
```

Update deliberately by:
1. Checking [n8n releases](https://github.com/n8n-io/n8n/releases)
2. Testing locally
3. Updating the version tag

## License

MIT - Use freely for your automation needs.