#!/bin/bash

# ================================================
# GeoIP/GeoSite 数据库更新脚本
# 可在 x86 或 ARM 系统上运行
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   GeoIP/GeoSite 数据库更新${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 使用相对路径
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DB_DIR="$SCRIPT_DIR/databases"

# 检查是否在 Jetson 上运行
if [ -f /etc/nv_tegra_release ]; then
    echo -e "${BLUE}检测到 Nvidia Jetson 设备${NC}"
    IS_JETSON=true
    SYSTEM_DB_DIR="/var/lib/sing-box"
else
    IS_JETSON=false
fi

# 创建本地数据库目录
mkdir -p "$DB_DIR"

echo -e "${YELLOW}目标目录: $DB_DIR${NC}\n"

# ============================================
# 下载 GeoIP 数据库
# ============================================
echo -e "${YELLOW}[1/2] 下载 GeoIP 数据库...${NC}"

GEOIP_URL="https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db"

# 备份现有文件
if [ -f "$DB_DIR/geoip.db" ]; then
    cp "$DB_DIR/geoip.db" "$DB_DIR/geoip.db.backup.$(date +%Y%m%d_%H%M%S)"
    echo -e "${BLUE}已备份现有 geoip.db${NC}"
fi

if wget -O "$DB_DIR/geoip.db.tmp" "$GEOIP_URL" --progress=bar:force 2>&1; then
    mv "$DB_DIR/geoip.db.tmp" "$DB_DIR/geoip.db"
    echo -e "${GREEN}✓ geoip.db 下载成功${NC}"
    ls -lh "$DB_DIR/geoip.db"
else
    echo -e "${YELLOW}GitHub 下载失败，尝试镜像...${NC}"
    if wget -O "$DB_DIR/geoip.db.tmp" "https://ghproxy.com/$GEOIP_URL" --progress=bar:force 2>&1; then
        mv "$DB_DIR/geoip.db.tmp" "$DB_DIR/geoip.db"
        echo -e "${GREEN}✓ geoip.db 下载成功 (镜像)${NC}"
    else
        echo -e "${RED}✗ geoip.db 下载失败${NC}"
        rm -f "$DB_DIR/geoip.db.tmp"
    fi
fi

# ============================================
# 下载 GeoSite 数据库
# ============================================
echo -e "\n${YELLOW}[2/2] 下载 GeoSite 数据库...${NC}"

GEOSITE_URL="https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db"

# 备份现有文件
if [ -f "$DB_DIR/geosite.db" ]; then
    cp "$DB_DIR/geosite.db" "$DB_DIR/geosite.db.backup.$(date +%Y%m%d_%H%M%S)"
    echo -e "${BLUE}已备份现有 geosite.db${NC}"
fi

if wget -O "$DB_DIR/geosite.db.tmp" "$GEOSITE_URL" --progress=bar:force 2>&1; then
    mv "$DB_DIR/geosite.db.tmp" "$DB_DIR/geosite.db"
    echo -e "${GREEN}✓ geosite.db 下载成功${NC}"
    ls -lh "$DB_DIR/geosite.db"
else
    echo -e "${YELLOW}GitHub 下载失败，尝试镜像...${NC}"
    if wget -O "$DB_DIR/geosite.db.tmp" "https://ghproxy.com/$GEOSITE_URL" --progress=bar:force 2>&1; then
        mv "$DB_DIR/geosite.db.tmp" "$DB_DIR/geosite.db"
        echo -e "${GREEN}✓ geosite.db 下载成功 (镜像)${NC}"
    else
        echo -e "${RED}✗ geosite.db 下载失败${NC}"
        rm -f "$DB_DIR/geosite.db.tmp"
    fi
fi

# ============================================
# 如果在 Jetson 上运行，询问是否安装到系统
# ============================================
if [ "$IS_JETSON" = true ]; then
    echo -e "\n${YELLOW}检测到 Jetson 设备，是否安装数据库到系统? (y/N)${NC}"
    read -p "> " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}安装数据库到 $SYSTEM_DB_DIR${NC}"

        sudo mkdir -p "$SYSTEM_DB_DIR"

        if [ -f "$DB_DIR/geoip.db" ]; then
            sudo cp "$DB_DIR/geoip.db" "$SYSTEM_DB_DIR/"
            echo -e "${GREEN}✓ geoip.db 已安装${NC}"
        fi

        if [ -f "$DB_DIR/geosite.db" ]; then
            sudo cp "$DB_DIR/geosite.db" "$SYSTEM_DB_DIR/"
            echo -e "${GREEN}✓ geosite.db 已安装${NC}"
        fi

        echo -e "\n${YELLOW}是否重启 sing-box 服务? (y/N)${NC}"
        read -p "> " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            sudo systemctl restart sing-box
            sleep 2
            if sudo systemctl is-active --quiet sing-box; then
                echo -e "${GREEN}✓ sing-box 已重启${NC}"
            else
                echo -e "${RED}✗ sing-box 重启失败${NC}"
                sudo journalctl -u sing-box -n 20 --no-pager
            fi
        fi
    fi
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ 数据库更新完成${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}文件位置:${NC}"
ls -lh "$DB_DIR"/*.db 2>/dev/null || echo "  无数据库文件"
echo ""

if [ "$IS_JETSON" = true ]; then
    echo -e "${YELLOW}系统数据库:${NC}"
    sudo ls -lh "$SYSTEM_DB_DIR"/*.db 2>/dev/null || echo "  无系统数据库"
    echo ""
fi
