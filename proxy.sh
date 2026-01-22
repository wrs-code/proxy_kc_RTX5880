#!/bin/bash

# 0.1倍率节点代理管理器 - 支持订阅更新与区域筛选
# 修改订阅URL请编辑SUBSCRIPTION_URL变量

# ============ 配置 ============
SUBSCRIPTION_URL="https://webget.yfjc.xyz/api/v1/client/subscribe?token=f45777f686af2cdd26a17393d8c3e5b7"
YAML_FILE="$HOME/proxy/RHw3cD6AyYNe.yaml"
BACKUP_DIR="$HOME/proxy/backups"
CONFIG_DIR="/etc/sing-box"
LOCAL_CONFIG="$HOME/proxy/config.json"
BASHRC="$HOME/.bashrc"
PROXY_PORT=12334
MAX_BACKUPS=10

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# ============ 备份功能 ============

# 备份YAML文件
backup_yaml() {
    if [ ! -f "$YAML_FILE" ]; then
        return 0
    fi

    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="$BACKUP_DIR/RHw3cD6AyYNe_${timestamp}.yaml"

    mkdir -p "$BACKUP_DIR"
    cp "$YAML_FILE" "$backup_file"
    echo -e "${GREEN}✓ 已备份: $(basename $backup_file)${NC}"

    # 清理旧备份，保留最新10个
    cleanup_old_backups
}

# 清理旧备份
cleanup_old_backups() {
    local backup_count=$(ls -1 "$BACKUP_DIR"/RHw3cD6AyYNe_*.yaml 2>/dev/null | wc -l)
    if [ $backup_count -gt $MAX_BACKUPS ]; then
        ls -1t "$BACKUP_DIR"/RHw3cD6AyYNe_*.yaml | tail -n +$((MAX_BACKUPS + 1)) | xargs rm -f
        echo -e "${YELLOW}✓ 清理了 $((backup_count - MAX_BACKUPS)) 个旧备份${NC}"
    fi
}

