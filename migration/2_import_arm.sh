#!/bin/bash

# ================================================
# Sing-box 代理配置导入脚本 (ARM Ubuntu)
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   Sing-box ARM Ubuntu 安装工具${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 检查是否为 ARM 架构
ARCH=$(uname -m)
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
    echo -e "${RED}错误: 当前系统架构为 $ARCH，不是 ARM64${NC}"
    echo -e "${YELLOW}此脚本仅适用于 ARM64/aarch64 架构的 Ubuntu 系统${NC}"
    exit 1
fi

echo -e "${GREEN}✓ 检测到 ARM64 架构: $ARCH${NC}\n"

# 检查是否为 Ubuntu
if ! grep -q "Ubuntu" /etc/os-release 2>/dev/null; then
    echo -e "${YELLOW}⚠ 警告: 未检测到 Ubuntu 系统${NC}"
    read -p "是否继续? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# 配置路径 (使用相对路径)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_TARBALL=$(ls -t "$SCRIPT_DIR"/singbox-backup-*.tar.gz 2>/dev/null | head -1)
INSTALL_DIR="$HOME/wrs/proxy"
CONFIG_DIR="/etc/sing-box"
SYSTEMD_SERVICE="/etc/systemd/system/sing-box.service"
SING_BOX_BIN="/usr/local/bin/sing-box"

if [ -z "$BACKUP_TARBALL" ]; then
    echo -e "${RED}错误: 未找到备份文件 (singbox-backup-*.tar.gz)${NC}"
    echo -e "${YELLOW}请先在 x86 系统上运行 1_export.sh${NC}"
    exit 1
fi

echo -e "${YELLOW}找到备份文件:${NC} $BACKUP_TARBALL\n"

# 询问是否继续
echo -e "${YELLOW}即将执行以下操作:${NC}"
echo "  1. 安装 sing-box (ARM64 版本)"
echo "  2. 恢复配置到 $CONFIG_DIR"
echo "  3. 恢复脚本到 $INSTALL_DIR"
echo "  4. 配置 systemd 服务"
echo "  5. 下载 GeoIP/GeoSite 数据库"
echo ""
read -p "是否继续? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}操作已取消${NC}"
    exit 0
fi

# 创建临时目录
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

echo -e "\n${YELLOW}[1/8] 解压备份文件...${NC}"
tar -xzf "$BACKUP_TARBALL" -C "$TEMP_DIR"
echo -e "${GREEN}✓ 备份已解压${NC}"

echo -e "\n${YELLOW}[2/8] 安装系统依赖...${NC}"
sudo apt-get update
sudo apt-get install -y wget curl tar

echo -e "\n${YELLOW}[3/8] 下载并安装 sing-box (ARM64)...${NC}"

# 获取最新版本
LATEST_VERSION=$(curl -s https://api.github.com/repos/SagerNet/sing-box/releases/latest | grep '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')

if [ -z "$LATEST_VERSION" ]; then
    echo -e "${RED}无法获取最新版本，使用默认版本 1.9.0${NC}"
    LATEST_VERSION="1.9.0"
fi

echo -e "${BLUE}最新版本: v$LATEST_VERSION${NC}"

DOWNLOAD_URL="https://github.com/SagerNet/sing-box/releases/download/v${LATEST_VERSION}/sing-box-${LATEST_VERSION}-linux-arm64.tar.gz"
echo -e "${YELLOW}下载地址: $DOWNLOAD_URL${NC}"

# 下载并安装
cd /tmp
if wget -O sing-box.tar.gz "$DOWNLOAD_URL"; then
    tar -xzf sing-box.tar.gz
    sudo cp "sing-box-${LATEST_VERSION}-linux-arm64/sing-box" "$SING_BOX_BIN"
    sudo chmod +x "$SING_BOX_BIN"
    echo -e "${GREEN}✓ sing-box 已安装到 $SING_BOX_BIN${NC}"

    # 验证安装
    echo -e "\n${BLUE}sing-box 版本信息:${NC}"
    "$SING_BOX_BIN" version
else
    echo -e "${RED}下载失败，尝试使用镜像...${NC}"
    MIRROR_URL="https://ghproxy.com/$DOWNLOAD_URL"
    if wget -O sing-box.tar.gz "$MIRROR_URL"; then
        tar -xzf sing-box.tar.gz
        sudo cp "sing-box-${LATEST_VERSION}-linux-arm64/sing-box" "$SING_BOX_BIN"
        sudo chmod +x "$SING_BOX_BIN"
        echo -e "${GREEN}✓ sing-box 已安装 (通过镜像)${NC}"
    else
        echo -e "${RED}安装失败！${NC}"
        exit 1
    fi
fi

rm -rf sing-box* 2>/dev/null || true
cd - > /dev/null

echo -e "\n${YELLOW}[4/8] 恢复配置目录...${NC}"
if [ -d "$TEMP_DIR/sing-box" ]; then
    sudo mkdir -p "$CONFIG_DIR"
    sudo cp -rv "$TEMP_DIR/sing-box"/* "$CONFIG_DIR/"
    echo -e "${GREEN}✓ 配置已恢复到 $CONFIG_DIR${NC}"
else
    echo -e "${RED}✗ 备份中未找到配置目录${NC}"
    exit 1
fi

echo -e "\n${YELLOW}[5/8] 恢复脚本和配置文件...${NC}"
mkdir -p "$INSTALL_DIR"
if [ -d "$TEMP_DIR/proxy" ]; then
    cp -rv "$TEMP_DIR/proxy"/* "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR"/*.sh 2>/dev/null || true
    echo -e "${GREEN}✓ 脚本已恢复到 $INSTALL_DIR${NC}"
else
    echo -e "${YELLOW}⚠ 未找到脚本目录${NC}"
fi

echo -e "\n${YELLOW}[6/8] 配置 systemd 服务...${NC}"
if [ -f "$TEMP_DIR/sing-box.service" ]; then
    sudo cp "$TEMP_DIR/sing-box.service" "$SYSTEMD_SERVICE"
    echo -e "${GREEN}✓ 已使用备份的 systemd 配置${NC}"
else
    echo -e "${YELLOW}创建新的 systemd 服务配置...${NC}"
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
    echo -e "${GREEN}✓ systemd 服务配置已创建${NC}"
fi

sudo systemctl daemon-reload
echo -e "${GREEN}✓ systemd 已重新加载${NC}"

echo -e "\n${YELLOW}[7/8] 下载 GeoIP 和 GeoSite 数据库...${NC}"
sudo mkdir -p /var/lib/sing-box

# 下载 geoip.db
if [ ! -f /var/lib/sing-box/geoip.db ]; then
    echo -e "${YELLOW}下载 geoip.db...${NC}"
    if sudo wget -q --show-progress -O /var/lib/sing-box/geoip.db \
        https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db; then
        echo -e "${GREEN}✓ geoip.db 下载成功${NC}"
    else
        echo -e "${YELLOW}尝试使用镜像...${NC}"
        sudo wget -q --show-progress -O /var/lib/sing-box/geoip.db \
            https://ghproxy.com/https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db
    fi
else
    echo -e "${GREEN}✓ geoip.db 已存在${NC}"
fi

# 下载 geosite.db
if [ ! -f /var/lib/sing-box/geosite.db ]; then
    echo -e "${YELLOW}下载 geosite.db...${NC}"
    if sudo wget -q --show-progress -O /var/lib/sing-box/geosite.db \
        https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db; then
        echo -e "${GREEN}✓ geosite.db 下载成功${NC}"
    else
        echo -e "${YELLOW}尝试使用镜像...${NC}"
        sudo wget -q --show-progress -O /var/lib/sing-box/geosite.db \
            https://ghproxy.com/https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db
    fi
else
    echo -e "${GREEN}✓ geosite.db 已存在${NC}"
fi

echo -e "\n${YELLOW}[8/8] 验证配置并启动服务...${NC}"

# 验证配置
echo -e "${BLUE}验证配置文件...${NC}"
if sudo "$SING_BOX_BIN" check -c "$CONFIG_DIR/config.json"; then
    echo -e "${GREEN}✓ 配置文件有效${NC}"
else
    echo -e "${RED}✗ 配置文件验证失败！${NC}"
    echo -e "${YELLOW}请检查配置文件后手动启动服务${NC}"
    exit 1
fi

# 启动并启用服务
echo -e "\n${YELLOW}启动 sing-box 服务...${NC}"
sudo systemctl enable sing-box
sudo systemctl start sing-box
sleep 2

if sudo systemctl is-active --quiet sing-box; then
    echo -e "${GREEN}✓ sing-box 服务运行中${NC}"
else
    echo -e "${RED}✗ sing-box 服务启动失败${NC}"
    echo -e "${YELLOW}查看错误日志:${NC}"
    sudo journalctl -u sing-box -n 20 --no-pager
    exit 1
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ 迁移完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}安装信息:${NC}"
echo "  sing-box 二进制: $SING_BOX_BIN"
echo "  配置目录: $CONFIG_DIR"
echo "  脚本目录: $INSTALL_DIR"
echo "  systemd 服务: $SYSTEMD_SERVICE"
echo ""
echo -e "${YELLOW}服务状态:${NC}"
sudo systemctl status sing-box --no-pager -l
echo ""
echo -e "${YELLOW}后续操作:${NC}"
echo "  1. 查看服务状态: sudo systemctl status sing-box"
echo "  2. 查看日志: sudo journalctl -u sing-box -f"
echo "  3. 使用管理脚本: cd $INSTALL_DIR && ./proxy.sh"
echo "  4. 测试代理: export http_proxy=http://127.0.0.1:12334 && curl google.com"
echo ""
echo -e "${YELLOW}可选: 添加 bashrc 别名${NC}"
echo "  echo \"alias proxy='$INSTALL_DIR/proxy.sh'\" >> ~/.bashrc"
echo "  source ~/.bashrc"
echo ""
