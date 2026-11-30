# 袁崇闵 · 个人作品集

**线上地址：<https://yuanchongmin.github.io/personal-site/>**

一个面向求职的静态个人网站：项目案例、技能、经历、简历与联系方式。
纯 **HTML + CSS + JavaScript**，没有构建步骤、没有第三方运行时依赖，可以直接部署到
GitHub Pages / Netlify / Cloudflare Pages。

- 姓名：袁崇闵（YUAN CHONGMIN）
- 方向：Web 前端开发 / 交互实现
- 学校：四川传媒学院 · 计算机科学与技术 · 2024 级
- 目标：2027 年前端开发实习

![首页预览](assets/portfolio-cover.png)

## 页面

| 路径 | 内容 |
| :--- | :--- |
| `/` | 首页：定位、精选项目、关于、时间线、联系 |
| `/work/echo.html` | 案例：残响 ECHO 的体验诊断与 v0.2 优化 |
| `/work/portfolio.html` | 案例：本站的设计系统与静态部署 |
| `/resume.html` | 可打印的一页简历 |
| `/play/echo.html` | ECHO v0.2 在线试玩（单文件原型） |
| `/404.html` | 自定义错误页 |

## 本地预览

不要直接双击 HTML（相对路径和 `fetch` 行为会和线上不同），启动一个静态服务器：

```powershell
# 任选其一
python -m http.server 8080
npx serve .
```

然后打开 <http://localhost:8080>。

## 联系方式

当前站点使用 **GitHub** 作为公开联系入口：

```text
https://github.com/yuanchongmin
```

站内不再显示 `your@email.com` 之类的占位邮箱，避免上线后出现无法送达的地址。
如果之后要改成邮箱联系：

1. 修改 `index.html` 联系区、各页页脚和 `resume.html` 的联系信息；
2. 重新导出 `assets/resume.pdf`；
3. 再提交推送。

`publish.ps1` 仍支持 `-Email` 参数，可以在需要时批量替换邮箱占位符。

> 不要把学号、手机号、家庭住址等敏感信息放进公开仓库。
> 站内文字、项目截图与个人内容归袁崇闵所有。

## 部署到 GitHub Pages（推荐）

### 方式 A：GitHub Actions（自动）

1. 在 GitHub 新建一个**空仓库**（Public，不要勾 README / .gitignore / license）：
   <https://github.com/new?name=personal-site&description=Personal%20website&visibility=public>
2. 在本地仓库执行：

   ```powershell
   git add -A
   git commit -m "feat: personal portfolio"
   git branch -M main
   git remote add origin git@github.com:yuanchongmin/personal-site.git
   git push -u origin main
   ```

3. 打开仓库 **Settings → Pages**，把 **Source** 设为 **GitHub Actions**。
   （`GITHUB_TOKEN` 没有创建 Pages 站点所需的仓库管理权限，所以这一步需要手动点一次。）
4. 推送后工作流会自动运行；完成后访问：

   ```text
   https://yuanchongmin.github.io/personal-site/
   ```

工作流文件在 [`.github/workflows/pages.yml`](.github/workflows/pages.yml)。

### 方式 B：从分支直接发布

如果不想用 Actions：

1. **Settings → Pages → Source** 选择 `Deploy from a branch`；
2. Branch 选 `main`，目录选 `/ (root)`，Save；
3. 等 1～2 分钟访问同样的地址。

站点全部使用**相对路径**，所以放在 `https://<用户名>.github.io/personal-site/`
这样的子路径下也能正常显示。

### 方式 C：其他静态托管

把仓库根目录直接拖到 Netlify / Cloudflare Pages，或把以下文件上传到任意静态服务器：

```text
index.html  resume.html  404.html  css/  js/  assets/  work/  play/
site.webmanifest  robots.txt  .nojekyll
```

## 目录结构

```text
my-website/
├─ index.html                 # 首页
├─ resume.html                # 打印友好的一页简历
├─ 404.html                   # 自定义错误页
├─ work/
│  ├─ echo.html               # ECHO 案例
│  └─ portfolio.html          # 本站案例
├─ play/
│  └─ echo.html               # ECHO v0.2 可玩原型（单文件）
├─ css/style.css              # 设计变量 + 全部样式
├─ js/main.js                 # 主题、导航、入场、复制、阅读进度
├─ assets/
│  ├─ echo-cover.png          # 项目封面 / 截图
│  ├─ portfolio-cover.png
│  ├─ portfolio-mobile.png
│  ├─ og.png                  # 社交分享图
│  ├─ favicon.svg
│  ├─ icon-192.png
│  ├─ icon-512.png
│  └─ resume.pdf              # 由 resume.html 打印生成
├─ scripts/
│  ├─ make_assets.py          # 重新生成 OG 图与图标
│  └─ shoot.mjs               # 用 CDP 截图（可选）
├─ .github/workflows/pages.yml
├─ publish.ps1 / publish.cmd  # 一键替换 + 提交 + 推送
├─ DEPLOY.md                  # 更完整的部署与排错说明
├─ robots.txt
├─ site.webmanifest
├─ .nojekyll
└─ LICENSE
```

## 技术说明

- **设计系统**：颜色、间距、字体、圆角集中在 CSS 变量；深色模式只覆盖变量。
- **响应式**：1240px 容器，1080 / 900 / 640px 三个断点；项目、关于、时间线在窄屏变为单列。
- **可访问性**：跳转链接、语义化标题、`:focus-visible` 焦点环、`aria-expanded` /
  `aria-current`、`prefers-reduced-motion`；禁用 JS 时链接与内容仍可用。
- **性能**：无外部字体、无 CDN、无框架；图片设置宽高，非首屏图片懒加载。
- **部署**：相对路径 + GitHub Actions；`404.html` 与 `.nojekyll` 已就位。
- **隐私**：站内不包含学号、手机号或家庭住址；公开前请再检查一次。

## 重新生成图片 / 简历

```powershell
# 需要 Python + Pillow（仅生成图片时使用，不是网站运行依赖）
python scripts/make_assets.py

# 简历：打开 resume.html → 点击「打印 / 存为 PDF」→ 目标选择「另存为 PDF」
# 或用 Edge 无头模式：
msedge --headless=new --disable-gpu --print-to-pdf="assets/resume.pdf" "http://localhost:8080/resume.html"
```

## 许可

代码采用 [MIT License](LICENSE)；站内文字、项目截图与个人内容归袁崇闵所有。