# 列出备份
list_backups() {
    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}可用备份:${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    local backups=($(ls -1t "$BACKUP_DIR"/RHw3cD6AyYNe_*.yaml 2>/dev/null))
    if [ ${#backups[@]} -eq 0 ]; then
        echo -e "${YELLOW}暂无备份${NC}"
        return 1
    fi

    local idx=1
    for backup in "${backups[@]}"; do
        local filename=$(basename "$backup")
        local timestamp=$(echo "$filename" | sed 's/RHw3cD6AyYNe_\(.*\)\.yaml/\1/')
        local size=$(du -h "$backup" | cut -f1)
        echo -e "${idx}. ${filename} (${size})"
        ((idx++))
    done
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# 恢复备份
restore_backup() {
    list_backups || return 1

    echo -n "选择要恢复的备份 (0取消): "
    read -r choice

    [ "$choice" = "0" ] && return 0

    local backups=($(ls -1t "$BACKUP_DIR"/RHw3cD6AyYNe_*.yaml 2>/dev/null))
    if [ $choice -ge 1 ] && [ $choice -le ${#backups[@]} ]; then
        local backup_file="${backups[$((choice - 1))]}"
        cp "$backup_file" "$YAML_FILE"
        echo -e "${GREEN}✓ 已恢复备份: $(basename $backup_file)${NC}"
    else
        echo -e "${RED}无效选项${NC}"
    fi
}

# ============ 订阅更新 ============

# 更新订阅
update_subscription() {
    echo -e "${YELLOW}正在更新订阅...${NC}"

    # 备份当前YAML
    backup_yaml

    # 下载订阅
    local temp_file=$(mktemp)
    if ! curl -L -s -m 30 "$SUBSCRIPTION_URL" -o "$temp_file"; then
        echo -e "${RED}✗ 下载失败，保留原配置${NC}"
        rm -f "$temp_file"
        return 1
    fi

    # 检查下载内容是否为空
    if [ ! -s "$temp_file" ]; then
        echo -e "${RED}✗ 下载内容为空${NC}"
        rm -f "$temp_file"
        return 1
    fi

    # 检测内容格式
    local content_type="unknown"
    local first_line=$(head -c 200 "$temp_file" | tr -d '\r\n')

    # 检查是否是YAML格式（直接包含proxies:或mixed-port:等）
    if grep -qE "^(proxies:|mixed-port:|port:)" "$temp_file" 2>/dev/null; then
        content_type="yaml"
    # 检查是否是base64编码（只包含base64字符）
    elif echo "$first_line" | grep -qE '^[A-Za-z0-9+/=]+$'; then
        content_type="base64"
    # 检查是否是URI列表（以协议开头）
    elif echo "$first_line" | grep -qE '^(vmess|vless|trojan|ss|ssr|hysteria|hysteria2)://'; then
        content_type="uri"
    fi

    case $content_type in
        yaml)
            echo -e "${BLUE}检测到Clash YAML格式${NC}"
            ;;
        base64)
            echo -e "${BLUE}检测到base64编码，正在解码...${NC}"
            if ! base64 -d "$temp_file" > "${temp_file}.decoded" 2>/dev/null; then
                echo -e "${RED}✗ Base64解码失败${NC}"
                rm -f "$temp_file" "${temp_file}.decoded"
                return 1
            fi
            mv "${temp_file}.decoded" "$temp_file"

            # 解码后再检查格式
            if grep -qE "^(proxies:|mixed-port:)" "$temp_file" 2>/dev/null; then
                echo -e "${BLUE}解码后为Clash YAML格式${NC}"
            elif head -1 "$temp_file" | grep -qE '^(vmess|vless|trojan|ss|ssr|hysteria|hysteria2)://'; then
                echo -e "${BLUE}解码后为URI列表，正在转换为YAML...${NC}"
                convert_uri_to_yaml "$temp_file"
            else
                echo -e "${RED}✗ 解码后格式无法识别${NC}"
                rm -f "$temp_file"
                return 1
            fi
            ;;
        uri)
            echo -e "${BLUE}检测到URI列表格式，正在转换为YAML...${NC}"
            convert_uri_to_yaml "$temp_file"
            ;;
        *)
            echo -e "${RED}✗ 无法识别的订阅格式${NC}"
            rm -f "$temp_file"
            return 1
            ;;
    esac

    # 验证YAML格式（支持带空格缩进的proxies:）
    if ! grep -qE "^proxies:" "$temp_file"; then
        echo -e "${RED}✗ YAML格式无效，保留原配置${NC}"
        rm -f "$temp_file"
        return 1
    fi

    # 保存新订阅
    mv "$temp_file" "$YAML_FILE"
    echo -e "${GREEN}✓ 订阅更新成功${NC}"

    # 显示可用的0.1倍率节点统计
    show_01x_stats
}

# 将URI列表转换为Clash YAML格式
convert_uri_to_yaml() {
    local input_file="$1"
    local output_file="${input_file}.yaml"

    # 写入YAML头部
    cat > "$output_file" <<'YAML_HEADER'
mixed-port: 7890
allow-lan: false
mode: rule
log-level: info
proxies:
YAML_HEADER

    # 逐行解析URI并转换
    while IFS= read -r uri || [ -n "$uri" ]; do
        # 跳过空行
        [ -z "$uri" ] && continue
        uri=$(echo "$uri" | tr -d '\r')

        # 解析不同协议
        case "$uri" in
            hysteria2://*)
                parse_hysteria2_uri "$uri" >> "$output_file"
                ;;
            vless://*)
                parse_vless_uri "$uri" >> "$output_file"
                ;;
            vmess://*)
                parse_vmess_uri "$uri" >> "$output_file"
                ;;
            trojan://*)
                parse_trojan_uri "$uri" >> "$output_file"
                ;;
        esac
    done < "$input_file"

    mv "$output_file" "$input_file"
}

# 解析hysteria2 URI
parse_hysteria2_uri() {
    local uri="$1"
    # hysteria2://password@server:port/?params#name
    local content="${uri#hysteria2://}"
    local name="${content##*#}"
    name=$(echo "$name" | python3 -c "import sys,urllib.parse;print(urllib.parse.unquote(sys.stdin.read().strip()))" 2>/dev/null || echo "$name")
    content="${content%%#*}"

    local auth_server="${content%%\?*}"
    local params="${content#*\?}"
    [ "$params" = "$content" ] && params=""

    local password="${auth_server%%@*}"
    local server_port="${auth_server#*@}"
    local server="${server_port%%:*}"
    local port="${server_port##*:}"
    port="${port%%/*}"  # 移除端口后可能的斜杠

    # 解析参数
    local sni=""
    local insecure="false"
    if [ -n "$params" ]; then
        sni=$(echo "$params" | grep -oP 'sni=\K[^&]+' || echo "")
        [ "$(echo "$params" | grep -oP 'insecure=\K[^&]+')" = "1" ] && insecure="true"
    fi

    echo "    - { name: '$name', server: $server, port: $port, type: hysteria2, password: $password, sni: ${sni:-$server}, skip-cert-verify: $insecure, udp: true }"
}

# 解析vless URI
parse_vless_uri() {
    local uri="$1"
    # vless://uuid@server:port?params#name
    local content="${uri#vless://}"
    local name="${content##*#}"
    name=$(echo "$name" | python3 -c "import sys,urllib.parse;print(urllib.parse.unquote(sys.stdin.read().strip()))" 2>/dev/null || echo "$name")
    content="${content%%#*}"

    local auth_server="${content%%\?*}"
    local params="${content#*\?}"
    [ "$params" = "$content" ] && params=""

    local uuid="${auth_server%%@*}"
    local server_port="${auth_server#*@}"
    local server="${server_port%%:*}"
    local port="${server_port##*:}"

    # 解析参数
    local flow=$(echo "$params" | grep -oP 'flow=\K[^&]+' || echo "")
    local sni=$(echo "$params" | grep -oP 'sni=\K[^&]+' || echo "")
    local servername=$(echo "$params" | grep -oP 'servername=\K[^&]+' || echo "$sni")
    local network=$(echo "$params" | grep -oP 'type=\K[^&]+' || echo "tcp")

    if [ "$network" = "ws" ]; then
        local path=$(echo "$params" | grep -oP 'path=\K[^&]+' | python3 -c "import sys,urllib.parse;print(urllib.parse.unquote(sys.stdin.read().strip()))" 2>/dev/null || echo "/")
        local host=$(echo "$params" | grep -oP 'host=\K[^&]+' || echo "$server")
        echo "    - { name: '$name', type: vless, server: $server, port: $port, uuid: $uuid, tls: true, skip-cert-verify: false, servername: ${servername:-$server}, network: ws, ws-opts: { path: $path, headers: { Host: $host } } }"
    elif [ -n "$flow" ]; then
        echo "    - { name: '$name', type: vless, server: $server, port: $port, uuid: $uuid, tls: true, skip-cert-verify: false, flow: $flow, servername: ${servername:-$server} }"
    else
        echo "    - { name: '$name', type: vless, server: $server, port: $port, uuid: $uuid, tls: true, skip-cert-verify: false, servername: ${servername:-$server} }"
    fi
}

# 解析vmess URI (base64 encoded JSON)
parse_vmess_uri() {
    local uri="$1"
    local content="${uri#vmess://}"
    local json=$(echo "$content" | base64 -d 2>/dev/null)
    [ -z "$json" ] && return

    local name=$(echo "$json" | jq -r '.ps // .name // "vmess"' 2>/dev/null)
    local server=$(echo "$json" | jq -r '.add // .server' 2>/dev/null)
    local port=$(echo "$json" | jq -r '.port' 2>/dev/null)
    local uuid=$(echo "$json" | jq -r '.id // .uuid' 2>/dev/null)
    local aid=$(echo "$json" | jq -r '.aid // 0' 2>/dev/null)
    local cipher=$(echo "$json" | jq -r '.scy // "auto"' 2>/dev/null)

    echo "    - { name: '$name', type: vmess, server: $server, port: $port, uuid: $uuid, alterId: ${aid:-0}, cipher: ${cipher:-auto} }"
}

# 解析trojan URI
parse_trojan_uri() {
    local uri="$1"
    # trojan://password@server:port?params#name
    local content="${uri#trojan://}"
    local name="${content##*#}"
    name=$(echo "$name" | python3 -c "import sys,urllib.parse;print(urllib.parse.unquote(sys.stdin.read().strip()))" 2>/dev/null || echo "$name")
    content="${content%%#*}"

    local auth_server="${content%%\?*}"
    local password="${auth_server%%@*}"
    local server_port="${auth_server#*@}"
    local server="${server_port%%:*}"
    local port="${server_port##*:}"

    echo "    - { name: '$name', type: trojan, server: $server, port: $port, password: $password, sni: $server, skip-cert-verify: false }"
}

# 显示0.1倍率节点统计
show_01x_stats() {
    if [ ! -f "$YAML_FILE" ]; then
        return 0
    fi

    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}0.1倍率节点统计:${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    local total=$(grep -c "0\.1倍率" "$YAML_FILE" 2>/dev/null || echo "0")
    echo -e "总计: ${GREEN}${total}${NC} 个节点"

    # 按区域统计
    echo ""
    local jp=$(grep "0\.1倍率" "$YAML_FILE" | grep -c "🇯🇵\|日本" 2>/dev/null || echo "0")
    local us=$(grep "0\.1倍率" "$YAML_FILE" | grep -c "🇺🇸\|美国" 2>/dev/null || echo "0")
    local hk=$(grep "0\.1倍率" "$YAML_FILE" | grep -c "🇭🇰\|香港" 2>/dev/null || echo "0")
    local nl=$(grep "0\.1倍率" "$YAML_FILE" | grep -c "🇳🇱\|荷兰" 2>/dev/null || echo "0")

    [ $jp -gt 0 ] && echo -e "🇯🇵 日本: ${GREEN}${jp}${NC} 个"
    [ $us -gt 0 ] && echo -e "🇺🇸 美国: ${GREEN}${us}${NC} 个"
    [ $hk -gt 0 ] && echo -e "🇭🇰 香港: ${GREEN}${hk}${NC} 个"
    [ $nl -gt 0 ] && echo -e "🇳🇱 荷兰: ${GREEN}${nl}${NC} 个"

    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# ============ YAML解析 ============

# 提取YAML字段（简化版解析器）
parse_yaml_field() {
    local line="$1"
    local field="$2"

    # 提取 field: value 格式 (使用word boundary确保精确匹配)
    echo "$line" | grep -oP "(?<=\b${field}: )[^,}]+" | sed "s/'//g" | sed 's/"//g' | xargs
}

# ============ 区域节点选择 ============

# 选择区域节点
select_regional_nodes() {
    if [ ! -f "$YAML_FILE" ]; then
        echo -e "${RED}错误: YAML文件不存在，请先更新订阅${NC}"
        return 1
    fi

    # 提取所有0.1倍率节点
    local nodes_file=$(mktemp)
    grep "0\.1倍率" "$YAML_FILE" > "$nodes_file"

    if [ ! -s "$nodes_file" ]; then
        echo -e "${RED}未找到0.1倍率节点${NC}"
        rm -f "$nodes_file"
        return 1
    fi

    # 统计各区域节点数量
    local jp_count=$(grep -c "🇯🇵\|日本" "$nodes_file" 2>/dev/null || echo "0")
    local us_count=$(grep -c "🇺🇸\|美国" "$nodes_file" 2>/dev/null || echo "0")
    local hk_count=$(grep -c "🇭🇰\|香港" "$nodes_file" 2>/dev/null || echo "0")
    local nl_count=$(grep -c "🇳🇱\|荷兰" "$nodes_file" 2>/dev/null || echo "0")

    # 显示区域选择菜单
    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}可用的 0.1倍率 节点区域${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    local menu_idx=1
    declare -A region_map

    if [ $jp_count -gt 0 ]; then
        echo -e "${menu_idx}. 🇯🇵 日本     (${jp_count}节点)"
        region_map[$menu_idx]="jp"
        ((menu_idx++))
    fi

    if [ $us_count -gt 0 ]; then
        echo -e "${menu_idx}. 🇺🇸 美国     (${us_count}节点)"
        region_map[$menu_idx]="us"
        ((menu_idx++))
    fi

    if [ $hk_count -gt 0 ]; then
        echo -e "${menu_idx}. 🇭🇰 香港     (${hk_count}节点)"
        region_map[$menu_idx]="hk"
        ((menu_idx++))
    fi

    if [ $nl_count -gt 0 ]; then
        echo -e "${menu_idx}. 🇳🇱 荷兰     (${nl_count}节点)"
        region_map[$menu_idx]="nl"
        ((menu_idx++))
    fi

    echo -e "0. 返回"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -n "选择区域: "
    read -r choice

    [ "$choice" = "0" ] && { rm -f "$nodes_file"; return 0; }

    if [ -z "${region_map[$choice]}" ]; then
        echo -e "${RED}无效选项${NC}"
        rm -f "$nodes_file"
        return 1
    fi

    local region="${region_map[$choice]}"

    # 根据区域筛选节点
    case $region in
        jp) grep "🇯🇵\|日本" "$nodes_file" > "${nodes_file}.filtered" ;;
        us) grep "🇺🇸\|美国" "$nodes_file" > "${nodes_file}.filtered" ;;
        hk) grep "🇭🇰\|香港" "$nodes_file" > "${nodes_file}.filtered" ;;
        nl) grep "🇳🇱\|荷兰" "$nodes_file" > "${nodes_file}.filtered" ;;
    esac

    # 转换并应用配置
    convert_to_singbox "${nodes_file}.filtered" "$region"

    rm -f "$nodes_file" "${nodes_file}.filtered"
}

