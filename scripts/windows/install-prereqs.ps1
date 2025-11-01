[CmdletBinding()]
param(
    [switch]$SkipWSL,
    [switch]$SkipDocker,
    [switch]$SkipGit,
    [string]$LinuxDistro = "Ubuntu"
)

function Test-IsAdministrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdministrator)) {
    Write-Warning "Run this script from an elevated PowerShell session (Run as Administrator)."
    return
}

if (-not $SkipWSL) {
    Write-Host "[WSL] Enabling required Windows features (if not already enabled)..." -ForegroundColor Cyan
    $features = @("Microsoft-Windows-Subsystem-Linux", "VirtualMachinePlatform")
    foreach ($feature in $features) {
        $status = (Get-WindowsOptionalFeature -Online -FeatureName $feature).State
        if ($status -ne "Enabled") {
            Write-Host "  -> Enabling $feature" -ForegroundColor Yellow
            Enable-WindowsOptionalFeature -Online -FeatureName $feature -NoRestart | Out-Null
        } else {
            Write-Host "  -> $feature already enabled" -ForegroundColor Green
        }
    }

    if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
        Write-Warning "WSL command not available. Ensure you are running Windows 11 build 22000 or later."
    } else {
        $defaultDistro = (wsl -l -q 2>$null | Select-Object -First 1)
        if (-not $defaultDistro) {
            Write-Host "[WSL] Installing default distro ($LinuxDistro). This may take a few minutes..." -ForegroundColor Cyan
            wsl --install -d $LinuxDistro
            Write-Host "Reboot required to finish WSL installation." -ForegroundColor Yellow
        } else {
            Write-Host "[WSL] Distro '$defaultDistro' already installed." -ForegroundColor Green
        }
    }
}

if (-not $SkipDocker) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        Write-Warning "winget is required to automate Docker Desktop installation. Install winget or install Docker Desktop manually from https://www.docker.com/products/docker-desktop/."
    } else {
        Write-Host "[Docker] Installing or upgrading Docker Desktop (WSL backend)..." -ForegroundColor Cyan
        winget install --id Docker.DockerDesktop -e --accept-source-agreements --accept-package-agreements
        Write-Host "Ensure Docker Desktop is launched at least once and WSL 2 backend is enabled." -ForegroundColor Yellow
    }
}

if (-not $SkipGit) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        Write-Warning "winget is required to automate Git installation. Download manually from https://git-scm.com/download/win."
    } else {
        Write-Host "[Git] Installing or upgrading Git for Windows..." -ForegroundColor Cyan
        winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements
    }
}

Write-Host "Prerequisite check complete. Reboot if any features were enabled." -ForegroundColor Green
