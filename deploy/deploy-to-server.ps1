#Requires -Version 5.1
<#
.SYNOPSIS
    把已经打包好的静态站点上传到轻量云服务器，并执行远程初始化脚本。

.EXAMPLE
    .\deploy-to-server.ps1 -Server 123.45.67.89 -User root

.EXAMPLE
    .\deploy-to-server.ps1 -Server 123.45.67.89 -User ubuntu -KeyPath "$HOME\.ssh\id_ed25519_server" -Domain example.com
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Server,

    [string]$User = "root",
    [int]$Port = 22,
    [string]$KeyPath = "$HOME\.ssh\id_ed25519_server",
    [string]$Domain,
    [switch]$SkipVerify
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Tarball = Join-Path (Split-Path -Parent $Root) "dist\personal-site-static.tar.gz"
$RemoteScript = Join-Path $PSScriptRoot "deploy.sh"

if (-not (Test-Path $Tarball)) {
    throw "找不到站点包：$Tarball。请先在项目根目录执行打包命令。"
}
if (-not (Test-Path $RemoteScript)) {
    throw "找不到远程脚本：$RemoteScript"
}

$sshArgs = @(
    "-p", "$Port",
    "-o", "StrictHostKeyChecking=accept-new",
    "-o", "ConnectTimeout=15"
)
if (Test-Path $KeyPath) {
    $sshArgs += @("-i", $KeyPath)
}

Write-Host "==> 检查 SSH 连接 $User@$Server:$Port"
& ssh @sshArgs "$User@$Server" "echo connected" | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "SSH 连接失败。请确认公钥已加入服务器 ~/.ssh/authorized_keys，或改用密码登录后手动上传。"
}

Write-Host "==> 上传站点包和部署脚本"
& scp -P $Port @($sshArgs | Where-Object { $_ -ne "-p" -and $_ -ne "$Port" }) `
    $Tarball "${User}@${Server}:/tmp/personal-site-static.tar.gz"
if ($LASTEXITCODE -ne 0) { throw "上传站点包失败" }

& scp -P $Port @($sshArgs | Where-Object { $_ -ne "-p" -and $_ -ne "$Port" }) `
    $RemoteScript "${User}@${Server}:/tmp/deploy.sh"
if ($LASTEXITCODE -ne 0) { throw "上传部署脚本失败" }

Write-Host "==> 在服务器上安装并部署"
& ssh @sshArgs "$User@$Server" "sudo bash /tmp/deploy.sh /tmp/personal-site-static.tar.gz"
if ($LASTEXITCODE -ne 0) { throw "远程部署失败" }

if ($Domain) {
    Write-Host "==> 配置 HTTPS（需要域名已解析到服务器）"
    & ssh @sshArgs "$User@$Server" "sudo apt-get install -y certbot python3-certbot-nginx && sudo certbot --nginx -d $Domain --non-interactive --agree-tos --redirect"
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "HTTPS 配置失败，站点仍可通过 HTTP 访问。请检查域名解析。"
    }
}

if (-not $SkipVerify) {
    $checkUrl = if ($Domain) { "https://$Domain/" } else { "http://$Server/" }
    Write-Host "==> 验证 $checkUrl"
    try {
        $response = Invoke-WebRequest -Uri $checkUrl -UseBasicParsing -TimeoutSec 20
        Write-Host "HTTP $($response.StatusCode) · $($response.RawContentLength) bytes"
    } catch {
        Write-Warning "访问验证失败：$($_.Exception.Message)"
    }
}

Write-Host ""
Write-Host "部署完成：http://$Server/" -ForegroundColor Green
if ($Domain) { Write-Host "域名：https://$Domain/" -ForegroundColor Green }
