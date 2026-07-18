# 01. 部署 Skill Directory 服务

## 1. 部署结果

部署完成后会有一个容器：

```text
dify-skill-directory
```

它加入 Dify 的 Docker 网络，网络内地址固定使用：

```text
http://skill-directory:8080
```

Compose 没有 `ports` 配置，因此服务不会直接暴露到宿主机或公网。

## 2. 检查 Docker 权限

先执行：

```bash
docker info
docker compose version
```

如果提示无权访问 `/var/run/docker.sock`，先尝试刷新已有 sudo 凭据：

```bash
sudo -v
sudo docker info
```

之后本仓库脚本会自动使用 `sudo docker`。如果你没有 sudo 密码，也不在 `docker` 用户组，只能让服务器管理员执行以下其中一种操作：

```text
1. 代为部署容器；或
2. 把你的账号加入 docker 用户组，然后重新登录。
```

加入 `docker` 用户组等同于给予很高的主机权限，不应在不理解风险时自行要求开放。

## 3. 找到 Dify 网络

自动检测：

```bash
API_ID=$(docker ps --filter label=com.docker.compose.service=api -q | head -n 1)
docker inspect "$API_ID" \
  --format '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}'
```

也可以直接查看：

```bash
docker network ls
```

常见名称类似 `docker_default`，但必须以实际输出为准。

## 4. 下载并初始化

```bash
git clone https://github.com/pineapple880066/dify-skill-directory.git
cd dify-skill-directory
chmod +x deploy.sh scripts/*.sh
./deploy.sh init
```

指定网络：

```bash
./deploy.sh init docker_default
```

`init` 只在 `.env` 不存在时创建配置，不会覆盖现有 Key。文件权限由 `umask 077` 限制。

查看配置时不要把 Key 发到群聊或提交到 Git：

```bash
sed -n '1,20p' .env
```

## 5. 准备 Skill 目录

每个 Skill 可以是一个目录或一个 ZIP：

```text
/home/your-user/private-data/dify-skills/
├── employee-handbook/
│   ├── SKILL.md
│   └── references/
│       └── attendance.md
├── access-request.zip
└── _skill_adapters.yaml
```

编辑 `.env`：

```dotenv
SKILLS_HOST_PATH=/home/your-user/private-data/dify-skills
```

建议限制宿主机目录权限：

```bash
chmod 700 /home/your-user/private-data/dify-skills
find /home/your-user/private-data/dify-skills -type f -exec chmod 600 {} \;
```

容器内仍然以只读方式挂载。

## 6. 构建、启动、验证

```bash
./deploy.sh up
./deploy.sh verify
```

成功时 `verify` 会返回类似：

```json
{
  "ok": true,
  "skills_root": "skills",
  "skill_count": 3,
  "invalid_package_count": 0,
  "invalid_packages": []
}
```

查看容器：

```bash
docker ps --filter name=dify-skill-directory
docker inspect dify-skill-directory --format '{{json .State.Health}}'
docker inspect dify-skill-directory --format '{{json .NetworkSettings.Networks}}'
```

## 7. 修改 Skill 后是否重启

不需要。服务每次请求都会重新扫描只读目录。

修改 `.env`、镜像代码或宿主机挂载路径后，需要：

```bash
./deploy.sh up
./deploy.sh verify
```

## 8. 查看 Key 和日志

```bash
./deploy.sh show-key
./deploy.sh logs
```

只把 Key 填入 Dify Provider 或 Custom Tool 的秘密鉴权配置，不要把它放进开始节点、LLM 提示词或用户可见变量。

## 9. 更新版本

更新前保留自己的 `.env` 和 Skill 目录。仓库本身不写 Skill 数据，因此没有数据库迁移：

```bash
git pull --ff-only
./deploy.sh up
./deploy.sh verify
```

更新插件代码时，还要在 Dify 中安装新 Release 的 `.difypkg`。

## 10. 停止服务

```bash
./deploy.sh down
```

这只停止并删除 Compose 容器和网络连接，不删除宿主机 Skill 文件。
