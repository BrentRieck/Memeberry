# Memeberry Windows Automation Toolkit

This repository turns a Windows 11 workstation into a "mini-Render" that automatically deploys containerized web apps from GitHub. The included PowerShell scripts provision all shared services (Docker Desktop, Portainer, Caddy, optional private registry) and hand you ready-to-copy templates for new application stacks and CI pipelines.

## Repository Layout

```
scripts/windows/install-prereqs.ps1    # Enables WSL, installs Docker Desktop + Git via winget
scripts/windows/setup-home-render.ps1  # Copies compose files, boots infrastructure containers
templates/windows/                     # Compose, Caddyfile, registry, and sample app templates
```

## 1. Install Windows prerequisites

Open an **elevated PowerShell** session and run:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process
.\scripts\windows\install-prereqs.ps1
```

What the script does:

1. Enables the **WSL** and **Virtual Machine Platform** features (skippable with `-SkipWSL`).
2. Installs the requested Linux distribution (default: Ubuntu) if none exists yet.
3. Installs or upgrades **Docker Desktop** (skippable with `-SkipDocker`).
4. Installs or upgrades **Git for Windows** (skippable with `-SkipGit`).

> A reboot may be required after enabling Windows features. Launch Docker Desktop once so the WSL 2 backend is configured.

## 2. Bootstrap the "home Render" stack

Once Docker Desktop is running, use a regular PowerShell session (admin not required):

```powershell
.\scripts\windows\setup-home-render.ps1 -InstallDir "C:\\render-like" -IncludeRegistry
```

The script will:

1. Create the install directory (default `C:\Users\<you>\render-like`).
2. Copy compose files for **Portainer**, **Caddy**, and (optionally) a **local Docker registry**.
3. Drop a starter `Caddyfile` and a `templates\app` folder containing a Flask sample, Dockerfile, compose file, and GitHub Actions workflow.
4. Ensure the shared Docker network `web` exists.
5. Launch Portainer, Caddy, and the registry (if requested) with `docker compose up -d`.

Visit <http://localhost:9000>, finish Portainer’s setup wizard, and confirm the services are running.

### Updating or re-running

* Use the `-Force` switch to overwrite existing files in the install directory.
* Run with `-IncludeRegistry` when you want the private registry compose file + container.

## 3. Configure routing

Edit the generated `Caddyfile` (located in your install directory) and add one block per application:

```
app1.example.com {
  reverse_proxy app1:3000
}
```

Reload Caddy by re-running the setup script or executing:

```powershell
docker compose -f C:\\render-like\\caddy-compose.yml up -d
```

## 4. Deploy applications via Portainer + GitHub Actions

Each app lives in its own GitHub repository with a Dockerfile. To create a new app quickly:

1. Copy the `templates\app` folder somewhere outside the repo and rename it (e.g., `my-cool-app`).
2. Rename the service inside `docker-compose.yml` and point the `image` to your registry (`localhost:5000/my-cool-app:latest` or `ghcr.io/<user>/<repo>:latest`).
3. Commit the Dockerfile and application code to your repo.
4. In Portainer → **Stacks** → **Add stack**, paste the app’s compose file, deploy, then create a **webhook** for the stack.
5. Copy `github-actions-home-render.yml` into `.github/workflows/deploy.yml` in your repo and configure secrets:
   * `REGISTRY_URL` – e.g., `http://YOUR_PUBLIC_IP:5000` or `https://ghcr.io`
   * `REGISTRY_USER` and `REGISTRY_PASSWORD`
   * `PORTAINER_WEBHOOK_URL` – from Portainer
6. Push to `main` → GitHub Actions builds the image, pushes to your registry, and Portainer redeploys the stack automatically when the webhook fires.

### Self-hosted runner alternative

If you prefer building directly on the Windows machine, install a self-hosted GitHub runner and adapt the workflow to:

```yaml
runs-on: [self-hosted, Windows]
steps:
  - uses: actions/checkout@v4
  - run: docker build -t my-app:latest .
  - run: curl -X POST "https://<stack-webhook>"
```

## 5. Optional enhancements

* **Watchtower** (`containrrr/watchtower`) to auto-pull new `:latest` tags.
* **Portainer GitOps** integration for declarative stack syncing.
* **Backups**: schedule copies of the `portainer_data`, `caddy_data`, `caddy_config`, and registry volumes.
* **Secure access**: expose Portainer only on trusted networks or via VPN/ZeroTier/Tailscale.

## 6. Troubleshooting

* Ensure Docker Desktop is running and the WSL 2 backend is enabled.
* Run `docker compose version` to confirm Compose V2 availability.
* Check container logs with `docker logs <service>` when stacks fail to start.
* For TLS issues, verify ports 80/443 are reachable or use a tunnel provider (Cloudflare Tunnel, Tailscale Funnel, etc.).

Happy self-hosting!
