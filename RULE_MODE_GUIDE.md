# Sing-box 规则代理配置指南

## 📌 什么是规则代理？

**全局代理模式**：所有流量都走代理（当前模式）
- ✅ 简单直接
- ❌ 国内网站也走代理，速度慢
- ❌ 浪费流量

**规则代理模式**（推荐）：智能分流
- ✅ 国内网站/IP 直连（快速）
- ✅ 国外网站/IP 走代理
- ✅ 自动拦截广告域名
- ✅ 节省流量

## 🚀 快速切换到规则模式

```bash
cd ~/wrs/proxy
./switch-mode.sh
# 选择 1) 切换到规则模式
```

或直接命令行：
```bash
cd ~/wrs/proxy
./switch-mode.sh rule
```

## 📖 详细说明

### 1. 切换模式工具

```bash
cd ~/wrs/proxy
./switch-mode.sh
```

**菜单选项：**
- `1` - 切换到规则模式（国内直连，国外代理）
- `2` - 切换到全局模式（所有流量走代理）
- `3` - 测试当前模式
- `4` - 查看规则说明
- `5` - 查看服务状态

**命令行模式：**
```bash
./switch-mode.sh rule      # 切换到规则模式
./switch-mode.sh global    # 切换到全局模式
./switch-mode.sh test      # 测试连接
./switch-mode.sh status    # 查看当前模式
```

### 2. 规则模式的分流规则

配置会自动按以下优先级处理流量：

1. **DNS 查询** → DNS 出站
2. **广告域名** (category-ads-all) → 拦截 ❌
3. **国内域名** (geosite:cn) → 直连 🇨🇳
4. **国内 IP** (geoip:cn) → 直连 🇨🇳
5. **局域网 IP** (192.168.x.x, 10.x.x.x) → 直连 🏠
6. **其他所有流量** → 代理 🌍

### 3. 首次切换需要下载的文件

规则模式需要 GeoIP 和 GeoSite 数据库：
- `/var/lib/sing-box/geoip.db` - IP 地址库
- `/var/lib/sing-box/geosite.db` - 域名库

**自动下载**：切换脚本会自动从 GitHub 下载（如失败会用镜像）

**手动下载**（如果自动失败）：
```bash
sudo mkdir -p /var/lib/sing-box

# 下载 GeoIP
sudo wget -O /var/lib/sing-box/geoip.db \
  https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db

# 下载 GeoSite
sudo wget -O /var/lib/sing-box/geosite.db \
  https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db
```

### 4. 配置文件说明

**规则模式配置**：`~/wrs/proxy/rule-mode-config.json`

**关键配置部分：**

```json
"route": {
  "rules": [
    {
      "protocol": "dns",
      "outbound": "dns-out"
    },
    {
      "geosite": "category-ads-all",
      "outbound": "block"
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
      "ip_cidr": ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"],
      "outbound": "direct"
    }
  ],
  "final": "auto"
}
```

### 5. 测试规则是否生效

```bash
# 切换后测试
cd ~/wrs/proxy
./switch-mode.sh test
```

**应该看到：**
- ✅ Google 连接成功（走代理，显示国外 IP）
- ✅ Baidu 连接成功（直连，应该更快）

**手动测试：**
```bash
# 设置代理
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334

# 测试国外网站
curl https://www.google.com
curl https://api.ipify.org  # 查看出口 IP

# 测试国内网站
curl https://www.baidu.com
curl https://www.taobao.com
```

### 6. 常见问题

**Q: 切换后某些国外网站无法访问？**
A: 可能是规则未生效，检查：
```bash
sudo systemctl status sing-box
sudo journalctl -u sing-box -f
```

**Q: 如何添加自定义规则？**
A: 编辑 `/etc/sing-box/config.json` 的 `route.rules` 部分：
```json
{
  "domain": ["example.com"],
  "outbound": "direct"  // 或 "auto"（代理）
}
```

**Q: 如何回退到全局模式？**
A: 
```bash
./switch-mode.sh global
# 或菜单选择 2
```

**Q: 数据库需要更新吗？**
A: 建议每月更新一次：
```bash
sudo wget -O /var/lib/sing-box/geoip.db \
  https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db
sudo wget -O /var/lib/sing-box/geosite.db \
  https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db
sudo systemctl restart sing-box
```

## 🎯 推荐使用场景

### 规则模式适合：
- ✅ 日常开发工作
- ✅ 同时访问国内外网站
- ✅ 需要节省流量
- ✅ 自动拦截广告

### 全局模式适合：
- ✅ 需要全部流量走代理
- ✅ 测试特定网络环境
- ✅ 规则模式出现问题时的备选方案

## 📝 备份说明

切换前会自动备份：
- 当前配置 → `/etc/sing-box/config.json.backup.时间戳`
- 原始全局配置 → `/etc/sing-box/config.json.backup`

## 🔧 管理命令总结

```bash
# 切换模式
cd ~/wrs/proxy
./switch-mode.sh         # 交互式菜单
./switch-mode.sh rule    # 切换到规则模式
./switch-mode.sh global  # 切换到全局模式
./switch-mode.sh test    # 测试连接

# 代理管理（原有功能保持不变）
./proxy.sh quick         # 快速启动
./proxy.sh start         # 启动服务
./proxy.sh stop          # 停止服务
./proxy.sh restart       # 重启服务
```

## ⚡ 最佳实践

1. **首次使用**：先用规则模式，如有问题再切回全局
2. **定期更新**：每月更新 GeoIP/GeoSite 数据库
3. **监控日志**：切换后查看日志确认无错误
4. **测试验证**：切换后执行测试确认分流正常

---

**需要帮助？**
查看日志：`sudo journalctl -u sing-box -f`
查看状态：`sudo systemctl status sing-box`
