#!/bin/bash

# ================================================
# 更新配置文件到 sing-box 1.12+ 格式
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   更新 sing-box 配置文件${NC}"
echo -e "${GREEN}========================================${NC}\n"

CONFIG_DIR="/etc/sing-box"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 创建更新后的配置文件
cat > /tmp/config-japan-lowrate-v1.12.json <<'EOF'
{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "dns": {
    "servers": [
      {
        "tag": "dns-remote",
        "address": "https://1.1.1.1/dns-query",
        "address_resolver": "dns-local"
      },
      {
        "tag": "dns-direct",
        "address": "223.5.5.5",
        "address_resolver": "dns-local",
        "detour": "direct"
      },
      {
        "tag": "dns-local",
        "address": "223.5.5.5",
        "detour": "direct"
      },
      {
        "tag": "dns-block",
        "address": "rcode://success"
      }
    ],
    "rules": [
      {
        "geosite": "cn",
        "server": "dns-direct"
      },
      {
        "geosite": "category-ads-all",
        "server": "dns-block",
        "disable_cache": true
      }
    ],
    "final": "dns-remote",
    "strategy": "prefer_ipv4"
  },
  "inbounds": [
    {
      "type": "mixed",
      "tag": "mixed-in",
      "listen": "127.0.0.1",
      "listen_port": 12334,
      "sniff": true
    }
  ],
  "outbounds": [
    {
      "type": "urltest",
      "tag": "auto",
      "outbounds": [
        "🇯🇵日本专线-0.1倍率",
        "🇯🇵日本专线2-0.1倍率",
        "🇯🇵日本专线3-0.1倍率",
        "🇯🇵日本1号-0.1倍率",
        "🇯🇵日本2号-0.1倍率",
        "🇯🇵日本3号-0.1倍率"
      ],
      "url": "http://www.gstatic.com/generate_204",
      "interval": "3m",
      "tolerance": 50
    },
    {
      "type": "hysteria2",
      "tag": "🇯🇵日本专线-0.1倍率",
      "server": "203.10.98.187",
      "server_port": 20000,
      "password": "0d8e6fec-5574-4fd6-bf20-079794a08151",
      "tls": {
        "enabled": true,
        "server_name": "www.bing.com",
        "insecure": true
      }
    },
    {
      "type": "hysteria2",
      "tag": "🇯🇵日本专线2-0.1倍率",
      "server": "203.10.98.187",
      "server_port": 20000,
      "password": "0d8e6fec-5574-4fd6-bf20-079794a08151",
      "tls": {
        "enabled": true,
        "server_name": "www.bing.com",
        "insecure": true
      }
    },
    {
      "type": "hysteria2",
      "tag": "🇯🇵日本专线3-0.1倍率",
      "server": "203.10.98.187",
      "server_port": 20000,
      "password": "0d8e6fec-5574-4fd6-bf20-079794a08151",
      "tls": {
        "enabled": true,
        "server_name": "www.bing.com",
        "insecure": true
      }
    },
    {
      "type": "vless",
      "tag": "🇯🇵日本1号-0.1倍率",
      "server": "cf.yfjc.sbs",
      "server_port": 443,
      "uuid": "0d8e6fec-5574-4fd6-bf20-079794a08151",
      "tls": {
        "enabled": true,
        "server_name": "yfjc-jp2-1.yfjc.sbs",
        "utls": {
          "enabled": true,
          "fingerprint": "ios"
        }
      },
      "transport": {
        "type": "ws",
        "path": "/yfjc/jp",
        "headers": {
          "Host": "yfjc-jp2-1.yfjc.sbs"
        },
        "max_early_data": 2048,
        "early_data_header_name": "Sec-WebSocket-Protocol"
      },
      "packet_encoding": "xudp"
    },
    {
      "type": "vless",
      "tag": "🇯🇵日本2号-0.1倍率",
      "server": "cf.yfjc.sbs",
      "server_port": 443,
      "uuid": "0d8e6fec-5574-4fd6-bf20-079794a08151",
      "tls": {
        "enabled": true,
        "server_name": "yfjc-jp2-1.yfjc.sbs",
        "utls": {
          "enabled": true,
          "fingerprint": "chrome"
        }
      },
      "transport": {
        "type": "ws",
        "path": "/yfjc/jp",
        "headers": {
          "Host": "yfjc-jp2-1.yfjc.sbs"
        },
        "max_early_data": 2048,
        "early_data_header_name": "Sec-WebSocket-Protocol"
      },
      "packet_encoding": "xudp"
    },
    {
      "type": "vless",
      "tag": "🇯🇵日本3号-0.1倍率",
      "server": "cf.yfjc.sbs",
      "server_port": 443,
      "uuid": "0d8e6fec-5574-4fd6-bf20-079794a08151",
      "tls": {
        "enabled": true,
        "server_name": "yfjc-jp2-1.yfjc.sbs",
        "utls": {
          "enabled": true,
          "fingerprint": "chrome"
        }
      },
      "transport": {
        "type": "ws",
        "path": "/yfjc/jp",
        "headers": {
          "Host": "yfjc-jp2-1.yfjc.sbs"
        },
        "max_early_data": 2048,
        "early_data_header_name": "Sec-WebSocket-Protocol"
      },
      "packet_encoding": "xudp"
    },
    {
      "type": "direct",
      "tag": "direct"
    },
    {
      "type": "block",
      "tag": "block"
    },
    {
      "type": "dns",
      "tag": "dns-out"
    }
  ],
  "route": {
    "rules": [
      {
        "protocol": "dns",
        "action": "route",
        "outbound": "dns-out"
      },
      {
        "geosite": "category-ads-all",
        "action": "route",
        "outbound": "block"
      },
      {
        "geosite": "cn",
        "action": "route",
        "outbound": "direct"
      },
      {
        "geoip": "cn",
        "action": "route",
        "outbound": "direct"
      },
      {
        "ip_cidr": [
          "10.0.0.0/8",
          "172.16.0.0/12",
          "192.168.0.0/16",
          "127.0.0.0/8"
        ],
        "action": "route",
        "outbound": "direct"
      }
    ],
    "rule_set": [],
    "final": "auto",
    "auto_detect_interface": true
  }
}
EOF

