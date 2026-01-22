#!/bin/bash

# ================================================
# Sing-box 代理配置导出脚本 (x86 -> ARM 迁移)
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   Sing-box 配置导出工具${NC}"
echo -e "${GREEN}   x86 Linux -> ARM Ubuntu 迁移${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 配置路径 (使用相对路径)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PARENT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BACKUP_TARBALL="singbox-backup-$(date +%Y%m%d_%H%M%S).tar.gz"
CONFIG_DIR="/etc/sing-box"
SYSTEMD_SERVICE="/etc/systemd/system/sing-box.service"

echo -e "${YELLOW}导出配置信息:${NC}"
echo "  脚本目录: $SCRIPT_DIR"
echo "  项目目录: $PARENT_DIR"
echo "  配置目录: $CONFIG_DIR"
echo "  备份文件: $BACKUP_TARBALL"
echo ""

# 创建临时目录
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

echo -e "${YELLOW}[1/5] 打包项目脚本和配置...${NC}"
mkdir -p "$TEMP_DIR/proxy"
cp -v "$PARENT_DIR"/*.sh "$TEMP_DIR/proxy/" 2>/dev/null || echo "  未找到 .sh 文件"
cp -v "$PARENT_DIR"/*.json "$TEMP_DIR/proxy/" 2>/dev/null || echo "  未找到 .json 文件"
cp -v "$PARENT_DIR"/*.md "$TEMP_DIR/proxy/" 2>/dev/null || echo "  未找到 .md 文件"

echo -e "\n${YELLOW}[2/5] 导出 sing-box 系统配置...${NC}"
if [ -d "$CONFIG_DIR" ]; then
    sudo cp -rv "$CONFIG_DIR" "$TEMP_DIR/"
    sudo chown -R $(whoami):$(whoami) "$TEMP_DIR/sing-box"
    echo -e "${GREEN}✓ 配置目录已导出${NC}"
else
    echo -e "${RED}✗ 配置目录不存在: $CONFIG_DIR${NC}"
fi

echo -e "\n${YELLOW}[3/5] 导出 systemd 服务配置...${NC}"
if [ -f "$SYSTEMD_SERVICE" ]; then
    sudo cp -v "$SYSTEMD_SERVICE" "$TEMP_DIR/"
    sudo chown $(whoami):$(whoami) "$TEMP_DIR/sing-box.service"
    echo -e "${GREEN}✓ systemd 服务文件已导出${NC}"
else
    echo -e "${YELLOW}⚠ systemd 服务文件不存在，将在目标系统上创建${NC}"
fi

echo -e "\n${YELLOW}[4/5] 检查 sing-box 版本信息...${NC}"
if command -v sing-box &> /dev/null; then
    sing-box version | tee "$TEMP_DIR/version.txt"
else
    echo "未安装 sing-box" > "$TEMP_DIR/version.txt"
    echo -e "${YELLOW}⚠ 未检测到 sing-box${NC}"
fi

echo -e "\n${YELLOW}[5/5] 创建备份压缩包...${NC}"
cd "$TEMP_DIR"
tar -czf "$SCRIPT_DIR/$BACKUP_TARBALL" .
cd - > /dev/null

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ 导出完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}备份文件:${NC} $SCRIPT_DIR/$BACKUP_TARBALL"
echo ""
echo -e "${YELLOW}下一步操作:${NC}"
echo "  1. 将整个 'migration' 文件夹复制到 ARM Ubuntu 系统"
echo "  2. 在 ARM 系统上运行: cd migration && ./2_import_arm.sh"
echo ""
