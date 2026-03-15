# deploy-actions-runner

> 快速配置仓库级别 actions runner 自托管服务

- 支持架构：amd64，arm64
- 特点：快速部署，不会对宿主机环境造成污染
- 配置建议：2c2g 起，如果仓库脚本还要跑docker，那需要 2c4g 起步


## 使用方法

```
docker run -d \
  --name my-actions-runner \
  --restart always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -e REPO_URL="https://github.com/你的用户名/你的仓库名" \
  -e RUNNER_TOKEN="RUNNER_TOKEN" \
  -e RUNNER_NAME="给宿主机备注个名字" \
  ghcr.io/eebug/deploy-actions-runner:latest
```