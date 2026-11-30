# 部署到 Linux 云服务器（Nginx）

线上地址：<http://119.91.220.77/>

服务器：腾讯云轻量应用服务器 Lighthouse · Ubuntu 24.04 · 2 核 2G · 广州

## 1. SSH 登录

```bash
ssh -i ~/.ssh/id_ed25519_server ubuntu@119.91.220.77
```

登录后确认系统与权限：

```bash
lsb_release -a
sudo -n true && echo SUDO_OK
```

## 2. 安装 Nginx

```bash
sudo apt-get update
sudo apt-get install -y nginx
nginx -v
systemctl status nginx --no-pager
```

## 3. 上传网站文件

本机执行：

```powershell
scp -r index.html resume.html 404.html css js assets work play `
  robots.txt sitemap.xml site.webmanifest `
  ubuntu@119.91.220.77:/tmp/site/
```

服务器执行：

```bash
sudo mkdir -p /var/www/personal-site
sudo cp -R /tmp/site/* /var/www/personal-site/
sudo chown -R www-data:www-data /var/www/personal-site
```

## 4. 配置 Nginx

创建 `/etc/nginx/sites-available/personal-site`：

```nginx
server {
    listen 80;
    listen [::]:80;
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

启用并检查：

```bash
sudo ln -sf /etc/nginx/sites-available/personal-site /etc/nginx/sites-enabled/personal-site
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
```

## 5. 验证

```bash
curl -I http://119.91.220.77/
```

浏览器打开：<http://119.91.220.77/>

## 6. 更新网站

```powershell
git add -A
git commit -m "update: ..."
git push
```

服务器：

```bash
cd /var/www/personal-site
git pull
sudo systemctl reload nginx
```

如果使用 `scp` 上传，则重新覆盖文件后执行：

```bash
sudo systemctl reload nginx
```

## 7. 防火墙

腾讯云 Lighthouse 控制台 → 实例 → 防火墙：

| 协议 | 端口 | 来源 |
| :--- | :--- | :--- |
| TCP | 22 | 0.0.0.0/0（或自己的 IP） |
| TCP | 80 | 0.0.0.0/0 |
| TCP | 443 | 0.0.0.0/0（绑定域名后再加） |

## 8. 常见问题

- **80 端口不通**：先确认 Lighthouse 防火墙放行 80，再确认 `systemctl status nginx`。
- **403 / 404**：检查 `/var/www/personal-site/index.html` 是否存在，`root` 是否写对。
- **改了文件不生效**：执行 `sudo systemctl reload nginx`，并强制刷新浏览器。
- **证书**：没有域名时不需要 HTTPS；绑定域名后再用 Certbot。
