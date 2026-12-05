# 迁移 / 恢复整站

目标：换服务器后一次恢复到位，**节点不重装、agent 不改、用户无感**。

## 恢复包里必须有什么

| 文件 | 少了会怎样 |
|---|---|
| 数据库 dump（`pg_dump -Fc`） | 数据全丢 |
| `.env`（`ENCRYPTION_KEY`、`JWT_SECRET`、DB/Redis 密码） | 加密字段解不开：agent 全 401、Turnstile 失效、bot/SMTP/支付密钥作废 |
| `server/certs/client.crt` + `client.key` | 所有节点 `403 not authorized`，实例创建/状态同步全废 |
| `/etc/cloudflared/incudal.yml` + 隧道凭据 | 域名回不来 |
| `/srv/incudal-backups/.secrets.pass` | 以后备份里的密钥包无法解密 |

## 步骤

```bash
# 1. 新机器
curl -fsSL https://get.docker.com | sh

# 2. 上传迁移包并解包
tar xzf incudal-migrate-<ts>.tar.gz -C /root
cd /root/incudal-migrate-<ts>

# 3. 一键恢复（换域名就加参数）
bash restore.sh
```

脚本动作：检查环境 → 克隆源码到 `/opt/incudal` → 落 `.env`/证书/隧道凭据 →
起 db/redis → `pg_restore` → 起 app 等健康检查 → 装 cloudflared 并起 systemd → 恢复备份配置 →
公网 `/api/health` 验证。

## 恢复后自检

```bash
curl -s http://127.0.0.1:3000/api/health
systemctl status cloudflared-incudal --no-pager
curl -s -o /dev/null -w '%{http_code}\n' https://<域名>/api/health
docker compose -f /opt/incudal/docker-compose.yml exec -T db psql -U incudal -d incudal \
  -c "select (select count(*) from hosts) hosts,(select count(*) from instances) inst,(select count(*) from users) users;"
curl -sk -m 8 --cert /opt/incudal/server/certs/client.crt \
  --key /opt/incudal/server/certs/client.key -o /dev/null -w '%{http_code}\n' \
  https://<节点IP>:8443/1.0/instances     # 期望 200，不是 403
```

## 切换顺序

1. 新机恢复完成、本机 `/api/health` 200
2. 新机隧道连上（同一个 tunnel ID，DNS 无需改）
3. **停掉旧机的 `cloudflared-incudal`**（两个实例同时连会分流）
4. 观察 24h，旧机再关

## 常见故障对照

| 现象 | 原因 | 处理 |
|---|---|---|
| 节点状态正常但创建实例失败 / 日志 `not authorized` | 面板证书不被节点信任 | `scripts/fix-incus-trust.sh` 在每台节点跑一次 |
| agent 全 401，日志 `Decryption failed` | `ENCRYPTION_KEY` 与库不匹配 | 用备份里的 `.env`，不要重新生成 |
| 登录时报 Turnstile 失败 | secret 是旧 key 加密的 | 后台重新填 secret（会用当前 key 加密） |
| `/api/health` 200 但域名 521 | 源站无入站 | 走 Tunnel，不要指望 A 记录直连 |
