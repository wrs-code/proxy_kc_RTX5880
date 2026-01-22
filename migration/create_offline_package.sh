#!/bin/bash

# ================================================
# 创建 Jetson 完全离线安装包
# 包含所有本地下载的资源
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   创建 Jetson 离线安装包${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 配置 (使用相对路径)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PARENT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PACKAGE_NAME="jetson-singbox-offline-$(date +%Y%m%d_%H%M%S).tar.gz"

echo -e "${YELLOW}打包配置:${NC}"
echo "  脚本目录: $SCRIPT_DIR"
echo "  父目录: $PARENT_DIR"
echo "  输出文件: $PACKAGE_NAME"
echo ""

# 检查必需的资源
echo -e "${YELLOW}检查本地资源...${NC}"

MISSING=0

# 检查 sing-box
if [ -f "$SCRIPT_DIR/src/binaries/sing-box-1.9.7-linux-arm64.tar.gz" ]; then
    echo -e "${GREEN}✓ sing-box ARM64 (本地)${NC}"
else
    echo -e "${RED}✗ sing-box ARM64 缺失${NC}"
    MISSING=$((MISSING + 1))
fi

# 检查 GeoIP
if [ -f "$SCRIPT_DIR/src/databases/geoip.db" ]; then
    echo -e "${GREEN}✓ GeoIP 数据库 (本地)${NC}"
else
    echo -e "${YELLOW}⚠ GeoIP 数据库缺失 (将在 Jetson 上下载)${NC}"
fi

# 检查 GeoSite
if [ -f "$SCRIPT_DIR/src/databases/geosite.db" ]; then
    echo -e "${GREEN}✓ GeoSite 数据库 (本地)${NC}"
else
    echo -e "${YELLOW}⚠ GeoSite 数据库缺失 (将在 Jetson 上下载)${NC}"
fi

# 检查配置文件
if ls "$PARENT_DIR"/*.json >/dev/null 2>&1; then
    echo -e "${GREEN}✓ 配置文件 ($(ls -1 "$PARENT_DIR"/*.json | wc -l) 个)${NC}"
else
    echo -e "${YELLOW}⚠ 未找到配置文件${NC}"
fi

# 检查管理脚本
if [ -f "$PARENT_DIR/proxy.sh" ]; then
    echo -e "${GREEN}✓ 管理脚本 proxy.sh${NC}"
else
    echo -e "${YELLOW}⚠ 未找到 proxy.sh${NC}"
fi

if [ $MISSING -gt 0 ]; then
    echo -e "\n${RED}错误: 缺少 $MISSING 个必需文件！${NC}"
    echo -e "${YELLOW}请运行以下命令下载资源:${NC}"
    echo "  cd $SCRIPT_DIR"
    echo "  ./download_resources.sh"
    exit 1
fi

echo ""
read -p "是否开始打包? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 0
fi

# 创建临时目录
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

PACKAGE_DIR="$TEMP_DIR/jetson-install"

echo -e "\n${YELLOW}[1/5] 准备打包目录...${NC}"
mkdir -p "$PACKAGE_DIR"/{src/binaries,src/databases,configs}

# 复制 src 资源
echo -e "${YELLOW}[2/5] 复制本地资源...${NC}"

if [ -d "$SCRIPT_DIR/src" ]; then
    cp -rv "$SCRIPT_DIR/src"/* "$PACKAGE_DIR/src/"
    echo -e "${GREEN}✓ src 资源已复制${NC}"
fi

# 复制配置文件
echo -e "\n${YELLOW}[3/5] 复制配置文件...${NC}"

cp -v "$PARENT_DIR"/*.json "$PACKAGE_DIR/configs/" 2>/dev/null || true
cp -v "$PARENT_DIR"/*.sh "$PACKAGE_DIR/configs/" 2>/dev/null || true
cp -v "$PARENT_DIR"/*.md "$PACKAGE_DIR/configs/" 2>/dev/null || true

# 如果有系统配置
if [ -d "/etc/sing-box" ]; then
    echo -e "${YELLOW}复制系统配置...${NC}"
    sudo cp -r /etc/sing-box "$PACKAGE_DIR/configs/" 2>/dev/null || true
    sudo chown -R $(whoami):$(whoami) "$PACKAGE_DIR/configs/sing-box" 2>/dev/null || true
fi

echo -e "${GREEN}✓ 配置文件已复制${NC}"

# 复制安装脚本
echo -e "\n${YELLOW}[4/5] 复制安装脚本...${NC}"

cp -v "$SCRIPT_DIR/offline_install.sh" "$PACKAGE_DIR/"
chmod +x "$PACKAGE_DIR/offline_install.sh"

# 创建说明文件
cat > "$PACKAGE_DIR/README.txt" <<'EOF'
========================================
Sing-box Jetson 离线安装包
========================================

此离线包包含所有 ARM64 资源，无需 Jetson 联网即可安装。

安装步骤:
  1. 将此文件夹传输到 Jetson 设备
  2. cd jetson-install
  3. ./offline_install.sh

包含内容:
  src/binaries/    - sing-box ARM64 二进制
  src/databases/   - GeoIP 和 GeoSite 数据库
  configs/         - 配置文件和管理脚本
  offline_install.sh - 安装脚本

特性:
  ✓ 完全离线安装
  ✓ 自动检测本地资源
  ✓ 国内镜像备选
  ✓ 适配 Ubuntu 18.04

系统要求:
  - Nvidia Jetson (任何型号)
  - Ubuntu 18.04 / 20.04
  - ARM64 架构

========================================
EOF

cat > "$PACKAGE_DIR/VERSION.txt" <<EOF
安装包信息
========================================

创建时间: $(date '+%Y-%m-%d %H:%M:%S')
创建系统: $(uname -a)

目标环境:
  设备: Nvidia Jetson
  系统: Ubuntu 18.04
  架构: ARM64 (aarch64)

软件版本:
  sing-box: v1.9.7
  GeoIP: $(date -r "$SCRIPT_DIR/src/databases/geoip.db" '+%Y-%m-%d' 2>/dev/null || echo "N/A")
  GeoSite: $(date -r "$SCRIPT_DIR/src/databases/geosite.db" '+%Y-%m-%d' 2>/dev/null || echo "N/A")

文件清单:
$(cd "$PACKAGE_DIR" && find . -type f -exec ls -lh {} \; | awk '{print $9 " - " $5}')

========================================
EOF

echo -e "${GREEN}✓ 安装脚本和说明已复制${NC}"

# 打包
echo -e "\n${YELLOW}[5/5] 创建压缩包...${NC}"

cd "$TEMP_DIR"
tar -czf "$SCRIPT_DIR/$PACKAGE_NAME" jetson-install/

cd - > /dev/null

# 完成
echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ 离线安装包创建完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}文件信息:${NC}"
ls -lh "$SCRIPT_DIR/$PACKAGE_NAME"
echo ""
echo -e "${YELLOW}包含内容:${NC}"
tar -tzf "$SCRIPT_DIR/$PACKAGE_NAME" | head -20
echo "..."
echo ""
echo -e "${YELLOW}传输到 Jetson:${NC}"
echo "  方式1 (网络): scp $PACKAGE_NAME jetson@jetson-ip:~/"
echo "  方式2 (U盘): 复制到 U盘，在 Jetson 上挂载"
echo ""
echo -e "${YELLOW}在 Jetson 上安装:${NC}"
echo "  tar -xzf $PACKAGE_NAME"
echo "  cd jetson-install"
echo "  ./offline_install.sh"
echo ""
echo -e "${BLUE}文件位置: $SCRIPT_DIR/$PACKAGE_NAME${NC}"
echo ""