echo -e "${YELLOW}备份旧配置文件...${NC}"
if [ -f "$CONFIG_DIR/config-japan-lowrate.json" ]; then
    sudo cp "$CONFIG_DIR/config-japan-lowrate.json" "$CONFIG_DIR/config-japan-lowrate.json.bak"
    echo -e "${GREEN}✓ 已备份到 config-japan-lowrate.json.bak${NC}"
fi

echo -e "\n${YELLOW}安装更新后的配置文件...${NC}"
sudo cp /tmp/config-japan-lowrate-v1.12.json "$CONFIG_DIR/config-japan-lowrate.json"
sudo ln -sf "$CONFIG_DIR/config-japan-lowrate.json" "$CONFIG_DIR/config.json"

echo -e "${GREEN}✓ 配置文件已更新${NC}"

echo -e "\n${YELLOW}验证配置文件...${NC}"
if sudo /usr/local/bin/sing-box check -c "$CONFIG_DIR/config.json"; then
    echo -e "${GREEN}✓ 配置文件有效${NC}"
else
    echo -e "${RED}✗ 配置验证失败${NC}"
    echo -e "${YELLOW}恢复备份...${NC}"
    if [ -f "$CONFIG_DIR/config-japan-lowrate.json.bak" ]; then
        sudo cp "$CONFIG_DIR/config-japan-lowrate.json.bak" "$CONFIG_DIR/config-japan-lowrate.json"
    fi
    exit 1
fi

echo -e "\n${YELLOW}重启 sing-box 服务...${NC}"
sudo systemctl restart sing-box
sleep 3

if sudo systemctl is-active --quiet sing-box; then
    echo -e "${GREEN}✓ sing-box 服务运行中${NC}"
    
    echo -e "\n${BLUE}服务状态:${NC}"
    sudo systemctl status sing-box --no-pager -l | head -15
    
    echo -e "\n${GREEN}========================================${NC}"
    echo -e "${GREEN}✓ 配置更新完成！${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "${YELLOW}主要变更:${NC}"
    echo "  1. DNS 服务器格式更新（添加 address_resolver）"
    echo "  2. 路由规则添加 action 字段"
    echo "  3. 添加 rule_set 字段（空数组）"
    echo ""
    echo -e "${YELLOW}测试代理:${NC}"
    echo "  export http_proxy=http://127.0.0.1:12334"
    echo "  export https_proxy=http://127.0.0.1:12334"
    echo "  curl -I google.com"
    echo ""
    echo -e "${YELLOW}如有问题，可恢复备份:${NC}"
    echo "  sudo cp $CONFIG_DIR/config-japan-lowrate.json.bak $CONFIG_DIR/config-japan-lowrate.json"
    echo "  sudo systemctl restart sing-box"
    echo ""
else
    echo -e "${RED}✗ 服务启动失败${NC}"
    echo -e "${YELLOW}查看日志:${NC}"
    sudo journalctl -u sing-box -n 30 --no-pager
    exit 1
fi

# 清理临时文件
rm -f /tmp/config-japan-lowrate-v1.12.json
