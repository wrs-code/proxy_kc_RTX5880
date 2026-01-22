#!/bin/bash

# ================================================
# Jetson (ARM64) 离线安装包下载脚本
# 在 x86 系统上运行，下载所有 ARM64 资源
# 目标: Nvidia Jetson + Ubuntu 18.04
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   Jetson 离线安装包下载工具${NC}"
echo -e "${GREEN}   目标: ARM64 + Ubuntu 18.04${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 配置 (使用相对路径)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PARENT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOWNLOAD_DIR="$SCRIPT_DIR/offline-package"
SING_BOX_VERSION="1.9.7"  # 稳定版本，兼容 Ubuntu 18.04

echo -e "${YELLOW}配置信息:${NC}"
echo "  目标架构: ARM64 (aarch64)"
echo "  目标系统: Ubuntu 18.04 (Jetson)"
echo "  下载目录: $DOWNLOAD_DIR"
echo "  sing-box 版本: v$SING_BOX_VERSION"
echo ""

read -p "是否继续下载? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}已取消${NC}"
    exit 0
fi

# 创建下载目录
rm -rf "$DOWNLOAD_DIR"
mkdir -p "$DOWNLOAD_DIR"/{binaries,databases,configs}

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}开始下载 ARM64 离线资源包${NC}"
echo -e "${GREEN}========================================${NC}\n"

# ============================================
# 1. 下载 sing-box ARM64 二进制文件
# ============================================
echo -e "${YELLOW}[1/4] 下载 sing-box ARM64 二进制文件...${NC}"
echo -e "${BLUE}版本: v$SING_BOX_VERSION${NC}"

SING_BOX_URL="https://github.com/SagerNet/sing-box/releases/download/v${SING_BOX_VERSION}/sing-box-${SING_BOX_VERSION}-linux-arm64.tar.gz"
SING_BOX_FILE="$DOWNLOAD_DIR/binaries/sing-box-${SING_BOX_VERSION}-linux-arm64.tar.gz"

echo -e "${BLUE}下载地址: $SING_BOX_URL${NC}"

if wget -O "$SING_BOX_FILE" "$SING_BOX_URL" --progress=bar:force 2>&1; then
    echo -e "${GREEN}✓ sing-box ARM64 下载成功${NC}"

    # 解压并验证
    cd "$DOWNLOAD_DIR/binaries"
    tar -xzf "sing-box-${SING_BOX_VERSION}-linux-arm64.tar.gz"
    if [ -f "sing-box-${SING_BOX_VERSION}-linux-arm64/sing-box" ]; then
        echo -e "${GREEN}✓ 二进制文件验证成功${NC}"
        file "sing-box-${SING_BOX_VERSION}-linux-arm64/sing-box"
    fi
    cd - > /dev/null
else
    echo -e "${YELLOW}GitHub 下载失败，尝试使用镜像...${NC}"
    MIRROR_URL="https://ghproxy.com/$SING_BOX_URL"
    if wget -O "$SING_BOX_FILE" "$MIRROR_URL" --progress=bar:force 2>&1; then
        echo -e "${GREEN}✓ sing-box ARM64 下载成功 (镜像)${NC}"
        cd "$DOWNLOAD_DIR/binaries"
        tar -xzf "sing-box-${SING_BOX_VERSION}-linux-arm64.tar.gz"
        cd - > /dev/null
    else
        echo -e "${RED}✗ 下载失败！${NC}"
        exit 1
    fi
fi

# ============================================
# 2. 下载 GeoIP 数据库
# ============================================
echo -e "\n${YELLOW}[2/4] 下载 GeoIP 数据库...${NC}"

GEOIP_URL="https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db"
GEOIP_FILE="$DOWNLOAD_DIR/databases/geoip.db"

if wget -O "$GEOIP_FILE" "$GEOIP_URL" --progress=bar:force 2>&1; then
    echo -e "${GREEN}✓ geoip.db 下载成功${NC}"
    ls -lh "$GEOIP_FILE"