# ============ Clash到sing-box转换 ============

# 转换为sing-box格式
convert_to_singbox() {
    local nodes_file="$1"
    local region="$2"

    echo -e "\n${YELLOW}正在转换配置...${NC}"

    # 备份当前配置
    [ -f "$LOCAL_CONFIG" ] && cp "$LOCAL_CONFIG" "${LOCAL_CONFIG}.bak"

    # 开始构建sing-box配置
    local outbounds_json="["
    local urltest_outbounds="["
    local node_idx=1

    while IFS= read -r line; do
        # 跳过空行
        [ -z "$line" ] && continue

        # 提取字段
        local name=$(parse_yaml_field "$line" "name")
        local server=$(parse_yaml_field "$line" "server")
        local port=$(parse_yaml_field "$line" "port")
        local type=$(parse_yaml_field "$line" "type")

        # 生成tag
        local tag="${region}${node_idx}"

        case $type in
            hysteria2)
                local password=$(parse_yaml_field "$line" "password")
                local sni=$(parse_yaml_field "$line" "sni")
                local skip_verify=$(parse_yaml_field "$line" "skip-cert-verify")

                [ "$skip_verify" = "true" ] && skip_verify="true" || skip_verify="false"

                outbounds_json+="{\"type\":\"hysteria2\",\"tag\":\"$tag\",\"server\":\"$server\",\"server_port\":$port,\"password\":\"$password\",\"tls\":{\"enabled\":true,\"server_name\":\"$sni\",\"insecure\":$skip_verify}},"
                urltest_outbounds+="\"$tag\","
                ;;

            vless)
                local uuid=$(parse_yaml_field "$line" "uuid")
                local flow=$(parse_yaml_field "$line" "flow")
                local servername=$(parse_yaml_field "$line" "servername")
                local network=$(parse_yaml_field "$line" "network")

                if [ "$network" = "ws" ]; then
                    # WebSocket传输
                    local ws_path=$(echo "$line" | grep -oP '(?<=path: )[^,}]+' | sed "s/'//g" | xargs)
                    local ws_host=$(echo "$line" | grep -oP '(?<=Host: )[^,}]+' | sed "s/'//g" | xargs)

                    outbounds_json+="{\"type\":\"vless\",\"tag\":\"$tag\",\"server\":\"$server\",\"server_port\":$port,\"uuid\":\"$uuid\",\"tls\":{\"enabled\":true,\"server_name\":\"$servername\"},\"transport\":{\"type\":\"ws\",\"path\":\"$ws_path\",\"headers\":{\"Host\":\"$ws_host\"}}},"
                else
                    # Reality/Vision传输
                    if [ -n "$flow" ]; then
                        outbounds_json+="{\"type\":\"vless\",\"tag\":\"$tag\",\"server\":\"$server\",\"server_port\":$port,\"uuid\":\"$uuid\",\"flow\":\"$flow\",\"tls\":{\"enabled\":true,\"server_name\":\"$servername\"}},"
                    else
                        outbounds_json+="{\"type\":\"vless\",\"tag\":\"$tag\",\"server\":\"$server\",\"server_port\":$port,\"uuid\":\"$uuid\",\"tls\":{\"enabled\":true,\"server_name\":\"$servername\"}},"
                    fi
                fi
                urltest_outbounds+="\"$tag\","
                ;;

            vmess)
                local uuid=$(parse_yaml_field "$line" "uuid")
                local alterId=$(parse_yaml_field "$line" "alterId")
                local cipher=$(parse_yaml_field "$line" "cipher")

                outbounds_json+="{\"type\":\"vmess\",\"tag\":\"$tag\",\"server\":\"$server\",\"server_port\":$port,\"uuid\":\"$uuid\",\"alter_id\":${alterId:-0},\"security\":\"${cipher:-auto}\"},"
                urltest_outbounds+="\"$tag\","
                ;;
        esac

        ((node_idx++))
    done < "$nodes_file"

    # 移除末尾逗号
    outbounds_json="${outbounds_json%,}"
    urltest_outbounds="${urltest_outbounds%,}"

    # 关闭数组
    outbounds_json+="]"
    urltest_outbounds+="]"

    # 构建完整配置
    cat > "$LOCAL_CONFIG" <<EOF
{
  "log": {
    "level": "info",
    "timestamp": true
  },
  "dns": {
    "servers": [
      {
        "tag": "dns-remote",
        "address": "https://1.1.1.1/dns-query"
      },
      {
        "tag": "dns-direct",
        "address": "223.5.5.5",
        "detour": "direct"
      }
    ],
    "rules": [
      {
        "geosite": "cn",
        "server": "dns-direct"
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
      "listen_port": $PROXY_PORT,
      "sniff": true
    }
  ],
  "outbounds": [
    {
      "type": "urltest",
      "tag": "auto",
      "outbounds": $urltest_outbounds,
      "url": "http://www.gstatic.com/generate_204",
      "interval": "3m",
      "tolerance": 50
    },
$(echo "$outbounds_json" | jq -c '.[]' | sed 's/^/    /' | sed 's/$/,/')
    {
      "type": "direct",
      "tag": "direct"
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
        "outbound": "dns-out"
      },
      {
        "geosite": "cn",
        "outbound": "direct"
      },
      {
        "geoip": "cn",
        "outbound": "direct"
      },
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

    # 验证配置
    if command -v jq &>/dev/null; then
        if ! jq empty "$LOCAL_CONFIG" 2>/dev/null; then
            echo -e "${RED}✗ 配置JSON格式错误，恢复备份${NC}"
            [ -f "${LOCAL_CONFIG}.bak" ] && mv "${LOCAL_CONFIG}.bak" "$LOCAL_CONFIG"
            return 1
        fi
    fi

    echo -e "${GREEN}✓ 配置转换成功 (${node_idx} 个节点)${NC}"

    # 询问是否应用配置
    echo -n "是否立即应用配置并重启服务? (y/n): "
    read -r apply_choice
    if [ "$apply_choice" = "y" ] || [ "$apply_choice" = "Y" ]; then
        apply_config
    fi
}

# ============ 核心服务管理 ============

# 检查服务状态
check_service() {
    if systemctl is-active --quiet sing-box; then
        echo -e "${GREEN}✓ sing-box 运行中${NC}"
        return 0
    else
        echo -e "${RED}✗ sing-box 未运行${NC}"
        return 1
    fi
}

# 启动服务
start_service() {
    echo -e "${YELLOW}启动 sing-box...${NC}"
    sudo systemctl start sing-box
    sleep 2
    check_service
}

# 停止服务
stop_service() {
    echo -e "${YELLOW}停止 sing-box...${NC}"
    sudo systemctl stop sing-box
    echo -e "${GREEN}✓ 已停止${NC}"
}

# 重启服务
restart_service() {
    echo -e "${YELLOW}重启 sing-box...${NC}"
    sudo systemctl restart sing-box
    sleep 2
    check_service
}

# 应用配置
apply_config() {
    if [ ! -f "$LOCAL_CONFIG" ]; then
        echo -e "${RED}错误: 配置文件不存在: $LOCAL_CONFIG${NC}"
        return 1
    fi

    echo -e "${YELLOW}应用配置...${NC}"
    sudo cp "$LOCAL_CONFIG" "$CONFIG_DIR/config.json"
    restart_service
}

# 确保 GeoIP/GeoSite 数据库存在
ensure_geodata() {
    sudo mkdir -p /var/lib/sing-box

    if [ ! -f /var/lib/sing-box/geoip.db ]; then
        echo -e "${YELLOW}下载 geoip.db...${NC}"
        sudo wget -q --show-progress -O /var/lib/sing-box/geoip.db \
            https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db 2>/dev/null || \
        sudo wget -q --show-progress -O /var/lib/sing-box/geoip.db \
            https://ghproxy.com/https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db
    fi

    if [ ! -f /var/lib/sing-box/geosite.db ]; then
        echo -e "${YELLOW}下载 geosite.db...${NC}"
        sudo wget -q --show-progress -O /var/lib/sing-box/geosite.db \
            https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db 2>/dev/null || \
        sudo wget -q --show-progress -O /var/lib/sing-box/geosite.db \
            https://ghproxy.com/https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db
    fi
}

# ============ 代理环境变量 ============

# 当前 Shell 启用代理
proxy_on() {
    export http_proxy=http://127.0.0.1:$PROXY_PORT
    export https_proxy=http://127.0.0.1:$PROXY_PORT
    export all_proxy=socks5://127.0.0.1:$PROXY_PORT
    export no_proxy=localhost,127.0.0.1,192.168.0.0/16,10.0.0.0/8
    echo -e "${GREEN}✓ 代理已启用 (当前Shell)${NC}"
}

# 当前 Shell 禁用代理
proxy_off() {
    unset http_proxy https_proxy all_proxy
    echo -e "${YELLOW}✓ 代理已禁用 (当前Shell)${NC}"
}

# ============ 测试 ============

# 测试代理
test_proxy() {
    echo -e "${YELLOW}测试代理连接...${NC}"

    if curl -s -m 5 --proxy http://127.0.0.1:$PROXY_PORT https://www.google.com > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Google 连接成功${NC}"
    else
        echo -e "${RED}✗ Google 连接失败${NC}"
    fi

    IP=$(curl -s -m 5 --proxy http://127.0.0.1:$PROXY_PORT https://api.ipify.org)
    [ -n "$IP" ] && echo -e "${GREEN}出口 IP: $IP${NC}"
}

# 获取当前出口IP
get_exit_ip() {
    curl -s -m 3 --proxy http://127.0.0.1:$PROXY_PORT https://api.ipify.org 2>/dev/null || echo "未知"
}

# ============ 查看日志 ============
view_logs() {
    sudo journalctl -u sing-box -f
}

# ============ 菜单界面 ============

# 显示状态
show_status() {
    local service_status="✗ 未运行"
    local service_color=$RED
    if systemctl is-active --quiet sing-box; then
        service_status="✓ 运行中"
        service_color=$GREEN
    fi

    local exit_ip=$(get_exit_ip)

    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}🌐 0.1倍率节点代理管理器${NC}  [sing-box: ${service_color}${service_status}${NC}]"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "出口IP: ${GREEN}${exit_ip}${NC}"
    echo ""
}

# 显示菜单
show_menu() {
    show_status

    echo -e "${BLUE}[订阅]${NC} 1.更新订阅 2.选择区域 3.备份还原  ${BLUE}[服务]${NC} 4.启动 5.停止 6.重启"
    echo -e "${BLUE}[代理]${NC} 7.Shell启用 8.Shell禁用  ${BLUE}[测试]${NC} 9.连接测试 10.日志 0.退出"
    echo ""
    echo -n "选项: "
}

# ============ 主逻辑 ============

# 检查依赖
check_dependencies() {
    local missing=""

    command -v curl &>/dev/null || missing="curl "
    command -v jq &>/dev/null || missing+="jq "

    if [ -n "$missing" ]; then
        echo -e "${YELLOW}缺少依赖: ${missing}${NC}"
        echo -e "${YELLOW}安装命令: ${BOLD}sudo apt install ${missing}${NC}"
        echo -n "是否现在安装? (y/n): "
        read -r install_choice
        if [ "$install_choice" = "y" ] || [ "$install_choice" = "Y" ]; then
            sudo apt update && sudo apt install -y $missing
        fi
    fi
}

# 主菜单循环
main_menu() {
    check_dependencies

    while true; do
        show_menu
        read -r choice
        case $choice in
            1) update_subscription ;;
            2) select_regional_nodes ;;
            3) restore_backup ;;
            4) start_service ;;
            5) stop_service ;;
            6) restart_service ;;
            7) proxy_on ;;
            8) proxy_off ;;
            9) test_proxy ;;
            10) view_logs ;;
            0) echo -e "${GREEN}再见！${NC}"; exit 0 ;;
            *) echo -e "${RED}无效选项${NC}" ;;
        esac

        echo ""
        echo -n "按回车继续..."
        read
    done
}

# 命令行参数处理
if [ $# -eq 0 ]; then
    main_menu
else
    case $1 in
        update) update_subscription ;;
        select) select_regional_nodes ;;
        backup) list_backups ;;
        restore) restore_backup ;;
        start) start_service ;;
        stop) stop_service ;;
        restart) restart_service ;;
        status) show_status ;;
        logs) view_logs ;;
        on) proxy_on ;;
        off) proxy_off ;;
        test) test_proxy ;;
        *)
            echo "用法: $0 {update|select|backup|restore|start|stop|restart|status|logs|on|off|test}"
            echo ""
            echo "  update   更新订阅        select   选择区域"
            echo "  backup   列出备份       restore  恢复备份"
            echo "  start    启动服务       stop     停止服务"
            echo "  restart  重启服务       status   查看状态"
            echo "  logs     查看日志       on       Shell启用"
            echo "  off      Shell禁用      test     测试连接"
            ;;
    esac
fi
