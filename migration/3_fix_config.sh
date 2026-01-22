#!/bin/bash

# ================================================
# 修复 sing-box 配置文件
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   修复 sing-box 配置${NC}"
echo -e "${GREEN}========================================${NC}\n"

CONFIG_DIR="/etc/sing-box"

echo -e "${YELLOW}当前配置目录内容:${NC}"
ls -lh "$CONFIG_DIR"

echo -e "\n${YELLOW}可用的配置文件:${NC}"
echo "  1. config-japan-lowrate.json (低速日本节点)"
echo "  2. rule-mode-config.json (规则模式)"
echo ""

read -p "选择配置文件 (1/2，默认 1): " choice
choice=${choice:-1}

if [ "$choice" = "1" ]; then
    CONFIG_FILE="config-japan-lowrate.json"
elif [ "$choice" = "2" ]; then
    CONFIG_FILE="rule-mode-config.json"
else
    echo -e "${RED}无效选择${NC}"
    exit 1
fi

echo -e "\n${YELLOW}创建软链接...${NC}"
sudo ln -sf "$CONFIG_DIR/$CONFIG_FILE" "$CONFIG_DIR/config.json"

echo -e "${GREEN}✓ 已创建: config.json -> $CONFIG_FILE${NC}"

echo -e "\n${YELLOW}验证配置文件...${NC}"
if sudo /usr/local/bin/sing-box check -c "$CONFIG_DIR/config.json"; then
    echo -e "${GREEN}✓ 配置文件有效${NC}"
else
    echo -e "${RED}✗ 配置文件验证失败${NC}"
    exit 1
fi

echo -e "\n${YELLOW}重启 sing-box 服务...${NC}"
sudo systemctl restart sing-box
sleep 2

if sudo systemctl is-active --quiet sing-box; then
    echo -e "${GREEN}✓ sing-box 服务运行中${NC}"
    echo -e "\n${BLUE}服务状态:${NC}"
    sudo systemctl status sing-box --no-pager -l | head -15
    
    echo -e "\n${GREEN}========================================${NC}"
    echo -e "${GREEN}✓ 配置修复完成！${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "${YELLOW}测试代理:${NC}"
    echo "  export http_proxy=http://127.0.0.1:12334"
    echo "  export https_proxy=http://127.0.0.1:12334"
    echo "  curl -I google.com"
    echo ""
else
    echo -e "${RED}✗ 服务启动失败${NC}"
    echo -e "${YELLOW}查看日志:${NC}"
    sudo journalctl -u sing-box -n 30 --no-pager
    exit 1
fi
