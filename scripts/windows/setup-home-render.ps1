[CmdletBinding()]
param(
    [string]$InstallDir = "$env:USERPROFILE\render-like",
    [ValidateSet("Caddy")] [string]$Proxy = "Caddy",
    [switch]$IncludeRegistry,
    [switch]$Force
)

function Write-Step {
    param([string]$Message)
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Assert-Command {
    param([string]$Name)
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Required command '$Name' not found in PATH. Install prerequisites first."
    }
}

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptRoot "..\..")
$templatesRoot = Join-Path $repoRoot "templates\windows"

Assert-Command -Name docker
try {
    docker compose version | Out-Null
} catch {
    throw "Docker Compose V2 is required. Update Docker Desktop and ensure 'docker compose' works from PowerShell."
}

if (-not (Test-Path $InstallDir)) {
    Write-Step "Creating install directory at $InstallDir"
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
} elseif (-not $Force) {
    Write-Host "Install directory already exists. Use -Force to overwrite existing files." -ForegroundColor Yellow
}

$infrastructureFiles = @(
    @{ Source = "portainer-compose.yml"; Destination = "portainer-compose.yml" },
    @{ Source = "caddy-compose.yml"; Destination = "caddy-compose.yml" },
    @{ Source = "Caddyfile"; Destination = "Caddyfile" }
)

if ($IncludeRegistry) {
    $infrastructureFiles += @{ Source = "registry-compose.yml"; Destination = "registry-compose.yml" }
}

foreach ($file in $infrastructureFiles) {
    $sourcePath = Join-Path $templatesRoot $file.Source
    $destPath = Join-Path $InstallDir $file.Destination
    if ((Test-Path $destPath) -and -not $Force) {
        Write-Host "Skipping existing file $destPath. Use -Force to overwrite." -ForegroundColor Yellow
    } else {
        Write-Step "Copying template $($file.Source)"
        Copy-Item -Path $sourcePath -Destination $destPath -Force
    }
}

$sampleAppSource = Join-Path $templatesRoot "app"
$sampleAppDest = Join-Path $InstallDir "templates\app"
if (-not (Test-Path $sampleAppDest)) {
    Write-Step "Copying sample app scaffolding to $sampleAppDest"
    New-Item -ItemType Directory -Path $sampleAppDest -Force | Out-Null
    Copy-Item -Path (Join-Path $sampleAppSource '*') -Destination $sampleAppDest -Recurse -Force
}

Write-Step "Ensuring Docker network 'web' exists"
docker network inspect web 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    docker network create web | Out-Null
}

Write-Step "Starting Portainer"
docker compose -f (Join-Path $InstallDir 'portainer-compose.yml') up -d

switch ($Proxy) {
    "Caddy" {
        Write-Step "Starting Caddy reverse proxy"
        docker compose -f (Join-Path $InstallDir 'caddy-compose.yml') up -d
    }
}

if ($IncludeRegistry) {
    Write-Step "Starting local Docker registry"
    docker compose -f (Join-Path $InstallDir 'registry-compose.yml') up -d
}

Write-Host "Infrastructure bootstrap complete!" -ForegroundColor Green
Write-Host "Next steps:" -ForegroundColor Green
Write-Host "  1. Log into Portainer at http://localhost:9000 and create your admin user."
Write-Host "  2. Edit the Caddyfile in $InstallDir to add domains -> containers." 
Write-Host "  3. Use the templates/app folder as a starting point for new services." 
Write-Host "  4. Wire up GitHub Actions using the provided workflow template." 
