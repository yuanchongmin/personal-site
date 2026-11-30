# 腾讯云轻量应用服务器（Lighthouse）部署指南

这个站是纯静态站，**2 核 2G、3M 带宽就足够**，不需要 GPU 或高配机型。
下面的配置按「个人作品集 + 少量访问」估算。

## 1. 购买时怎么选

| 选项 | 建议 |
| :--- | :--- |
| 产品 | 轻量应用服务器 Lighthouse |
| 地域 | 成都 / 重庆 / 广州（离你近）；没有备案域名就选**香港**或新加坡 |
| 镜像 | **Ubuntu 22.04 / 24.04 LTS**（不要选带宝塔的镜像，除非你已经在用宝塔） |
| 配置 | 2 核 2G / 40GB SSD / 3Mbps 起 |
| 时长 | 先买 1 个月试用，确认域名和备案再续费 |

> 中国大陆地域的服务器绑定域名并提供网站服务，通常需要 **ICP 备案**。
> 没有备案时，可以先用 `http://公网IP/` 访问，或选择香港/境外地域。

## 2. 购买后初始化

1. 在 Lighthouse 控制台重置 **root 密码**（或创建密钥）；
2. 打开 **防火墙**，放行：
   - `22`（SSH）
   - `80`（HTTP）
   - `443`（HTTPS，绑定域名后再开）
3. 记录 **公网 IP**。

## 3. 登录服务器

控制台点 **登录** 使用 OrcaTerm，或本机：

```powershell
ssh root@<公网IP>
```

## 4. 添加部署公钥（推荐）

在服务器上执行：

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJT2O+StclSAR2DagQGF87V9z0k/52LdZGfVmT3bn4Sp portfolio-server-deploy' >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

然后把公网 IP、SSH 用户名、系统版本发给部署方即可。

## 5. 一键部署

本机执行：

```powershell
cd .\my-website
.\deploy\deploy-to-server.ps1 -Server <公网IP> -User root
```

脚本会：

1. 上传 `dist/personal-site-static.tar.gz`；
2. 安装 Nginx；
3. 解压到 `/var/www/personal-site`；
4. 写入站点配置并重载 Nginx；
5. 访问 `http://<公网IP>/` 验证。

## 6. 域名与 HTTPS

1. 域名 A 记录解析到公网 IP；
2. 中国大陆服务器先完成 ICP 备案；
3. 在服务器上执行：

```bash
apt-get install -y certbot python3-certbot-nginx
certbot --nginx -d example.com -d www.example.com
```

或者给部署脚本加 `-Domain example.com`，自动尝试申请证书。

## 7. 安全提醒

- 不要把 root 密码、私钥、腾讯云 API 密钥发到聊天或提交到 Git；
- 只放行 22 / 80 / 443，不要开放数据库端口；
- 定期 `apt-get update && apt-get upgrade`；
- 静态站不需要数据库，攻击面很小，但仍建议关闭密码登录、只留 SSH 密钥。
