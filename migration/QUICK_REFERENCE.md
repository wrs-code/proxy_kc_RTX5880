# 快速参考卡片

## 🎯 迁移到 Nvidia Jetson (Ubuntu 18.04)

---

### 📋 三步完成

```bash
# 第 1 步: x86 系统上
./0_download_all_for_jetson.sh

# 第 2 步: 传输
scp jetson-singbox-offline-*.tar.gz jetson@ip:~/

# 第 3 步: Jetson 上
tar -xzf jetson-*.tar.gz && cd offline-package && sudo ./install_offline.sh
```

---

### 🔧 常用命令

```bash
# 服务管理
sudo systemctl start sing-box      # 启动
sudo systemctl stop sing-box       # 停止
sudo systemctl restart sing-box    # 重启
sudo systemctl status sing-box     # 状态
sudo systemctl enable sing-box     # 开机自启

# 查看日志
sudo journalctl -u sing-box -f              # 实时日志
sudo journalctl -u sing-box -n 50           # 最近50条

# 验证配置
sudo sing-box check -c /etc/sing-box/config.json

# 测试代理
export http_proxy=http://127.0.0.1:12334
curl https://www.google.com
curl https://api.ipify.org  # 查看出口IP
```

---

### 📁 关键文件位置

```
/usr/local/bin/sing-box              # 二进制
/etc/sing-box/config.json            # 配置
/var/lib/sing-box/geoip.db          # GeoIP数据库
/var/lib/sing-box/geosite.db        # GeoSite数据库
/etc/systemd/system/sing-box.service # 服务
~/wrs/proxy/proxy.sh                 # 管理脚本
```

---

### 🆘 故障排除

```bash
# 问题: 服务启动失败
sudo journalctl -u sing-box -n 100
sudo sing-box check -c /etc/sing-box/config.json

# 问题: 端口被占用
sudo ss -tlnp | grep 12334
sudo lsof -i :12334

# 问题: 数据库缺失
ls -lh /var/lib/sing-box/
# 重新下载: ./3_update_databases.sh

# 问题: CA 证书错误 (Ubuntu 18.04)
sudo apt-get update
sudo apt-get install -y ca-certificates
sudo update-ca-certificates
```

---

### 🎛️ Jetson 特定

```bash
# 查看 Jetson 信息
cat /etc/nv_tegra_release
jtop  # 需要安装: pip install jetson-stats

# 电源模式 (Jetson Nano)
sudo /usr/sbin/nvpmodel -q      # 查看当前模式
sudo /usr/sbin/nvpmodel -m 0    # 10W 模式 (推荐)
sudo /usr/sbin/nvpmodel -m 1    # 5W 模式

# 温度监控
cat /sys/devices/virtual/thermal/thermal_zone*/temp
# 温度单位是毫度 (÷1000 = 摄氏度)
```

---

### 📦 脚本功能

| 脚本 | 功能 | 位置 |
|------|------|------|
| `0_download_all_for_jetson.sh` | 下载ARM64资源 | x86系统 |
| `1_export.sh` | 导出配置 | x86系统 |
| `2_import_arm.sh` | 在线安装 | Jetson |
| `3_update_databases.sh` | 更新数据库 | 通用 |

---

### 🔄 更新流程

```bash
# 更新 sing-box
wget https://github.com/SagerNet/sing-box/releases/download/v1.9.7/sing-box-1.9.7-linux-arm64.tar.gz
tar -xzf sing-box-1.9.7-linux-arm64.tar.gz
sudo cp sing-box-1.9.7-linux-arm64/sing-box /usr/local/bin/
sudo systemctl restart sing-box

# 更新数据库
./3_update_databases.sh
# 或在 x86 系统下载后传输
```

---

### 📊 性能检查

```bash
# CPU 使用
top -p $(pgrep sing-box)

# 内存使用
ps aux | grep sing-box

# 网络连接
sudo ss -tlnp | grep sing-box

# 系统资源
free -h
df -h
```

---

### 🎨 管理脚本

```bash
cd ~/wrs/proxy
./proxy.sh  # 交互式菜单

# 或命令行模式
./proxy.sh start      # 启动服务
./proxy.sh stop       # 停止服务
./proxy.sh test       # 测试代理
./proxy.sh rule       # 切换规则模式
```

---

### 🔑 默认配置

- **端口**: 12334 (HTTP/SOCKS5 混合)
- **监听**: 127.0.0.1 (本地)
- **模式**: 规则模式 (国内直连)
- **日志级别**: info

---

### ⚡ 快速测试

```bash
# 一键测试脚本
cat << 'TEST' > test_proxy.sh
#!/bin/bash
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334

echo "1. 检查服务状态..."
systemctl is-active sing-box && echo "✓ 服务运行中" || echo "✗ 服务未运行"

echo -e "\n2. 测试 Google..."
curl -Is https://www.google.com | head -1

echo -e "\n3. 查看出口 IP..."
curl -s https://api.ipify.org

echo -e "\n4. 测试百度 (直连)..."
curl -Is https://www.baidu.com | head -1

unset http_proxy https_proxy
TEST

chmod +x test_proxy.sh
./test_proxy.sh
```

---

### 📞 获取帮助

- 查看文档: `cat START_HERE.md`
- Jetson指南: `cat JETSON_GUIDE.md`
- 完整文档: `cat README.md`
- 检查清单: `cat CHECKLIST.md`

---

**提示**: 保存此文件到 Jetson，方便随时查阅！
