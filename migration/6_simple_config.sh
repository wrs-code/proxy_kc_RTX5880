#!/bin/bash

# ================================================
# 创建简化版配置（无 GeoIP/GeoSite 依赖）
# ================================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   创建简化版 sing-box 配置${NC}"
echo -e "${GREEN}========================================${NC}\n"

CONFIG_DIR="/etc/sing-box"

# 创建简化配置（不使用 geosite/geoip）
cat > /tmp/config-simple.json <<'EOF'
{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "dns": {
    "servers": [
      {
        "tag": "cloudflare",
        "address": "1.1.1.1"
      },
      {
        "tag": "ali",
        "address": "223.5.5.5"
      }
    ],
    "rules": [],
    "final": "cloudflare",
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
    }
  ],
  "route": {
    "rules": [
      {
        "ip_cidr": [
          "10.0.0.0/8",
          "172.16.0.0/12",
          "192.168.0.0/16",
          "127.0.0.0/8"
        ],
        "outbound": "direct"
      }
    ],
    "final": "auto",
    "auto_detect_interface": true
  }
}
EOF

echo -e "${YELLOW}备份当前配置...${NC}"
sudo cp "$CONFIG_DIR/config.json" "$CONFIG_DIR/config.json.backup.$(date +%Y%m%d_%H%M%S)" 2>/dev/null || true

echo -e "\n${YELLOW}安装简化配置...${NC}"
sudo cp /tmp/config-simple.json "$CONFIG_DIR/config.json"
echo -e "${GREEN}✓ 配置已安装${NC}"

echo -e "\n${YELLOW}验证配置...${NC}"
if sudo /usr/local/bin/sing-box check -c "$CONFIG_DIR/config.json" 2>&1; then
    echo -e "${GREEN}✓ 配置验证通过！${NC}"
else
    echo -e "${RED}✗ 配置验证失败${NC}"
    exit 1
fi

echo -e "\n${YELLOW}重启服务...${NC}"
sudo systemctl restart sing-box
sleep 3

if sudo systemctl is-active --quiet sing-box; then
    echo -e "${GREEN}✓ sing-box 服务运行中${NC}"
    
    echo -e "\n${BLUE}服务状态:${NC}"
    sudo systemctl status sing-box --no-pager -l | head -10
    
    echo -e "\n${GREEN}========================================${NC}"
    echo -e "${GREEN}✓✓✓ 配置成功！代理已就绪！✓✓✓${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "${YELLOW}配置说明:${NC}"
    echo "  - 移除了所有 geosite/geoip 规则"
    echo "  - 仅保留内网直连规则"
    echo "  - 所有其他流量通过代理"
    echo "  - 监听端口: 127.0.0.1:12334"
    echo ""
    echo -e "${YELLOW}设置代理环境变量:${NC}"
    echo "  ${BLUE}export http_proxy=http://127.0.0.1:12334${NC}"
    echo "  ${BLUE}export https_proxy=http://127.0.0.1:12334${NC}"
    echo ""
    echo -e "${YELLOW}测试代理:${NC}"
    echo "  ${BLUE}curl -I https://www.google.com${NC}"
    echo "  ${BLUE}curl ipinfo.io${NC}"
    echo ""
    echo -e "${YELLOW}永久设置（添加到 ~/.bashrc）:${NC}"
    echo "  echo 'export http_proxy=http://127.0.0.1:12334' >> ~/.bashrc"
    echo "  echo 'export https_proxy=http://127.0.0.1:12334' >> ~/.bashrc"
    echo "  source ~/.bashrc"
    echo ""
    echo -e "${YELLOW}查看日志:${NC}"
    echo "  ${BLUE}sudo journalctl -u sing-box -f${NC}"
    echo ""
else
    echo -e "${RED}✗ 服务启动失败${NC}"
    sudo journalctl -u sing-box -n 30 --no-pager
    exit 1
fi

rm -f /tmp/config-simple.json
