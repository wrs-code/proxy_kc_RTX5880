#!/bin/bash

# ================================================
# Sing-box Jetson 完全离线安装脚本
# 优先使用本地 src 资源，国内镜像作为备选
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   Sing-box Jetson 离线安装${NC}"
echo -e "${GREEN}   优先使用本地资源${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 配置 (使用相对路径)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$SCRIPT_DIR/src"
PARENT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

INSTALL_DIR="$HOME/wrs/proxy"
CONFIG_DIR="/etc/sing-box"
SYSTEMD_SERVICE="/etc/systemd/system/sing-box.service"
SING_BOX_BIN="/usr/local/bin/sing-box"
SING_BOX_VERSION="1.9.7"

# 国内镜像列表 (备选)
MIRRORS=(
    "https://ghproxy.com/https://github.com"
    "https://mirror.ghproxy.com/https://github.com"
    "https://gh.api.99988866.xyz/https://github.com"
    "https://github.moeyy.xyz/https://github.com"
    "https://hub.gitmirror.com/https://github.com"
)

echo -e "${YELLOW}安装配置:${NC}"
echo "  脚本目录: $SCRIPT_DIR"
echo "  资源目录: $SRC_DIR"
echo "  目标路径: $INSTALL_DIR"
echo "  sing-box 版本: v$SING_BOX_VERSION"
echo ""

# 检查架构
ARCH=$(uname -m)
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
    echo -e "${YELLOW}⚠ 警告: 当前架构为 $ARCH，不是 ARM64${NC}"
    read -p "是否继续? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    echo -e "${GREEN}✓ 检测到 ARM64 架构: $ARCH${NC}"
fi

# 检测 Jetson
if [ -f /etc/nv_tegra_release ]; then
    echo -e "${GREEN}✓ 检测到 Nvidia Jetson 设备${NC}"
    cat /etc/nv_tegra_release
fi

echo ""
read -p "是否继续安装? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 0
fi

# ============================================
# 辅助函数: 从镜像下载
# ============================================
download_with_mirror() {
    local url="$1"
    local output="$2"
    local filename=$(basename "$url")

    echo -e "${YELLOW}尝试从国内镜像下载: $filename${NC}"

    for mirror in "${MIRRORS[@]}"; do
        local mirror_url="${url/https:\/\/github.com/$mirror}"
        echo -e "${BLUE}尝试镜像: $mirror${NC}"

        if wget -O "$output" "$mirror_url" --timeout=30 --tries=2 2>&1 | grep -q "saved"; then
            echo -e "${GREEN}✓ 下载成功 (镜像)${NC}"
            return 0
        fi
    done

    echo -e "${RED}✗ 所有镜像均失败${NC}"
    return 1
}

# ============================================
# 1. 安装依赖
# ============================================
echo -e "\n${YELLOW}[1/7] 检查系统依赖...${NC}"

# Ubuntu 18.04 可能需要更新 CA 证书
if ! dpkg -l | grep -q ca-certificates; then
    echo -e "${YELLOW}安装 ca-certificates...${NC}"
    sudo apt-get update
    sudo apt-get install -y ca-certificates
fi

# ============================================
# 2. 安装 sing-box 二进制
# ============================================
echo -e "\n${YELLOW}[2/7] 安装 sing-box ARM64 二进制...${NC}"

LOCAL_TARBALL="$SRC_DIR/binaries/sing-box-${SING_BOX_VERSION}-linux-arm64.tar.gz"

if [ -f "$LOCAL_TARBALL" ]; then
    echo -e "${GREEN}✓ 使用本地文件: $LOCAL_TARBALL${NC}"
    SING_BOX_TAR="$LOCAL_TARBALL"
else
    echo -e "${YELLOW}⚠ 本地文件不存在，尝试下载...${NC}"
    DOWNLOAD_URL="https://github.com/SagerNet/sing-box/releases/download/v${SING_BOX_VERSION}/sing-box-${SING_BOX_VERSION}-linux-arm64.tar.gz"
    TEMP_TAR="/tmp/sing-box-${SING_BOX_VERSION}-linux-arm64.tar.gz"

    if ! download_with_mirror "$DOWNLOAD_URL" "$TEMP_TAR"; then
        echo -e "${RED}✗ 下载失败！${NC}"
        echo -e "${YELLOW}请手动下载并放置到: $SRC_DIR/binaries/${NC}"
        exit 1
    fi

    SING_BOX_TAR="$TEMP_TAR"
fi

