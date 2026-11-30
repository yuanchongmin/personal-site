# 袁崇闵 · 个人作品集

**线上地址：<http://119.91.220.77/>**

一个面向求职的静态个人网站：项目案例、技能、经历、简历与联系方式。
纯 **HTML + CSS + JavaScript**，没有构建步骤、没有第三方运行时依赖，部署在
**Ubuntu 24.04 + Nginx** 云服务器上。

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

## 技术栈

- HTML5 / CSS3（Grid、Flex、响应式布局）
- 原生 JavaScript（主题切换、移动导航、阅读进度）
- CSS 变量设计系统 + 深色模式
- Git / GitHub（代码托管与提交记录）
- Ubuntu 24.04 + Nginx（静态部署）
- 无框架、无 CDN、无构建步骤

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
│  └─ echo.html               # ECHO v0.2 可玩原型
├─ css/style.css              # 设计变量 + 全部样式
├─ js/main.js                 # 主题、导航、入场、阅读进度
├─ assets/
│  ├─ echo-cover.png          # 项目封面 / 截图
│  ├─ portfolio-cover.png
│  ├─ portfolio-mobile.png
│  ├─ og.png                  # 社交分享图
│  ├─ favicon.svg
│  ├─ icon-192.png
│  ├─ icon-512.png
│  └─ resume.pdf              # 由 resume.html 打印生成
├─ deploy/
│  ├─ deploy.sh               # 服务器初始化脚本
│  ├─ deploy-to-server.ps1    # 本机上传并执行
│  └─ TENCENT-LIGHTHOUSE.md   # 腾讯云轻量服务器说明
├─ scripts/                   # 本地检查与截图工具（非运行依赖）
├─ robots.txt
├─ sitemap.xml
├─ site.webmanifest
├─ .nojekyll
└─ LICENSE
```

## 本地预览

不要直接双击 HTML（相对路径和锚点行为会和线上不同），启动一个静态服务器：

```powershell
cd .\my-website
python -m http.server 8080
```

然后打开 <http://localhost:8080>。

## 部署到 Linux 服务器

服务器：腾讯云轻量应用服务器 Lighthouse，Ubuntu 24.04，2 核 2G，公网 IP
`119.91.220.77`。

### 1. 安装 Nginx

```bash
sudo apt-get update
sudo apt-get install -y nginx
```

### 2. 上传网站文件

```bash
sudo mkdir -p /var/www/personal-site
scp -r index.html resume.html 404.html css js assets work play \
  robots.txt sitemap.xml site.webmanifest ubuntu@119.91.220.77:/tmp/site/
sudo cp -R /tmp/site/* /var/www/personal-site/
sudo chown -R www-data:www-data /var/www/personal-site
```

### 3. 配置 Nginx

```nginx
server {
    listen 80;
    server_name _;
    root /var/www/personal-site;
    index index.html;
    charset utf-8;

    error_page 404 /404.html;
    location = /404.html { internal; }

    location / {
        try_files $uri $uri/ =404;
    }

    location ~* \.(css|js|png|jpe?g|svg|pdf|ico|webmanifest)$ {
        expires 7d;
        add_header Cache-Control "public, max-age=604800";
        try_files $uri =404;
    }

    gzip on;
    gzip_types text/plain text/css application/javascript application/json image/svg+xml;
}
```

```bash
sudo ln -s /etc/nginx/sites-available/personal-site /etc/nginx/sites-enabled/personal-site
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
```

### 4. 验证

```bash
curl -I http://119.91.220.77/
```

浏览器打开 <http://119.91.220.77/>。

### 5. 版本更新

```powershell
# 本地修改后
git add -A
git commit -m "update: ..."
git push

# 服务器拉取后刷新 Nginx
git pull
sudo systemctl reload nginx
```

也可以重新上传文件，再执行 `sudo systemctl reload nginx`。

## 联系方式

当前使用 GitHub 作为公开联系入口：

```text
https://github.com/yuanchongmin
```

站内没有放置占位邮箱，避免上线后出现无法送达的地址。

## 说明

- 仓库：<https://github.com/yuanchongmin/personal-site>
- 线上地址不带 HTTPS；如果绑定域名，可以用 Certbot 配置证书。
- 站内文字、项目截图与个人内容归袁崇闵所有；代码采用 MIT License。
