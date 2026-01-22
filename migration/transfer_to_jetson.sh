#!/bin/bash

# ================================================
# 传输离线安装包到 Jetson 并自动安装
# ================================================

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   传输并安装到 Jetson${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 配置
JETSON_IP="192.168.58.63"
JETSON_USER="nvidia"
JETSON_PASS="nvidia"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACKAGE=$(ls -t "$SCRIPT_DIR"/jetson-singbox-offline-*.tar.gz 2>/dev/null | head -1)

if [ -z "$PACKAGE" ]; then
    echo -e "${RED}错误: 未找到离线安装包${NC}"
    echo -e "${YELLOW}请先运行: ./create_offline_package.sh${NC}"
    exit 1
fi

PACKAGE_NAME=$(basename "$PACKAGE")

echo -e "${YELLOW}配置信息:${NC}"
echo "  Jetson IP: $JETSON_IP"
echo "  用户名: $JETSON_USER"
echo "  安装包: $PACKAGE_NAME"
echo "  大小: $(ls -lh "$PACKAGE" | awk '{print $5}')"
echo ""

# 检查 sshpass
if ! command -v sshpass &> /dev/null; then
    echo -e "${YELLOW}未检测到 sshpass，将使用交互式传输${NC}"
    echo -e "${BLUE}请在提示时输入密码: $JETSON_PASS${NC}"
    echo ""

    # 方式 1: 交互式 scp
    echo -e "${YELLOW}[1/2] 传输安装包到 Jetson...${NC}"
    scp "$PACKAGE" $JETSON_USER@$JETSON_IP:~/

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ 传输成功${NC}"
    else
        echo -e "${RED}✗ 传输失败${NC}"
        exit 1
    fi

    # 方式 2: 交互式 ssh
    echo -e "\n${YELLOW}[2/2] 在 Jetson 上安装...${NC}"
    echo -e "${BLUE}将执行以下命令:${NC}"
    echo "  tar -xzf $PACKAGE_NAME"
    echo "  cd jetson-install"
    echo "  sudo ./offline_install.sh"
    echo ""

    ssh -t $JETSON_USER@$JETSON_IP "
        tar -xzf $PACKAGE_NAME && \
        cd jetson-install && \
        sudo ./offline_install.sh
    "

else
    # 使用 sshpass
    echo -e "${GREEN}使用 sshpass 自动传输${NC}"

    echo -e "${YELLOW}[1/2] 传输安装包...${NC}"
    sshpass -p "$JETSON_PASS" scp -o StrictHostKeyChecking=no "$PACKAGE" $JETSON_USER@$JETSON_IP:~/

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ 传输成功${NC}"
    else
        echo -e "${RED}✗ 传输失败${NC}"
        exit 1
    fi

    echo -e "\n${YELLOW}[2/2] 在 Jetson 上安装...${NC}"
    sshpass -p "$JETSON_PASS" ssh -o StrictHostKeyChecking=no -t $JETSON_USER@$JETSON_IP "
        echo '$JETSON_PASS' | sudo -S bash -c '
            cd /home/$JETSON_USER && \
            tar -xzf $PACKAGE_NAME && \
            cd jetson-install && \
            ./offline_install.sh
        '
    "
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}您现在可以在 Jetson 上测试代理:${NC}"
echo "  ssh $JETSON_USER@$JETSON_IP"
echo "  export http_proxy=http://127.0.0.1:12334"
echo "  curl https://www.google.com"
echo ""
