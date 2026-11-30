#Requires -Version 5.1
<#
.SYNOPSIS
    一键把本站发布到 GitHub（替换占位符 → 提交 → 关联远程 → 推送）。

.DESCRIPTION
    首次运行会询问 GitHub 用户名、仓库名和公开邮箱。
    脚本只负责本地操作与 git push，不会读取或保存你的密码 / Token；
    认证交给 Git Credential Manager（浏览器弹窗）或你已配置的 SSH key。

.EXAMPLE
    .\publish.ps1

.EXAMPLE
    .\publish.ps1 -GitHubUser yourname -RepoName personal-site -Email you@example.com

.EXAMPLE
    .\publish.ps1 -GitHubUser yourname -UseSSH

.EXAMPLE
    .\publish.ps1 -GitHubUser yourname -DryRun
#>
[CmdletBinding()]
param(
    [string]$GitHubUser,
    [string]$RepoName = "personal-site",
    [string]$Email,
    [switch]$UseSSH,
    [switch]$NoEmail,
    [switch]$NoOpen,
    [switch]$SkipPush,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

function Write-Step([string]$Text) {
    Write-Host ""
    Write-Host "==> $Text" -ForegroundColor Cyan
}

function Write-Ok([string]$Text) {
    Write-Host "  OK  $Text" -ForegroundColor Green
}

function Write-Note([string]$Text) {
    Write-Host "  --  $Text" -ForegroundColor DarkGray
}

function Write-Warn2([string]$Text) {
    Write-Host "  !!  $Text" -ForegroundColor Yellow
}

function Read-Utf8([string]$Path) {
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
}

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Text, $utf8)
}

# 脚本始终以仓库根目录为工作目录，双击运行也不会跑错地方。
$Root = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
Set-Location -LiteralPath $Root

Write-Host ""
Write-Host "  个人网站 · GitHub Pages 一键发布" -ForegroundColor White
Write-Host "  仓库目录：$Root" -ForegroundColor DarkGray

if (-not $GitHubUser) {
    Write-Host ""
    Write-Host "  GitHub 用户名（不是邮箱；打开 github.com/<用户名> 能看到）："
    $GitHubUser = (Read-Host "  用户名").Trim()
}

if (-not $GitHubUser) {
    throw "缺少 GitHub 用户名。示例：.\publish.ps1 -GitHubUser yourname"
}

if (-not $Email -and -not $NoEmail) {
    Write-Host ""
    Write-Host "  要公开在网站上的邮箱（直接回车 = 暂不替换邮箱占位符）："
    $Email = (Read-Host "  邮箱").Trim()
}

if (-not $RepoName) {
    $RepoName = "personal-site"
}
$RepoName = $RepoName.Trim()

# GitHub 用户名：字母/数字/连字符，不能以连字符开头或结尾，最长 39。
if ($GitHubUser -notmatch '^[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?$') {
    throw "GitHub 用户名格式不正确：$GitHubUser"
}

# 仓库名：GitHub 允许字母、数字、点、下划线、连字符。
if ($RepoName -notmatch '^[A-Za-z0-9._-]{1,100}$' -or $RepoName.EndsWith('.git')) {
    throw "仓库名格式不正确：$RepoName（建议使用 personal-site）"
}

if ($Email -and $Email -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$') {
    throw "邮箱格式不正确：$Email"
}

$GitHubUrl = "https://github.com/$GitHubUser"
$RepoUrl = "https://github.com/$GitHubUser/$RepoName"
$PagesUrl = if ($RepoName -ieq "$GitHubUser.github.io") {
    "https://$GitHubUser.github.io/"
} else {
    "https://$GitHubUser.github.io/$RepoName/"
}
$RemoteUrl = if ($UseSSH) {
    "git@github.com:$GitHubUser/$RepoName.git"
} else {
    "$RepoUrl.git"
}
$CreateUrl = "https://github.com/new?name=$([uri]::EscapeDataString($RepoName))&description=$([uri]::EscapeDataString("Personal website of $GitHubUser"))&visibility=public"

Write-Step "发布参数"
Write-Note "GitHub 用户：$GitHubUser"
Write-Note "仓库名：$RepoName"
Write-Note "远程地址：$RemoteUrl"
Write-Note "预计访问：$PagesUrl"
if ($Email) {
    Write-Note "公开邮箱：$Email"
} else {
    Write-Warn2 "未填写邮箱：站点保持 GitHub 联系入口，不写入占位邮箱。"
}

if ($DryRun) {
    Write-Step "DryRun：不会修改文件或推送"
    Write-Ok "参数与地址生成正常"
    return
}

# ---------------------------------------------------------------- 替换占位符
Write-Step "替换联系方式占位符"
$htmlFiles = Get-ChildItem -LiteralPath $Root -Recurse -Filter "*.html" -File |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }

