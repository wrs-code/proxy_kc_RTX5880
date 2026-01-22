#!/bin/bash

# ================================================
# 测试代理连接
# ================================================

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   测试代理连接${NC}"
echo -e "${GREEN}========================================${NC}\n"

# 设置代理
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334

echo -e "${YELLOW}[1/5] 测试代理服务端口...${NC}"
if nc -z 127.0.0.1 12334 2>/dev/null; then
    echo -e "${GREEN}✓ 代理端口 12334 已开放${NC}"
else
    echo -e "${RED}✗ 代理端口 12334 无法访问${NC}"
    echo -e "${YELLOW}检查服务状态:${NC}"
    sudo systemctl status sing-box --no-pager
    exit 1
fi

echo -e "\n${YELLOW}[2/5] 测试 Google 连接...${NC}"
if curl -I -s --connect-timeout 10 --max-time 15 https://www.google.com | head -1; then
    echo -e "${GREEN}✓ Google 可访问${NC}"
else
    echo -e "${RED}✗ Google 无法访问${NC}"
fi

echo -e "\n${YELLOW}[3/5] 测试 YouTube 连接...${NC}"
if curl -I -s --connect-timeout 10 --max-time 15 https://www.youtube.com | head -1; then
    echo -e "${GREEN}✓ YouTube 可访问${NC}"
else
    echo -e "${RED}✗ YouTube 无法访问${NC}"
fi

echo -e "\n${YELLOW}[4/5] 检查当前 IP 地址...${NC}"
IP_INFO=$(curl -s --connect-timeout 10 --max-time 15 ipinfo.io 2>/dev/null)
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ IP 信息获取成功:${NC}"
    echo "$IP_INFO" | grep -E "ip|city|region|country" | head -5
else
    echo -e "${RED}✗ 无法获取 IP 信息${NC}"
fi

echo -e "\n${YELLOW}[5/5] 测试 GitHub 连接...${NC}"
if curl -I -s --connect-timeout 10 --max-time 15 https://github.com | head -1; then
    echo -e "${GREEN}✓ GitHub 可访问${NC}"
else
    echo -e "${RED}✗ GitHub 无法访问${NC}"
fi

echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}   代理节点测试${NC}"
echo -e "${BLUE}========================================${NC}\n"

echo -e "${YELLOW}测试节点连接状态...${NC}"

# 测试 Hysteria2 节点
echo -e "\n${YELLOW}Hysteria2 节点 (203.10.98.187:20000):${NC}"
if timeout 5 bash -c "</dev/tcp/203.10.98.187/20000" 2>/dev/null; then
    echo -e "${GREEN}✓ 节点端口可达${NC}"
else
    echo -e "${RED}✗ 节点端口无法访问${NC}"
fi

# 测试 VLESS 节点
echo -e "\n${YELLOW}VLESS 节点 (cf.yfjc.sbs:443):${NC}"
if timeout 5 bash -c "echo | openssl s_client -connect cf.yfjc.sbs:443 -servername cf.yfjc.sbs 2>/dev/null | grep -q 'Verify return code'"; then
    echo -e "${GREEN}✓ 节点 TLS 可达${NC}"
else
    echo -e "${RED}✗ 节点 TLS 无法访问${NC}"
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}   测试完成${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${YELLOW}如果代理不工作:${NC}"
echo "  1. 检查节点是否有效"
echo "  2. 查看日志: sudo journalctl -u sing-box -f"
echo "  3. 检查防火墙: sudo ufw status"
echo "  4. 测试直连节点: telnet 203.10.98.187 20000"
echo ""
echo -e "${YELLOW}永久设置代理（添加到 ~/.bashrc）:${NC}"
echo "  echo 'export http_proxy=http://127.0.0.1:12334' >> ~/.bashrc"
echo "  echo 'export https_proxy=http://127.0.0.1:12334' >> ~/.bashrc"
echo "  source ~/.bashrc"
echo ""
