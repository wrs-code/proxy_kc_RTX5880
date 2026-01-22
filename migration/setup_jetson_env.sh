#!/bin/bash

# ================================================
# Jetson 代理环境配置脚本
# ================================================

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   配置 Jetson 代理环境${NC}"
echo -e "${GREEN}========================================${NC}\n"

BASHRC="$HOME/.bashrc"
PROXY_DIR="$HOME/proxy"

# 1. 设置 proxy.sh 可执行权限
echo -e "${YELLOW}[1/5] 设置脚本权限...${NC}"
chmod +x "$PROXY_DIR/proxy.sh"
chmod +x "$PROXY_DIR/migration"/*.sh 2>/dev/null || true
echo -e "${GREEN}✓ 权限已设置${NC}"

# 2. 备份 bashrc
echo -e "\n${YELLOW}[2/5] 备份 .bashrc...${NC}"
cp "$BASHRC" "${BASHRC}.backup.$(date +%Y%m%d_%H%M%S)"
echo -e "${GREEN}✓ 已备份${NC}"

# 3. 添加代理环境变量（注释状态）
echo -e "\n${YELLOW}[3/5] 配置代理环境变量...${NC}"

# 删除旧的代理配置（如果存在）
sed -i '/# Sing-box Proxy Settings/,/# End of Sing-box Proxy Settings/d' "$BASHRC"

# 添加新的代理配置
cat >> "$BASHRC" <<'EOF'

# ============================================
# Sing-box Proxy Settings
# ============================================
# 取消下面4行的注释以启用全局代理
#export http_proxy=http://127.0.0.1:12334
#export https_proxy=http://127.0.0.1:12334
#export all_proxy=socks5://127.0.0.1:12334
#export no_proxy=localhost,127.0.0.1,192.168.0.0/16,10.0.0.0/8,*.local

# 代理管理别名
alias proxy='~/proxy/proxy.sh'
alias proxy-on='export http_proxy=http://127.0.0.1:12334 https_proxy=http://127.0.0.1:12334 && echo "✓ 代理已启用"'
alias proxy-off='unset http_proxy https_proxy all_proxy && echo "✓ 代理已禁用"'
alias proxy-test='curl -I https://www.google.com'
alias proxy-ip='curl ipinfo.io'
# End of Sing-box Proxy Settings
# ============================================
EOF

echo -e "${GREEN}✓ 代理环境变量已配置${NC}"

# 4. 启用 sing-box 服务自启动
echo -e "\n${YELLOW}[4/5] 配置服务自启动...${NC}"
sudo systemctl enable sing-box 2>/dev/null
echo -e "${GREEN}✓ sing-box 将在系统启动时自动运行${NC}"

# 5. 创建快捷方式
echo -e "\n${YELLOW}[5/5] 创建快捷命令...${NC}"
cat > "$HOME/.proxy_aliases" <<'EOF'
# Sing-box 快捷命令
alias sb-start='sudo systemctl start sing-box'
alias sb-stop='sudo systemctl stop sing-box'
alias sb-restart='sudo systemctl restart sing-box'
alias sb-status='sudo systemctl status sing-box'
alias sb-log='sudo journalctl -u sing-box -f'
EOF

# 将快捷方式添加到 bashrc
if ! grep -q "source ~/.proxy_aliases" "$BASHRC"; then
    echo "source ~/.proxy_aliases" >> "$BASHRC"
fi

echo -e "${GREEN}✓ 快捷命令已创建${NC}"

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓✓✓ 配置完成！✓✓✓${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}📝 可用命令:${NC}\n"

echo -e "${BLUE}代理管理:${NC}"
echo -e "  ${GREEN}proxy${NC}           - 打开代理管理菜单"
echo -e "  ${GREEN}proxy-on${NC}        - 启用当前 Shell 代理"
echo -e "  ${GREEN}proxy-off${NC}       - 禁用当前 Shell 代理"
echo -e "  ${GREEN}proxy-test${NC}      - 测试代理连接"
echo -e "  ${GREEN}proxy-ip${NC}        - 查看当前 IP\n"

echo -e "${BLUE}服务管理:${NC}"
echo -e "  ${GREEN}sb-start${NC}        - 启动 sing-box"
echo -e "  ${GREEN}sb-stop${NC}         - 停止 sing-box"
echo -e "  ${GREEN}sb-restart${NC}      - 重启 sing-box"
echo -e "  ${GREEN}sb-status${NC}       - 查看服务状态"
echo -e "  ${GREEN}sb-log${NC}          - 查看实时日志\n"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

echo -e "${YELLOW}🔧 使配置生效:${NC}"
echo -e "  执行: ${GREEN}source ~/.bashrc${NC}\n"

echo -e "${YELLOW}💡 启用全局代理:${NC}"
echo -e "  方法1: 编辑 ~/.bashrc，取消代理环境变量的注释"
echo -e "  方法2: 运行 ${GREEN}proxy${NC} 命令，选择菜单中的 '全局启用代理'\n"

echo -e "${YELLOW}🚀 快速启动:${NC}"
echo -e "  ${GREEN}proxy quick${NC}     - 一键启动服务+设置代理+测试\n"

echo -e "${YELLOW}📌 提示:${NC}"
echo -e "  • sing-box 已设置开机自启"
echo -e "  • 当前配置为全局代理模式（所有流量走代理）"
echo -e "  • 如需规则模式（国内直连），运行: ${GREEN}proxy rule${NC}\n"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

# 询问是否立即生效
read -p "是否立即生效配置？(y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "\n${YELLOW}正在加载配置...${NC}"
    source "$BASHRC"
    echo -e "${GREEN}✓ 配置已生效！${NC}"
    echo -e "\n${YELLOW}测试快捷命令:${NC}"
    echo -e "  运行: ${GREEN}proxy${NC}"
else
    echo -e "\n${YELLOW}请手动运行以下命令使配置生效:${NC}"
    echo -e "  ${GREEN}source ~/.bashrc${NC}"
fi

echo ""
