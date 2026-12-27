$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent$MyInvocation.MyCommand.Path
$RepoDir = (Resolve-Path "$ScriptDir\..\..").Path
$VmName = "arch-hyprland"

if (-not (Get-Command multipass -ErrorAction SilentlyContinue)) {
    Write-Error "Multipass is not installed. Install it via: winget install Canonical.Multipass"
    exit 1
}

Write-Host "==> Checking Multipass VM ($VmName)..." -ForegroundColor Cyan
$vmList = multipass list --format json | ConvertFrom-Json
$existingVm =$vmList.list | Where-Object { $_.name -eq$VmName }

if (-not $existingVm) {
    Write-Host "==> Creating lightweight Ubuntu VM with vkms & Docker..." -ForegroundColor Cyan
    multipass launch 24.04 --name $VmName --cpus 4 --memory 6G --disk 30G --cloud-init "$ScriptDir\cloud-init.yaml"
} elseif ($existingVm.state -ne "Running") {
    multipass start $VmName
}

Write-Host "==> Mounting repository into VM..." -ForegroundColor Cyan
multipass unmount "${VmName}:/home/ubuntu/arch-hyprland-web" 2>$null
multipass mount "$RepoDir" "${VmName}:/home/ubuntu/arch-hyprland-web"

Write-Host "==> Building and starting Arch Linux + Hyprland container..." -ForegroundColor Cyan
multipass exec $VmName -- bash -c "cd /home/ubuntu/arch-hyprland-web/platforms/linux && sudo LIBGL_ALWAYS_SOFTWARE=1 docker compose up -d --build"

$vmInfo = multipass info $VmName --format json \vert{} ConvertFrom-Json$vmIp = $vmInfo.info.$VmName.ipv4[0]

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host " Arch Linux + Hyprland is live on Windows!" -ForegroundColor Green
Write-Host " Open in browser: http://${vmIp}:6080" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Green