$changedFiles = 0
foreach ($file in $htmlFiles) {
    $text = Read-Utf8 $file.FullName
    $new = $text.Replace("https://github.com/your-username", $GitHubUrl)
    $new = $new.Replace("github.com/your-username", "github.com/$GitHubUser")
    if ($Email) {
        $new = $new.Replace("your@email.com", $Email)
    }
    if ($new -ne $text) {
        Write-Utf8NoBom $file.FullName $new
        $changedFiles++
        Write-Note ($file.FullName.Substring($Root.Length).TrimStart('\', '/'))
    }
}
Write-Ok "已更新 $changedFiles 个 HTML 文件"
Write-Warn2 "assets/resume.pdf 是静态文件，不会自动更新。"
Write-Note "请打开 resume.html → 打印 / 存为 PDF，覆盖 assets/resume.pdf。"

# ---------------------------------------------------------------- Git 提交
Write-Step "检查 Git 仓库"
if (-not (Test-Path (Join-Path $Root ".git"))) {
    & git init -b main | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "git init 失败" }
    Write-Ok "已初始化 Git 仓库（main 分支）"
}

$branch = (& git branch --show-current 2>$null)
if (-not $branch) {
    & git checkout -b main 2>$null | Out-Null
    $branch = "main"
}
if ($branch -ne "main") {
    & git branch -M main
    if ($LASTEXITCODE -ne 0) { throw "切换到 main 分支失败" }
    Write-Ok "已切换/重命名为 main 分支"
}

# 新机器上可能没有全局 Git 身份；只写仓库级配置，不改用户的全局设置。
$gitName = (& git config --get user.name 2>$null)
$gitEmail = (& git config --get user.email 2>$null)
if (-not $gitName) {
    & git config user.name $GitHubUser
    if ($LASTEXITCODE -ne 0) { throw "设置仓库级 user.name 失败" }
    Write-Note "已设置仓库级 user.name = $GitHubUser"
}
if (-not $gitEmail) {
    $identityEmail = if ($Email) { $Email } else { "$GitHubUser@users.noreply.github.com" }
    & git config user.email $identityEmail
    if ($LASTEXITCODE -ne 0) { throw "设置仓库级 user.email 失败" }
    Write-Note "已设置仓库级 user.email = $identityEmail"
}

$status = (& git status --porcelain)
if ($status) {
    & git add -A
    if ($LASTEXITCODE -ne 0) { throw "git add 失败" }
    & git commit -m "chore: personalize site for $GitHubUser" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "git commit 失败，请检查 Git 身份配置（user.name / user.email）" }
    Write-Ok "已提交联系方式变更"
} else {
    Write-Ok "工作区干净，无需提交"
}

# ---------------------------------------------------------------- 远程
Write-Step "关联远程仓库"
$remotes = (& git remote)
if ($remotes -contains "origin") {
    $existingRemote = (& git remote get-url origin)
    if ($existingRemote -ne $RemoteUrl) {
        & git remote set-url origin $RemoteUrl
        if ($LASTEXITCODE -ne 0) { throw "更新 origin 失败" }
        Write-Ok "origin 已更新为 $RemoteUrl"
    } else {
        Write-Ok "origin 已是 $RemoteUrl"
    }
} else {
    & git remote add origin $RemoteUrl
    if ($LASTEXITCODE -ne 0) { throw "添加 origin 失败" }
    Write-Ok "已添加 origin：$RemoteUrl"
}

if ($SkipPush) {
    Write-Step "已跳过推送（-SkipPush）"
    Write-Host "  仓库地址：$RepoUrl"
    Write-Host "  Pages 地址：$PagesUrl"
    return
}

# ---------------------------------------------------------------- 检查远程仓库是否存在
Write-Step "检查远程仓库是否已创建"
$repoExists = $false
try {
    $headers = @{ "User-Agent" = "personal-site-publisher" }
    $resp = Invoke-WebRequest -Uri "https://api.github.com/repos/$GitHubUser/$RepoName" `
        -Headers $headers -UseBasicParsing -TimeoutSec 20
    $repoExists = ($resp.StatusCode -eq 200)
} catch {
    $repoExists = $false
}

if (-not $repoExists) {
    Write-Warn2 "远程仓库还不存在（或不是公开仓库）。"
    Write-Host ""
    Write-Host "  请先在浏览器创建空仓库（不要勾选 README / .gitignore / license）：" -ForegroundColor Yellow
    Write-Host "  $CreateUrl" -ForegroundColor White
    Write-Host ""
    if (-not $NoOpen) {
        try {
            Start-Process $CreateUrl | Out-Null
            Write-Note "已尝试在默认浏览器中打开创建页面。"
        } catch {
            Write-Note "自动打开浏览器失败，请手动复制上面的地址。"
        }
    }
    Write-Host "  创建完成后按 Enter 继续推送（Ctrl+C 取消）..." -ForegroundColor Yellow
    Read-Host | Out-Null
}

# ---------------------------------------------------------------- 推送
Write-Step "推送到 GitHub"
Write-Note "如果弹出登录窗口，请用浏览器完成 GitHub 授权。"
Write-Note "如果提示输入密码，请不要填账号密码；使用 Git Credential Manager 或 PAT。"
& git push -u origin main
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Warn2 "推送失败。常见原因与处理："
    Write-Host "  1) 仓库不是空的：删掉远程仓库重建，或执行 git pull --rebase origin main 后再 push。"
    Write-Host "  2) 没有登录：运行 git credential-manager github login，或改用 -UseSSH。"
    Write-Host "  3) 网络问题：确认能打开 https://github.com 后重试。"
    throw "git push 失败"
}
Write-Ok "推送成功"

# ---------------------------------------------------------------- 完成
Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  发布完成" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  源仓库：  $RepoUrl"
Write-Host "  Pages：   $repoUrl/settings/pages"
Write-Host "  访问地址：$PagesUrl"
Write-Host ""
Write-Host "  最后一步：打开 Pages 设置，Source 选择 GitHub Actions，"
Write-Host "  等 Actions 里的 Deploy to GitHub Pages 跑完即可访问。"
Write-Host "  如果偏好分支部署：Source 选 Deploy from a branch，main + / (root)。"
Write-Host "============================================================" -ForegroundColor Green

if (-not $NoOpen) {
    try {
        Start-Process "$RepoUrl/settings/pages" | Out-Null
    } catch {
        # 打不开浏览器不影响发布
    }
}
