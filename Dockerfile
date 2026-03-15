# =============================================================================
# Debian 13 + GitHub Actions Runner - Production Ready Image
# =============================================================================

FROM debian:13

# 环境变量：非交互式安装 + Runner 版本
ENV DEBIAN_FRONTEND=noninteractive
ENV RUNNER_VERSION=2.332.0

# ============================================================================
# 第一层：系统依赖 + 用户权限 + 清理缓存（合并为单层，大幅减小镜像体积）
# ============================================================================
RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        # === 核心工具 ===
        curl jq git sudo xvfb ca-certificates \
        # === GUI 依赖（用于 Electron/UI 测试）===
        libgtk-3-0 libnotify-dev libnss3 libxss1 \
        libasound2 libgbm1 libx11-xcb1 \
        # === Docker-in-Docker 支持 ===
        docker.io \
        # === .NET 6.0 运行时依赖（手动补齐，绕过 Debian 13 兼容问题）===
        libicu-dev libssl-dev libgssapi-krb5-2 zlib1g && \
    # === 创建非 root 用户 ===
    useradd -m -s /bin/bash runner && \
    echo "runner ALL=(ALL) NOPASSWD: ALL" >> /etc/sudoers && \
    # === 执行 Runner 官方依赖脚本（以防遗漏）===
    /actions-runner/bin/installdependencies.sh 2>/dev/null || true && \
    # === 彻底清理所有缓存和冗余文件 ===
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* \
           /var/cache/apt/archives/*.deb \
           /var/cache/apt/archives/partial/*.deb \
           /usr/share/doc \
           /usr/share/man \
           /usr/share/locale/?? \
           /usr/share/locale/??_?? \
           /var/log/* \
           /tmp/*

# ============================================================================
# 第二层：工作目录 + 下载安装 Runner
# ============================================================================
WORKDIR /actions-runner

RUN ARCH=$(uname -m) && \
    case "$ARCH" in \
        x86_64)   RUNNER_ARCH="x64" ;; \
        aarch64|arm64) RUNNER_ARCH="arm64" ;; \
        *) echo "❌ 不支持的架构: $ARCH" && exit 1 ;; \
    esac && \
    echo "📦 检测到架构: $RUNNER_ARCH, 正在下载 Runner v${RUNNER_VERSION}..." && \
    curl -fsSL "https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-linux-${RUNNER_ARCH}-${RUNNER_VERSION}.tar.gz" | tar xz && \
    # 执行依赖脚本
    ./bin/installdependencies.sh 2>/dev/null || true && \
    # 修正权限
    chown -R runner:runner /actions-runner

# ============================================================================
# 第三层：启动脚本
# ============================================================================
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh && chown runner:runner /entrypoint.sh

# ============================================================================
# 运行配置：切换用户 + 入口点
# ============================================================================
USER runner
ENTRYPOINT ["/entrypoint.sh"]