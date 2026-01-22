# Nvidia Jetson 专用迁移指南

从 x86 Linux 迁移 sing-box 代理到 Nvidia Jetson (Ubuntu 18.04) 的完整指南

---

## 🎯 目标环境

- **设备**: Nvidia Jetson (Nano/TX2/Xavier/Orin 等)
- **架构**: ARM64 (aarch64)
- **系统**: Ubuntu 18.04 (JetPack)
- **特性**: 完全离线安装支持

---

## 📦 准备工作

### 在当前 x86 系统上

1. **下载所有 ARM64 资源** (一次性下载所有库和数据)
   ```bash
   cd /home/crrc/wrs/proxy/migration
   ./0_download_all_for_jetson.sh
   ```

   这会创建一个完整的离线安装包，包含:
   - ✓ sing-box ARM64 二进制文件
   - ✓ GeoIP 和 GeoSite 数据库
   - ✓ 所有配置文件
   - ✓ 自动安装脚本

2. **打包完成后**，你会得到一个文件:
   ```
   jetson-singbox-offline-YYYYMMDD_HHMMSS.tar.gz
   ```

---

## 🚚 传输到 Jetson

### 方式 1: 通过网络 (推荐)

```bash
# 在 x86 系统上执行
scp jetson-singbox-offline-*.tar.gz jetson@jetson-ip:~/
```

### 方式 2: 通过 U盘/SD卡

1. 复制 `jetson-singbox-offline-*.tar.gz` 到 U盘
2. 将 U盘插入 Jetson
3. 复制文件到 Jetson

---

## ⚙️ 在 Jetson 上安装

### 1. 解压离线包

```bash
cd ~
tar -xzf jetson-singbox-offline-*.tar.gz
cd offline-package
```

### 2. 查看包内容

```bash
ls -la
# 应该看到:
# - binaries/      (sing-box ARM64 二进制)
# - databases/     (GeoIP, GeoSite 数据库)
# - configs/       (配置文件)
# - install_offline.sh (安装脚本)
# - README.txt
# - VERSION_INFO.txt
```

### 3. 运行安装

```bash
sudo ./install_offline.sh
```

安装脚本会自动:
- ✓ 检测 ARM64 架构
- ✓ 安装 sing-box 到 `/usr/local/bin/`
- ✓ 复制数据库到 `/var/lib/sing-box/`
- ✓ 恢复配置到 `/etc/sing-box/`
- ✓ 创建 systemd 服务
- ✓ 启动并验证服务

---

## ✅ 验证安装

### 检查服务状态

```bash
sudo systemctl status sing-box
# 应显示 "active (running)"
```

### 检查版本

```bash
sing-box version
```

### 测试代理

```bash
# 设置代理环境变量
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334

# 测试连接
curl -I https://www.google.com

# 查看出口 IP
curl https://api.ipify.org
```

### 查看日志

```bash
# 实时日志
sudo journalctl -u sing-box -f

# 最近 50 条
sudo journalctl -u sing-box -n 50
```

---

## 🔧 管理代理

### 使用管理脚本

```bash
cd ~/wrs/proxy
./proxy.sh
```

管理脚本提供:
- 服务启动/停止/重启
- 代理环境变量管理
- 规则模式切换
- 连接测试

### 常用命令

```bash
# 启动服务
sudo systemctl start sing-box

# 停止服务
sudo systemctl stop sing-box

# 重启服务
sudo systemctl restart sing-box

# 查看状态
sudo systemctl status sing-box

# 设置开机自启
sudo systemctl enable sing-box
```

---

## 🐛 故障排除

### 问题 1: 服务无法启动

**检查日志**:
```bash
sudo journalctl -u sing-box -n 50 --no-pager
```

**常见原因**:
- 配置文件错误
- 端口 12334 被占用
- 数据库文件缺失

**解决方法**:
```bash
# 验证配置
sudo sing-box check -c /etc/sing-box/config.json

# 检查端口占用
sudo ss -tlnp | grep 12334

# 检查数据库
ls -lh /var/lib/sing-box/
```

### 问题 2: 代理连接失败

**检查**:
1. 服务是否运行
   ```bash
   sudo systemctl status sing-box
   ```

2. 配置中的服务器地址是否正确
   ```bash
   cat /etc/sing-box/config.json | grep server
   ```

3. 网络连接
   ```bash
   ping 8.8.8.8
   ```

### 问题 3: Ubuntu 18.04 特有问题

**CA 证书过期** (常见于 Ubuntu 18.04):
```bash
sudo apt-get update
sudo apt-get install -y ca-certificates
sudo update-ca-certificates
```

**OpenSSL 版本过低**:
```bash
# 查看版本
openssl version

# 如需要，更新 OpenSSL
sudo apt-get update
sudo apt-get install -y openssl libssl1.1
```

