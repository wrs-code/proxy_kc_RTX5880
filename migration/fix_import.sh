#!/bin/bash

# ================================================
# 修复 sing-box 导入问题
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   修复 sing-box 导入配置${NC}"
echo -e "${GREEN}========================================${NC}\n"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_TARBALL=$(ls -t "$SCRIPT_DIR"/singbox-backup-*.tar.gz 2>/dev/null | head -1)

if [ -z "$BACKUP_TARBALL" ]; then
    echo -e "${RED}错误: 未找到备份文件${NC}"
    exit 1
fi

echo -e "${YELLOW}检查备份文件内容...${NC}"
echo -e "${BLUE}备份文件: $BACKUP_TARBALL${NC}\n"

# 列出备份文件内容
tar -tzf "$BACKUP_TARBALL" | head -20

echo -e "\n${YELLOW}备份文件完整内容:${NC}"
tar -tzf "$BACKUP_TARBALL"

# 解压到临时目录检查
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

echo -e "\n${YELLOW}解压备份到临时目录...${NC}"
tar -xzf "$BACKUP_TARBALL" -C "$TEMP_DIR"

echo -e "\n${YELLOW}临时目录结构:${NC}"
ls -lah "$TEMP_DIR"

if [ -d "$TEMP_DIR/sing-box" ]; then
    echo -e "\n${GREEN}✓ 找到 sing-box 配置目录${NC}"
    ls -lah "$TEMP_DIR/sing-box"
elif [ -d "$TEMP_DIR/etc/sing-box" ]; then
    echo -e "\n${GREEN}✓ 找到 etc/sing-box 配置目录${NC}"
    ls -lah "$TEMP_DIR/etc/sing-box"
else
    echo -e "\n${RED}未找到配置目录，显示所有内容:${NC}"
    find "$TEMP_DIR" -type f
fi

echo -e "\n${YELLOW}========================================${NC}"
echo -e "${YELLOW}建议操作:${NC}"
echo -e "1. 如果配置在 etc/sing-box，需要修改脚本"
echo -e "2. 或者手动创建配置目录并复制文件"
echo -e "3. 检查 x86 机器上的导出是否正确"

