# 部署到 GitHub Pages

这个站是纯静态站：**没有构建步骤**，根目录就是可部署内容。
推荐用仓库自带的 GitHub Actions 工作流发布。

---

## 1. 建仓库并推送

先在 GitHub 新建一个**空仓库**（Public）：

<https://github.com/new?name=personal-site&description=Personal%20website&visibility=public>

不要勾选 “Add a README file”“Add .gitignore”“Choose a license”，否则第一次推送会冲突。

在 `my-website` 目录执行：

```powershell
cd .\my-website

git add -A
git commit -m "feat: personal portfolio"
git branch -M main
git remote add origin https://github.com/<你的用户名>/personal-site.git
git push -u origin main
```

如果已经配置过 `origin`，把第三条换成：

```powershell
git remote set-url origin https://github.com/<你的用户名>/personal-site.git
```

也可以直接运行脚本，自动替换联系方式、提交并推送：

```powershell
.\publish.ps1 -GitHubUser <你的用户名> -Email <你的邮箱>
```

---

## 2. 打开 Pages

### 推荐：GitHub Actions

1. 仓库 **Settings → Pages**；
2. **Build and deployment → Source** 选择 **GitHub Actions**；
   （这一步需要手动点一次，`GITHUB_TOKEN` 没有创建 Pages 站点所需的仓库管理权限。）
3. 回到 **Actions** 标签，等待 `Deploy to GitHub Pages` 跑完；
4. 访问：

   ```text
   https://<你的用户名>.github.io/personal-site/
   ```

工作流文件：[`.github/workflows/pages.yml`](.github/workflows/pages.yml)。
每次推送到 `main` 都会重新部署。

### 备选：从分支发布

1. **Settings → Pages → Source** 选择 **Deploy from a branch**；
2. Branch 选择 `main`，目录选择 `/ (root)`；
3. Save，等 1～2 分钟。

---

## 3. 上线前检查

- [x] GitHub 主页已替换为 `https://github.com/yuanchongmin`；
- [x] 站内不再显示占位邮箱，联系入口使用 GitHub；
- [x] `assets/resume.pdf` 已重新导出（GitHub 联系方式）；
- [x] 确认站内没有学号、手机号、家庭住址等敏感信息；
- [ ] 上线后用手机打开一次，检查导航、项目图片和简历页；
- [ ] 点一遍所有外链，确认没有 404。

如果之后要加公开邮箱，请同时修改首页联系区、各页页脚和 `resume.html`，
再重新导出 PDF；`publish.ps1` 的 `-Email` 参数可以批量替换 HTML 占位符。

---

## 4. 常见问题

### 页面 404 / 样式丢失

- 确认 Pages 的 Source 设置正确；
- 确认访问地址带仓库名：`https://yuanchongmin.github.io/personal-site/`；
- 本站使用相对路径，仓库名不需要和域名一致；
- 如果刚推送，等 1～2 分钟或到 Actions 看部署状态。

### Actions 报 `Resource not accessible by integration`

- **Settings → Actions → General → Workflow permissions** 选择
  “Read and write permissions”；
- 确认 **Settings → Pages → Source** 已切换为 **GitHub Actions**。

### 想用自定义域名

1. 在仓库 **Settings → Pages → Custom domain** 填域名；
2. 按提示配置 DNS（`CNAME` 记录指向 `<用户名>.github.io`）；
3. 开启 **Enforce HTTPS**；
4. 如果使用项目子路径，自定义域名后路径会变成域名根目录；相对路径仍然可用。

### 想换到 Netlify / Cloudflare Pages

直接把仓库根目录作为发布目录即可，不需要构建命令：

```text
Build command: （留空）
Publish directory: /
```

---

## 5. 本地预览

```powershell
# 任选其一
python -m http.server 8080
npx serve .
```

打开 <http://localhost:8080>。

不要直接双击 HTML：`file://` 下的相对路径和锚点行为与线上不同。

---

## 6. 发布脚本说明

`publish.ps1` 支持：

| 参数 | 作用 |
| :--- | :--- |
| `-GitHubUser` | GitHub 用户名（必填） |
| `-RepoName` | 仓库名，默认 `personal-site` |
| `-Email` | 要公开的邮箱 |
| `-NoEmail` | 不替换邮箱，保留占位符 |
| `-UseSSH` | 使用 SSH 远程地址 |
| `-SkipPush` | 只替换并提交，不推送 |
| `-DryRun` | 只打印计划，不改文件、不推送 |
| `-NoOpen` | 不自动打开浏览器 |

示例：

```powershell
.\publish.ps1 -GitHubUser yourname -RepoName personal-site -Email you@example.com
```

脚本不会读取、保存或上传你的密码 / Token；认证由 Git Credential Manager 或 SSH key 完成。
