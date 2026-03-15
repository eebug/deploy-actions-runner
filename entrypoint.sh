#!/bin/bash
set -e

# ==========================================
# 1. 启动 Xvfb 虚拟显示器 (无头 GUI 环境)
# ==========================================
echo "正在启动 Xvfb 虚拟显示器..."
export DISPLAY=:99
# 后台启动 Xvfb，分辨率设为 1920x1080
Xvfb :99 -ac -screen 0 1920x1080x24 > /dev/null 2>&1 &
echo "Xvfb 已启动，DISPLAY=$DISPLAY"

# ==========================================
# 2. 处理 Docker Socket 权限 (允许在内部运行 Docker)
# ==========================================
if [ -S /var/run/docker.sock ]; then
    echo "检测到 Docker Socket，正在赋予访问权限..."
    sudo chmod 666 /var/run/docker.sock
else
    echo "警告: 未检测到 /var/run/docker.sock，Docker 命令可能无法运行。"
fi

# ==========================================
# 3. 校验环境变量
# ==========================================
if [ -z "$REPO_URL" ] || [ -z "$RUNNER_TOKEN" ]; then
    echo "错误: 必须提供 REPO_URL 和 RUNNER_TOKEN 环境变量！"
    exit 1
fi

# 如果未提供 RUNNER_NAME，则默认使用主机名
RUNNER_NAME=${RUNNER_NAME:-$(hostname)}

# ==========================================
# 4. 配置 GitHub Actions Runner
# ==========================================
echo "正在配置 GitHub Actions Runner..."
# 如果之前有残留配置，先清理
if [ -f ".runner" ]; then
    echo "发现旧的配置，正在清理..."
    ./config.sh remove --token "$RUNNER_TOKEN" || true
fi

# 执行配置 (使用 --replace 允许覆盖同名 Runner，--unattended 无人值守模式)
./config.sh \
    --url "$REPO_URL" \
    --token "$RUNNER_TOKEN" \
    --name "$RUNNER_NAME" \
    --work "_work" \
    --unattended \
    --replace

# ==========================================
# 5. 启动 Runner
# ==========================================
echo "Runner 配置成功，正在启动..."
exec ./run.sh