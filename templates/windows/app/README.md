# Sample Flask App Template

Use this folder as a starting point for new services that will be deployed through Portainer webhooks.

## Steps

1. Rename the `app` service/image in `docker-compose.yml` to your application's name.
2. Update the image reference to your registry (`localhost:5000/your-app:latest` or `ghcr.io/<user>/<app>:latest`).
3. Customize the Caddyfile entry to route traffic to the container name and port exposed inside the compose file.
4. Copy `.github/workflows/github-actions-home-render.yml` into your repository and configure the referenced secrets:
   - `REGISTRY_URL`
   - `REGISTRY_USER`
   - `REGISTRY_PASSWORD`
   - `PORTAINER_WEBHOOK_URL`
5. Push to `main` to trigger the automated build and redeploy.
