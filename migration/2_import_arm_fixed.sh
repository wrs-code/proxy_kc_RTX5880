#!/bin/bash

# ================================================
# Sing-box 代理配置导入脚本 (ARM Ubuntu) - 修复版
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   Sing-box ARM Ubuntu 安装工具 (修复版)${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 检查是否为 ARM 架构
ARCH=$(uname -m)
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
    echo -e "${RED}错误: 当前系统架构为 $ARCH，不是 ARM64${NC}"
    exit 1
fi

echo -e "${GREEN}✓ 检测到 ARM64 架构: $ARCH${NC}\n"

# 配置路径
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_TARBALL=$(ls -t "$SCRIPT_DIR"/singbox-backup-*.tar.gz 2>/dev/null | head -1)
INSTALL_DIR="$HOME/wrs/proxy"
CONFIG_DIR="/etc/sing-box"
SYSTEMD_SERVICE="/etc/systemd/system/sing-box.service"
SING_BOX_BIN="/usr/local/bin/sing-box"

if [ -z "$BACKUP_TARBALL" ]; then
    echo -e "${RED}错误: 未找到备份文件${NC}"
    exit 1
fi

echo -e "${YELLOW}找到备份文件:${NC} $BACKUP_TARBALL\n"

# 创建临时目录
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

echo -e "${YELLOW}[1/8] 解压备份文件...${NC}"
tar -xzf "$BACKUP_TARBALL" -C "$TEMP_DIR"
echo -e "${GREEN}✓ 备份已解压${NC}"

# 检查备份内容
echo -e "\n${YELLOW}检查备份内容...${NC}"
if [ -d "$TEMP_DIR/sing-box" ]; then
    BACKUP_CONFIG_DIR="$TEMP_DIR/sing-box"
    echo -e "${GREEN}✓ 找到配置目录: sing-box/${NC}"
elif [ -d "$TEMP_DIR/etc/sing-box" ]; then
    BACKUP_CONFIG_DIR="$TEMP_DIR/etc/sing-box"
    echo -e "${GREEN}✓ 找到配置目录: etc/sing-box/${NC}"
else
    echo -e "${YELLOW}未找到配置目录，列出备份内容:${NC}"
    ls -lah "$TEMP_DIR"
    
    # 尝试查找 config.json
    CONFIG_JSON=$(find "$TEMP_DIR" -name "config.json" -o -name "config-*.json" 2>/dev/null | head -1)
    if [ -n "$CONFIG_JSON" ]; then
        BACKUP_CONFIG_DIR=$(dirname "$CONFIG_JSON")
        echo -e "${GREEN}✓ 通过 config.json 找到配置目录: $BACKUP_CONFIG_DIR${NC}"
    else
        echo -e "${RED}✗ 未找到任何配置文件${NC}"
        echo -e "${YELLOW}使用默认配置继续...${NC}"
        BACKUP_CONFIG_DIR=""
    fi
fi

echo -e "\n${YELLOW}[2/8] 修复 APT 依赖问题...${NC}"

# 修复 ROS GPG 密钥
echo -e "${BLUE}修复 ROS GPG 密钥...${NC}"
sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-keys F42ED6FBAB17C654 2>/dev/null || true

# 尝试修复损坏的依赖
echo -e "${BLUE}修复损坏的依赖...${NC}"
sudo apt --fix-broken install -y || {
    echo -e "${YELLOW}自动修复失败，尝试移除问题包...${NC}"
    
    # 移除 clash-verge (如果存在)
    if dpkg -l | grep -q clash-verge; then
        echo -e "${YELLOW}移除 clash-verge...${NC}"
        sudo dpkg --remove --force-remove-reinstreq clash-verge 2>/dev/null || \
        sudo dpkg --purge --force-all clash-verge 2>/dev/null || true
    fi
    
    # 再次尝试修复
    sudo apt --fix-broken install -y || echo -e "${YELLOW}⚠ 部分依赖问题未完全解决，继续安装...${NC}"
}

# 更新包列表
sudo apt-get update || echo -e "${YELLOW}⚠ apt update 有警告，继续...${NC}"

# 安装必要依赖
sudo apt-get install -y wget curl tar || {
    echo -e "${YELLOW}部分包已安装，继续...${NC}"
}

echo -e "\n${YELLOW}[3/8] 下载并安装 sing-box (ARM64)...${NC}"

# 检查 sing-box 是否已安装
if [ -f "$SING_BOX_BIN" ]; then
    echo -e "${GREEN}✓ sing-box 已安装${NC}"
    "$SING_BOX_BIN" version
else
    # 获取最新版本
    LATEST_VERSION=$(curl -s https://api.github.com/repos/SagerNet/sing-box/releases/latest | grep '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')

    if [ -z "$LATEST_VERSION" ]; then
        LATEST_VERSION="1.9.0"
    fi

    echo -e "${BLUE}最新版本: v$LATEST_VERSION${NC}"

    DOWNLOAD_URL="https://github.com/SagerNet/sing-box/releases/download/v${LATEST_VERSION}/sing-box-${LATEST_VERSION}-linux-arm64.tar.gz"
    
    cd /tmp
    if wget -O sing-box.tar.gz "$DOWNLOAD_URL" 2>/dev/null; then
        tar -xzf sing-box.tar.gz
        sudo cp "sing-box-${LATEST_VERSION}-linux-arm64/sing-box" "$SING_BOX_BIN"
        sudo chmod +x "$SING_BOX_BIN"
        echo -e "${GREEN}✓ sing-box 已安装${NC}"
    else
        echo -e "${RED}下载失败${NC}"
        exit 1
    fi
    
    rm -rf sing-box* 2>/dev/null || true
    cd - > /dev/null
fi

echo -e "\n${YELLOW}[4/8] 恢复配置目录...${NC}"
if [ -n "$BACKUP_CONFIG_DIR" ] && [ -d "$BACKUP_CONFIG_DIR" ]; then
    sudo mkdir -p "$CONFIG_DIR"
    sudo cp -rv "$BACKUP_CONFIG_DIR"/* "$CONFIG_DIR/" 2>/dev/null || {
        echo -e "${YELLOW}复制失败，尝试使用 rsync...${NC}"
        sudo rsync -av "$BACKUP_CONFIG_DIR/" "$CONFIG_DIR/"
    }
    echo -e "${GREEN}✓ 配置已恢复到 $CONFIG_DIR${NC}"
    
    # 显示配置文件
    echo -e "${BLUE}配置文件列表:${NC}"
    ls -lh "$CONFIG_DIR"
else
    echo -e "${YELLOW}⚠ 未找到配置目录，创建默认配置...${NC}"
    
    # 检查当前目录是否有配置文件
    if [ -f "$SCRIPT_DIR/../config-japan-lowrate.json" ]; then
        sudo mkdir -p "$CONFIG_DIR"
        sudo cp "$SCRIPT_DIR/../config-japan-lowrate.json" "$CONFIG_DIR/config.json"
        echo -e "${GREEN}✓ 使用 config-japan-lowrate.json 作为配置${NC}"
    elif [ -f "$SCRIPT_DIR/../rule-mode-config.json" ]; then
        sudo mkdir -p "$CONFIG_DIR"
        sudo cp "$SCRIPT_DIR/../rule-mode-config.json" "$CONFIG_DIR/config.json"
        echo -e "${GREEN}✓ 使用 rule-mode-config.json 作为配置${NC}"
    else
        echo -e "${RED}✗ 未找到任何配置文件！${NC}"
        echo -e "${YELLOW}请手动创建配置文件: $CONFIG_DIR/config.json${NC}"
        exit 1
    fi
fi

echo -e "\n${YELLOW}[5/8] 恢复脚本和配置文件...${NC}"
mkdir -p "$INSTALL_DIR"

if [ -d "$TEMP_DIR/proxy" ]; then
    cp -rv "$TEMP_DIR/proxy"/* "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR"/*.sh 2>/dev/null || true
    echo -e "${GREEN}✓ 脚本已从备份恢复${NC}"
else
    # 从当前 proxy 目录复制
    if [ -d "$SCRIPT_DIR/.." ]; then
        cp -rv "$SCRIPT_DIR"/../*.sh "$INSTALL_DIR/" 2>/dev/null || true
        cp -rv "$SCRIPT_DIR"/../*.json "$INSTALL_DIR/" 2>/dev/null || true
        cp -rv "$SCRIPT_DIR"/../*.md "$INSTALL_DIR/" 2>/dev/null || true
        chmod +x "$INSTALL_DIR"/*.sh 2>/dev/null || true
        echo -e "${GREEN}✓ 脚本已从当前目录复制${NC}"
    else
        echo -e "${YELLOW}⚠ 未找到脚本文件${NC}"
    fi
fi

echo -e "\n${YELLOW}[6/8] 配置 systemd 服务...${NC}"
if [ -f "$TEMP_DIR/sing-box.service" ]; then
    sudo cp "$TEMP_DIR/sing-box.service" "$SYSTEMD_SERVICE"
    echo -e "${GREEN}✓ 使用备份的 systemd 配置${NC}"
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
    sudo wget -q --show-progress -O /var/lib/sing-box/geoip.db \
        https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db 2>/dev/null || \
    sudo wget -q --show-progress -O /var/lib/sing-box/geoip.db \
        https://ghproxy.com/https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db
    echo -e "${GREEN}✓ geoip.db 下载完成${NC}"
else
    echo -e "${GREEN}✓ geoip.db 已存在${NC}"
fi

# 下载 geosite.db
if [ ! -f /var/lib/sing-box/geosite.db ]; then
    echo -e "${YELLOW}下载 geosite.db...${NC}"
    sudo wget -q --show-progress -O /var/lib/sing-box/geosite.db \
        https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db 2>/dev/null || \
    sudo wget -q --show-progress -O /var/lib/sing-box/geosite.db \
        https://ghproxy.com/https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db
    echo -e "${GREEN}✓ geosite.db 下载完成${NC}"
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
    echo -e "${YELLOW}显示配置文件内容:${NC}"
    sudo cat "$CONFIG_DIR/config.json" | head -20
    echo -e "${YELLOW}请检查配置文件${NC}"
    exit 1
fi

# 启动并启用服务
echo -e "\n${YELLOW}启动 sing-box 服务...${NC}"
sudo systemctl enable sing-box
sudo systemctl restart sing-box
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
echo ""
echo -e "${YELLOW}服务状态:${NC}"
sudo systemctl status sing-box --no-pager -l
echo ""
echo -e "${YELLOW}测试代理:${NC}"
echo "  export http_proxy=http://127.0.0.1:12334"
echo "  export https_proxy=http://127.0.0.1:12334"
echo "  curl -I google.com"
echo ""
echo -e "${YELLOW}管理命令:${NC}"
echo "  启动服务: sudo systemctl start sing-box"
echo "  停止服务: sudo systemctl stop sing-box"
echo "  重启服务: sudo systemctl restart sing-box"
echo "  查看状态: sudo systemctl status sing-box"
echo "  查看日志: sudo journalctl -u sing-box -f"
echo ""
