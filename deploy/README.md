# 部署到轻量云服务器

这个目录是给 Ubuntu/Debian 或 RHEL 系轻量云服务器用的部署包。

## 文件

- `deploy.sh`：安装 Nginx、解压站点、写入配置并重载。
- `../dist/personal-site-static.tar.gz`：已经打包好的静态站点（不含 `.git`）。

## 前提

- 服务器有公网 IP，安全组/防火墙放行 **80**（有域名并配置 HTTPS 时再放行 **443**）。
- 能以 `root`（或 sudo）登录。
- 系统是 Ubuntu / Debian / CentOS / Rocky / AlmaLinux 之一。

## 步骤

1. 上传两个文件到服务器：

   ```bash
   scp dist/personal-site-static.tar.gz deploy/deploy.sh root@<服务器IP>:/tmp/
   ```

2. 登录服务器并执行：

   ```bash
   ssh root@<服务器IP>
   bash /tmp/deploy.sh /tmp/personal-site-static.tar.gz
   ```

3. 浏览器打开：

   ```text
   http://<服务器IP>/
   ```

## 绑定域名 + HTTPS

有域名后，把 `/etc/nginx/sites-available/personal-site` 里的
`server_name _;` 改成你的域名，然后：

```bash
apt-get install -y certbot python3-certbot-nginx
certbot --nginx -d example.com -d www.example.com
```

## 注意

- 不要在聊天里发送服务器密码；更推荐把 SSH 公钥加到服务器的
  `~/.ssh/authorized_keys`，再用密钥登录。
- 如果服务器使用宝塔面板，请不要运行 `deploy.sh` 安装第二套 Nginx；
  直接把 `personal-site-static.tar.gz` 解压到宝塔站点根目录即可。