# 解压并安装
cd /tmp
tar -xzf "$SING_BOX_TAR"
SING_BOX_DIR=$(ls -d sing-box-*-linux-arm64 2>/dev/null | head -1)

if [ -z "$SING_BOX_DIR" ] || [ ! -f "$SING_BOX_DIR/sing-box" ]; then
    echo -e "${RED}✗ 解压失败或二进制文件不存在${NC}"
    exit 1
fi

sudo cp "$SING_BOX_DIR/sing-box" "$SING_BOX_BIN"
sudo chmod +x "$SING_BOX_BIN"
echo -e "${GREEN}✓ sing-box 已安装到 $SING_BOX_BIN${NC}"

# 验证
echo -e "${BLUE}版本信息:${NC}"
"$SING_BOX_BIN" version

rm -rf sing-box-* 2>/dev/null || true
cd - > /dev/null

# ============================================
# 3. 安装 GeoIP 数据库
# ============================================
echo -e "\n${YELLOW}[3/7] 安装 GeoIP 数据库...${NC}"

LOCAL_GEOIP="$SRC_DIR/databases/geoip.db"
sudo mkdir -p /var/lib/sing-box

if [ -f "$LOCAL_GEOIP" ]; then
    echo -e "${GREEN}✓ 使用本地 GeoIP: $LOCAL_GEOIP${NC}"
    sudo cp "$LOCAL_GEOIP" /var/lib/sing-box/
    echo -e "${GREEN}✓ geoip.db 已安装${NC}"
else
    echo -e "${YELLOW}⚠ 本地 geoip.db 不存在，尝试下载...${NC}"
    GEOIP_URL="https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db"

    if download_with_mirror "$GEOIP_URL" "/tmp/geoip.db"; then
        sudo cp /tmp/geoip.db /var/lib/sing-box/
        echo -e "${GREEN}✓ geoip.db 已下载并安装${NC}"
        rm -f /tmp/geoip.db
    else
        echo -e "${RED}✗ geoip.db 下载失败！${NC}"
        echo -e "${YELLOW}将继续安装，但规则模式可能无法使用${NC}"
    fi
fi

# ============================================
# 4. 安装 GeoSite 数据库
# ============================================
echo -e "\n${YELLOW}[4/7] 安装 GeoSite 数据库...${NC}"

LOCAL_GEOSITE="$SRC_DIR/databases/geosite.db"

if [ -f "$LOCAL_GEOSITE" ]; then
    echo -e "${GREEN}✓ 使用本地 GeoSite: $LOCAL_GEOSITE${NC}"
    sudo cp "$LOCAL_GEOSITE" /var/lib/sing-box/
    echo -e "${GREEN}✓ geosite.db 已安装${NC}"
else
    echo -e "${YELLOW}⚠ 本地 geosite.db 不存在，尝试下载...${NC}"
    GEOSITE_URL="https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db"

    if download_with_mirror "$GEOSITE_URL" "/tmp/geosite.db"; then
        sudo cp /tmp/geosite.db /var/lib/sing-box/
        echo -e "${GREEN}✓ geosite.db 已下载并安装${NC}"
        rm -f /tmp/geosite.db
    else
        echo -e "${RED}✗ geosite.db 下载失败！${NC}"
        echo -e "${YELLOW}将继续安装，但规则模式可能无法使用${NC}"
    fi
fi

echo -e "${BLUE}数据库文件:${NC}"
ls -lh /var/lib/sing-box/

# ============================================
# 5. 恢复配置文件
# ============================================
echo -e "\n${YELLOW}[5/7] 恢复配置文件...${NC}"