else
    echo -e "${YELLOW}尝试使用镜像...${NC}"
    if wget -O "$GEOIP_FILE" "https://ghproxy.com/$GEOIP_URL" --progress=bar:force 2>&1; then
        echo -e "${GREEN}✓ geoip.db 下载成功 (镜像)${NC}"
    else
        echo -e "${RED}✗ geoip.db 下载失败${NC}"
    fi
fi

# ============================================
# 3. 下载 GeoSite 数据库
# ============================================
echo -e "\n${YELLOW}[3/4] 下载 GeoSite 数据库...${NC}"

GEOSITE_URL="https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db"
GEOSITE_FILE="$DOWNLOAD_DIR/databases/geosite.db"

if wget -O "$GEOSITE_FILE" "$GEOSITE_URL" --progress=bar:force 2>&1; then
    echo -e "${GREEN}✓ geosite.db 下载成功${NC}"
    ls -lh "$GEOSITE_FILE"
else
    echo -e "${YELLOW}尝试使用镜像...${NC}"
    if wget -O "$GEOSITE_FILE" "https://ghproxy.com/$GEOSITE_URL" --progress=bar:force 2>&1; then
        echo -e "${GREEN}✓ geosite.db 下载成功 (镜像)${NC}"
    else
        echo -e "${RED}✗ geosite.db 下载失败${NC}"
    fi
fi

# ============================================
# 4. 复制配置文件
# ============================================
echo -e "\n${YELLOW}[4/4] 复制项目配置文件...${NC}"