---

## 📊 性能优化

### Jetson 特定优化

1. **调整内存限制** (针对 Jetson Nano 2GB 版本)

   编辑 `/etc/systemd/system/sing-box.service`:
   ```ini
   [Service]
   MemoryLimit=500M
   CPUQuota=50%
   ```

2. **启用 ZRAM** (增加可用内存)
   ```bash
   sudo apt-get install zram-config
   sudo systemctl enable zram-config
   ```

3. **优化 sing-box 配置**

   减少并发连接数 (编辑 config.json):
   ```json
   {
     "inbounds": [{
       "listen_port": 12334,
       "sniff": true,
       "sniff_override_destination": false,
       "udp_timeout": 300
     }]
   }
   ```

---

## 🔄 更新数据库

定期更新 GeoIP/GeoSite 数据库以获得最佳分流效果:

### 在线更新 (如果 Jetson 有网络)

```bash
cd ~/offline-package
../3_update_databases.sh
```

### 离线更新

1. 在 x86 系统上运行:
   ```bash
   cd /home/crrc/wrs/proxy/migration
   ./3_update_databases.sh
   ```

2. 传输数据库文件到 Jetson:
   ```bash
   scp migration/databases/*.db jetson@jetson-ip:~/
   ```

3. 在 Jetson 上安装:
   ```bash
   sudo cp ~/geoip.db /var/lib/sing-box/
   sudo cp ~/geosite.db /var/lib/sing-box/
   sudo systemctl restart sing-box
   ```

---

## 🎛️ Jetson 电源管理

### 配置电源模式

不同的 Jetson 设备支持不同的电源模式:

```bash
# 查看可用模式
sudo /usr/sbin/nvpmodel -q

# Jetson Nano: 5W 或 10W 模式
sudo /usr/sbin/nvpmodel -m 0  # 10W (推荐)
sudo /usr/sbin/nvpmodel -m 1  # 5W (省电)

# Jetson Xavier: 多种模式
sudo /usr/sbin/nvpmodel -m 0  # 最大性能
```

**推荐**: 使用 10W 模式运行 sing-box，确保稳定性

---

## 🌡️ 温度监控

### 监控 Jetson 温度

```bash
# 安装监控工具
sudo apt-get install -y jtop

# 运行监控
sudo jtop
```

### 温度阈值

- **正常**: < 60°C
- **警告**: 60-80°C
- **过热**: > 80°C

如果持续过热，考虑:
- 添加散热器
- 增加风扇
- 降低电源模式

---

## 📝 文件位置参考

| 项目 | 路径 |
|------|------|
| sing-box 二进制 | `/usr/local/bin/sing-box` |
| 配置文件 | `/etc/sing-box/config.json` |
| GeoIP 数据库 | `/var/lib/sing-box/geoip.db` |
| GeoSite 数据库 | `/var/lib/sing-box/geosite.db` |
| systemd 服务 | `/etc/systemd/system/sing-box.service` |
| 管理脚本 | `~/wrs/proxy/proxy.sh` |
| 日志 | `sudo journalctl -u sing-box` |

---

## 🆘 获取帮助

### 查看版本信息

```bash
cat ~/offline-package/VERSION_INFO.txt
```

### 检查系统信息

```bash
# Jetson 信息
cat /etc/nv_tegra_release

# 系统架构
uname -m

# Ubuntu 版本
lsb_release -a
```

### 常用诊断命令

```bash
# 完整系统检查
sudo sing-box check -c /etc/sing-box/config.json
sudo systemctl status sing-box
sudo ss -tlnp | grep 12334
ls -lh /var/lib/sing-box/
curl -x http://127.0.0.1:12334 -I https://www.google.com
```

---

## 🎉 完成

恭喜！您已成功在 Nvidia Jetson 上部署 sing-box 代理服务。

现在可以:
- ✓ 使用高性能 ARM 设备运行代理
- ✓ 享受低功耗长时间运行
- ✓ 利用 Jetson 的 AI 加速能力 (可选)

---

## 附录: JetPack 版本对应表

| Jetson 型号 | JetPack | Ubuntu | 内核 |
|-------------|---------|--------|------|
| Nano | 4.6.x | 18.04 | 4.9 |
| TX2 | 4.6.x | 18.04 | 4.9 |
| Xavier NX | 4.6.x | 18.04 | 4.9 |
| AGX Xavier | 4.6.x | 18.04 | 4.9 |
| Orin Nano | 5.x | 20.04 | 5.10 |
| AGX Orin | 5.x | 20.04 | 5.10 |

**注意**: 本指南主要针对 JetPack 4.x (Ubuntu 18.04)。如果使用 JetPack 5.x (Ubuntu 20.04)，所有步骤相同。