# 检查是否有打包的配置
if [ -d "$SCRIPT_DIR/configs/sing-box" ]; then
    sudo mkdir -p "$CONFIG_DIR"
    sudo cp -r "$SCRIPT_DIR/configs/sing-box"/* "$CONFIG_DIR/"
    echo -e "${GREEN}✓ 系统配置已恢复${NC}"
elif [ -d "$PARENT_DIR/sing-box" ]; then
    sudo mkdir -p "$CONFIG_DIR"
    sudo cp -r "$PARENT_DIR/sing-box"/* "$CONFIG_DIR/"
    echo -e "${GREEN}✓ 系统配置已恢复 (父目录)${NC}"
else
    echo -e "${YELLOW}⚠ 未找到系统配置目录${NC}"

    # 查找 config.json
    CONFIG_FOUND=false
    for cfg in "$SCRIPT_DIR/configs"/*.json "$PARENT_DIR"/*.json; do
        if [ -f "$cfg" ] && grep -q "inbounds" "$cfg" 2>/dev/null; then
            sudo mkdir -p "$CONFIG_DIR"
            sudo cp "$cfg" "$CONFIG_DIR/config.json"
            echo -e "${GREEN}✓ 使用配置: $cfg${NC}"
            CONFIG_FOUND=true
            break
        fi
    done

    if [ "$CONFIG_FOUND" = false ]; then
        echo -e "${RED}✗ 未找到有效的配置文件！${NC}"
        echo -e "${YELLOW}请手动配置 $CONFIG_DIR/config.json${NC}"
        exit 1
    fi
fi

# 恢复用户脚本
mkdir -p "$INSTALL_DIR"
for file in "$PARENT_DIR"/*.sh "$PARENT_DIR"/*.json "$PARENT_DIR"/*.md; do
    if [ -f "$file" ]; then
        cp "$file" "$INSTALL_DIR/" 2>/dev/null || true
    fi
done
chmod +x "$INSTALL_DIR"/*.sh 2>/dev/null || true
echo -e "${GREEN}✓ 用户脚本已恢复到 $INSTALL_DIR${NC}"

# ============================================
# 6. 配置 systemd 服务
# ============================================
echo -e "\n${YELLOW}[6/7] 配置 systemd 服务...${NC}"

sudo tee "$SYSTEMD_SERVICE" > /dev/null <<EOF
[Unit]
Description=sing-box service
Documentation=https://sing-box.sagernet.org
After=network.target nss-lookup.target

[Service]
Type=simple
ExecStart=$SING_BOX_BIN run -c $CONFIG_DIR/config.json
Restart=on-failure
RestartSec=5s
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
echo -e "${GREEN}✓ systemd 服务已配置${NC}"

# ============================================
# 7. 启动服务
# ============================================
echo -e "\n${YELLOW}[7/7] 启动 sing-box 服务...${NC}"

# 验证配置
echo -e "${BLUE}验证配置文件...${NC}"
if sudo "$SING_BOX_BIN" check -c "$CONFIG_DIR/config.json"; then
    echo -e "${GREEN}✓ 配置文件验证通过${NC}"
else
    echo -e "${RED}✗ 配置文件验证失败！${NC}"
    echo -e "${YELLOW}请检查配置文件: $CONFIG_DIR/config.json${NC}"
    exit 1
fi

# 启动服务
sudo systemctl enable sing-box
sudo systemctl start sing-box
sleep 3

if sudo systemctl is-active --quiet sing-box; then
    echo -e "${GREEN}✓ sing-box 服务运行中${NC}"
else
    echo -e "${RED}✗ 服务启动失败${NC}"
    echo -e "${YELLOW}查看错误日志:${NC}"
    sudo journalctl -u sing-box -n 30 --no-pager
    exit 1
fi

# ============================================
# 安装完成
# ============================================
echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ 安装完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}安装信息:${NC}"
echo "  sing-box: $SING_BOX_BIN"
echo "  配置: $CONFIG_DIR/config.json"
echo "  数据库: /var/lib/sing-box/"
echo "  管理脚本: $INSTALL_DIR/proxy.sh"
echo ""
echo -e "${YELLOW}服务状态:${NC}"
sudo systemctl status sing-box --no-pager -l
echo ""
echo -e "${YELLOW}测试代理:${NC}"
echo "  export http_proxy=http://127.0.0.1:12334"
echo "  curl https://www.google.com"
echo "  curl https://api.ipify.org"
echo ""
echo -e "${YELLOW}管理命令:${NC}"
echo "  cd $INSTALL_DIR && ./proxy.sh  # 交互式管理"
echo "  sudo systemctl status sing-box  # 查看状态"
echo "  sudo journalctl -u sing-box -f  # 查看日志"
echo ""
echo -e "${BLUE}资源来源:${NC}"
if [ -f "$LOCAL_TARBALL" ]; then
    echo "  ✓ sing-box: 本地文件 (离线)"
else
    echo "  ↓ sing-box: 在线下载"
fi
if [ -f "$LOCAL_GEOIP" ]; then
    echo "  ✓ GeoIP: 本地文件 (离线)"
else
    echo "  ↓ GeoIP: 在线下载"
fi
if [ -f "$LOCAL_GEOSITE" ]; then
    echo "  ✓ GeoSite: 本地文件 (离线)"
else
    echo "  ↓ GeoSite: 在线下载"
fi
echo ""