cp -v "$PARENT_DIR"/*.json "$DOWNLOAD_DIR/configs/" 2>/dev/null || true
cp -v "$PARENT_DIR"/*.sh "$DOWNLOAD_DIR/configs/" 2>/dev/null || true
cp -v "$PARENT_DIR"/*.md "$DOWNLOAD_DIR/configs/" 2>/dev/null || true

# 检查 /etc/sing-box 配置
if [ -d "/etc/sing-box" ]; then
    echo -e "${YELLOW}复制系统配置...${NC}"
    sudo cp -r /etc/sing-box "$DOWNLOAD_DIR/configs/" 2>/dev/null || true
    sudo chown -R $(whoami):$(whoami) "$DOWNLOAD_DIR/configs/sing-box" 2>/dev/null || true
fi

echo -e "${GREEN}✓ 配置文件已复制${NC}"

# ============================================
# 5. 创建版本信息文件
# ============================================
echo -e "\n${YELLOW}创建版本信息文件...${NC}"

cat > "$DOWNLOAD_DIR/VERSION_INFO.txt" <<EOF
========================================
Sing-box Jetson 离线安装包
========================================

创建时间: $(date '+%Y-%m-%d %H:%M:%S')
创建系统: $(uname -a)

目标信息:
  - 架构: ARM64 (aarch64)
  - 系统: Ubuntu 18.04
  - 设备: Nvidia Jetson

软件版本:
  - sing-box: v${SING_BOX_VERSION}
  - GeoIP 数据库: $(date '+%Y-%m-%d')
  - GeoSite 数据库: $(date '+%Y-%m-%d')

文件列表:
$(cd "$DOWNLOAD_DIR" && find . -type f -exec ls -lh {} \; | awk '{print "  " $9 " - " $5}')

安装说明:
  1. 将整个 offline-package 文件夹传输到 Jetson 设备
  2. 在 Jetson 上运行: sudo ./install_offline.sh

========================================
EOF

echo -e "${GREEN}✓ 版本信息已创建${NC}"

# ============================================
# 6. 创建 Jetson 安装脚本
# ============================================
echo -e "\n${YELLOW}创建 Jetson 安装脚本...${NC}"

cat > "$DOWNLOAD_DIR/install_offline.sh" <<'INSTALL_SCRIPT'
#!/bin/bash

# ================================================
# Jetson 离线安装脚本
# 在 Nvidia Jetson (Ubuntu 18.04) 上运行
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   Sing-box Jetson 离线安装${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 检查架构
ARCH=$(uname -m)
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
    echo -e "${RED}错误: 当前架构为 $ARCH，不是 ARM64${NC}"
    exit 1
fi

echo -e "${GREEN}✓ 架构检查通过: $ARCH${NC}\n"

# 获取脚本目录
OFFLINE_DIR="$(cd "$(dirname "$0")" && pwd)"
INSTALL_DIR="$HOME/wrs/proxy"
CONFIG_DIR="/etc/sing-box"
SING_BOX_BIN="/usr/local/bin/sing-box"

echo -e "${YELLOW}安装路径:${NC}"
echo "  二进制文件: $SING_BOX_BIN"
echo "  配置目录: $CONFIG_DIR"
echo "  脚本目录: $INSTALL_DIR"
echo ""

read -p "是否继续安装? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 0
fi

echo -e "\n${YELLOW}[1/6] 检查依赖...${NC}"
# Ubuntu 18.04 可能需要更新 CA 证书
if ! dpkg -l | grep -q ca-certificates; then
    echo -e "${YELLOW}安装 ca-certificates...${NC}"
    sudo apt-get update
    sudo apt-get install -y ca-certificates
fi

echo -e "\n${YELLOW}[2/6] 安装 sing-box 二进制文件...${NC}"
SING_BOX_TAR=$(ls "$OFFLINE_DIR/binaries"/sing-box-*-linux-arm64.tar.gz | head -1)
if [ -z "$SING_BOX_TAR" ]; then
    echo -e "${RED}错误: 未找到 sing-box ARM64 安装包${NC}"
    exit 1
fi

cd /tmp
tar -xzf "$SING_BOX_TAR"
SING_BOX_DIR=$(ls -d sing-box-*-linux-arm64 | head -1)
sudo cp "$SING_BOX_DIR/sing-box" "$SING_BOX_BIN"
sudo chmod +x "$SING_BOX_BIN"
echo -e "${GREEN}✓ sing-box 已安装${NC}"

# 验证
echo -e "${BLUE}版本信息:${NC}"
"$SING_BOX_BIN" version

echo -e "\n${YELLOW}[3/6] 安装 GeoIP/GeoSite 数据库...${NC}"
sudo mkdir -p /var/lib/sing-box

if [ -f "$OFFLINE_DIR/databases/geoip.db" ]; then
    sudo cp "$OFFLINE_DIR/databases/geoip.db" /var/lib/sing-box/
    echo -e "${GREEN}✓ geoip.db 已安装${NC}"
else
    echo -e "${RED}✗ geoip.db 不存在${NC}"
fi

if [ -f "$OFFLINE_DIR/databases/geosite.db" ]; then
    sudo cp "$OFFLINE_DIR/databases/geosite.db" /var/lib/sing-box/
    echo -e "${GREEN}✓ geosite.db 已安装${NC}"
else
    echo -e "${RED}✗ geosite.db 不存在${NC}"
fi

ls -lh /var/lib/sing-box/

echo -e "\n${YELLOW}[4/6] 恢复配置文件...${NC}"

# 系统配置
if [ -d "$OFFLINE_DIR/configs/sing-box" ]; then
    sudo mkdir -p "$CONFIG_DIR"
    sudo cp -r "$OFFLINE_DIR/configs/sing-box"/* "$CONFIG_DIR/"
    echo -e "${GREEN}✓ 系统配置已恢复${NC}"
else
    echo -e "${YELLOW}⚠ 未找到系统配置，请手动配置${NC}"
fi

# 用户脚本
mkdir -p "$INSTALL_DIR"
if [ -d "$OFFLINE_DIR/configs" ]; then
    cp "$OFFLINE_DIR/configs"/*.sh "$INSTALL_DIR/" 2>/dev/null || true
    cp "$OFFLINE_DIR/configs"/*.json "$INSTALL_DIR/" 2>/dev/null || true
    cp "$OFFLINE_DIR/configs"/*.md "$INSTALL_DIR/" 2>/dev/null || true
    chmod +x "$INSTALL_DIR"/*.sh 2>/dev/null || true
    echo -e "${GREEN}✓ 用户脚本已恢复${NC}"
fi

echo -e "\n${YELLOW}[5/6] 配置 systemd 服务...${NC}"

sudo tee /etc/systemd/system/sing-box.service > /dev/null <<EOF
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

echo -e "\n${YELLOW}[6/6] 启动服务...${NC}"

# 验证配置
if sudo "$SING_BOX_BIN" check -c "$CONFIG_DIR/config.json"; then
    echo -e "${GREEN}✓ 配置文件验证通过${NC}"

    # 启动服务
    sudo systemctl enable sing-box
    sudo systemctl start sing-box
    sleep 2

    if sudo systemctl is-active --quiet sing-box; then
        echo -e "${GREEN}✓ sing-box 服务运行中${NC}"
    else
        echo -e "${RED}✗ 服务启动失败${NC}"
        sudo journalctl -u sing-box -n 20 --no-pager
        exit 1
    fi
else
    echo -e "${RED}✗ 配置文件验证失败${NC}"
    exit 1
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ 安装完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}服务状态:${NC}"
sudo systemctl status sing-box --no-pager
echo ""
echo -e "${YELLOW}测试代理:${NC}"
echo "  export http_proxy=http://127.0.0.1:12334"
echo "  curl https://www.google.com"
echo ""
echo -e "${YELLOW}管理脚本:${NC}"
echo "  cd $INSTALL_DIR"
echo "  ./proxy.sh"
echo ""
INSTALL_SCRIPT

chmod +x "$DOWNLOAD_DIR/install_offline.sh"
echo -e "${GREEN}✓ 安装脚本已创建${NC}"

# ============================================
# 7. 创建 README
# ============================================
cat > "$DOWNLOAD_DIR/README.txt" <<EOF
========================================
Sing-box Jetson 离线安装包
========================================

此离线包包含 Nvidia Jetson (ARM64 + Ubuntu 18.04) 所需的所有文件。

目录结构:
  binaries/   - sing-box ARM64 二进制文件
  databases/  - GeoIP 和 GeoSite 数据库
  configs/    - 配置文件和脚本

安装步骤:
  1. 将整个 offline-package 文件夹复制到 Jetson 设备
  2. cd offline-package
  3. sudo ./install_offline.sh

详细信息请查看: VERSION_INFO.txt

========================================
EOF

# ============================================
# 8. 打包
# ============================================
echo -e "\n${YELLOW}创建最终压缩包...${NC}"

cd "$SCRIPT_DIR"
FINAL_PACKAGE="jetson-singbox-offline-$(date +%Y%m%d_%H%M%S).tar.gz"
tar -czf "$FINAL_PACKAGE" offline-package/

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ 离线安装包创建完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}文件信息:${NC}"
ls -lh "$FINAL_PACKAGE"
echo ""
echo -e "${YELLOW}包含内容:${NC}"
tar -tzf "$FINAL_PACKAGE" | head -20
echo "..."
echo ""
echo -e "${YELLOW}下一步操作:${NC}"
echo "  1. 将文件传输到 Jetson:"
echo "     scp $FINAL_PACKAGE jetson@jetson-ip:~/"
echo ""
echo "  2. 在 Jetson 上解压:"
echo "     tar -xzf $(basename $FINAL_PACKAGE)"
echo ""
echo "  3. 运行安装:"
echo "     cd offline-package"
echo "     sudo ./install_offline.sh"
echo ""
echo -e "${BLUE}离线包位置: $SCRIPT_DIR/$FINAL_PACKAGE${NC}"
echo -e "${BLUE}文件夹位置: $DOWNLOAD_DIR${NC}"
echo ""
