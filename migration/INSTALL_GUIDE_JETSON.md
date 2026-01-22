# Jetson 安装指南 - 完全离线版

## 📦 已下载的资源

所有资源已下载到本地 `src/` 目录：

```
src/
├── binaries/
│   └── sing-box-1.9.7-linux-arm64.tar.gz  (10M)
└── databases/
    ├── geoip.db     (4.9M)
    └── geosite.db   (3.1M)
```

## 🚀 方式 1: 自动传输和安装 (推荐)

运行自动化脚本：

```bash
cd /home/crrc/wrs/proxy/migration
./transfer_to_jetson.sh
```

脚本会自动：
1. 传输离线安装包到 Jetson (192.168.58.63)
2. 在 Jetson 上解压
3. 自动运行安装

**提示**: 需要输入 Jetson 密码 `nvidia`

---

## 🔧 方式 2: 手动传输和安装

### 步骤 1: 传输安装包

```bash
cd /home/crrc/wrs/proxy/migration

# 找到最新的安装包
ls -lh jetson-singbox-offline-*.tar.gz

# 传输到 Jetson
scp jetson-singbox-offline-*.tar.gz nvidia@192.168.58.63:~/
# 密码: nvidia
```

### 步骤 2: 在 Jetson 上安装

SSH 连接到 Jetson：

```bash
ssh nvidia@192.168.58.63
# 密码: nvidia
```

在 Jetson 上执行：

```bash
# 解压安装包
tar -xzf jetson-singbox-offline-*.tar.gz

# 进入目录
cd jetson-install

# 查看内容
ls -la

# 运行安装 (需要 sudo)
sudo ./offline_install.sh
```

---

## ✅ 验证安装

安装完成后，在 Jetson 上测试：

```bash
# 检查服务状态
sudo systemctl status sing-box

# 查看版本
sing-box version

# 测试代理
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334

curl -I https://www.google.com
curl https://api.ipify.org  # 查看出口 IP
```

---

## 📊 安装包内容

```
jetson-install/
├── src/                           # 本地资源 (完全离线)
│   ├── binaries/
│   │   └── sing-box-1.9.7-linux-arm64.tar.gz
│   └── databases/
│       ├── geoip.db
│       └── geosite.db
├── configs/                       # 配置文件
│   ├── sing-box/                  # 系统配置
│   ├── config-japan-lowrate.json
│   ├── rule-mode-config.json
│   ├── proxy.sh                   # 管理脚本
│   └── *.md                       # 文档
├── offline_install.sh             # 安装脚本 ⭐
├── README.txt                     # 说明
└── VERSION.txt                    # 版本信息
```

---

## 🔑 关键特性

### ✅ 完全离线安装

- 所有资源已打包在安装包中
- Jetson 无需联网
- 自动检测本地文件

### ✅ 国内镜像备选

安装脚本内置多个国内镜像源：
- ghproxy.com
- mirror.ghproxy.com
- gh.api.99988866.xyz
- github.moeyy.xyz
- hub.gitmirror.com

如果本地文件缺失，会自动从镜像下载。

### ✅ 智能安装流程

```
优先级:
1. 使用 src/ 本地文件 (完全离线)
2. 从国内镜像下载 (需要网络)
3. 失败提示手动处理
```

---

## 🆘 故障排除

### 问题 1: 传输超时

如果传输很慢或超时：

```bash
# 使用压缩传输
scp -C jetson-singbox-offline-*.tar.gz nvidia@192.168.58.63:~/

# 或分段传输
split -b 5M jetson-singbox-offline-*.tar.gz part_
scp part_* nvidia@192.168.58.63:~/
# 在 Jetson 上合并: cat part_* > package.tar.gz
```

### 问题 2: SSH 连接失败

检查网络连接：

```bash
# ping Jetson
ping 192.168.58.63

# 检查 SSH 端口
nc -zv 192.168.58.63 22
```

### 问题 3: 安装脚本权限不足

在 Jetson 上：

```bash
chmod +x offline_install.sh
sudo ./offline_install.sh
```

### 问题 4: 服务启动失败

查看详细日志：

```bash
sudo journalctl -u sing-box -n 100 --no-pager
sudo systemctl status sing-box -l
```

---

## 📝 安装后配置

### 配置开机自启

```bash
sudo systemctl enable sing-box
```

### 使用管理脚本

```bash
cd ~/wrs/proxy
./proxy.sh

# 或添加别名
echo "alias proxy='~/wrs/proxy/proxy.sh'" >> ~/.bashrc
source ~/.bashrc
```

### 更新数据库

定期更新 GeoIP/GeoSite：

```bash
cd ~/jetson-install
./offline_install.sh  # 重新运行会更新数据库
```

---

## 🎛️ Jetson 专用优化

### 电源模式 (Jetson Nano)

```bash
# 查看当前模式
sudo /usr/sbin/nvpmodel -q

# 设置为 10W 模式 (推荐)
sudo /usr/sbin/nvpmodel -m 0

# 5W 模式 (省电，可能不稳定)
sudo /usr/sbin/nvpmodel -m 1
```

### 内存优化 (Nano 2GB)

编辑服务文件：

```bash
sudo nano /etc/systemd/system/sing-box.service
```

添加：

```ini
[Service]
MemoryLimit=300M
CPUQuota=40%
```

重启服务：

```bash
sudo systemctl daemon-reload
sudo systemctl restart sing-box
```

### 温度监控

```bash
# 安装 jtop
sudo pip install jetson-stats

# 运行监控
sudo jtop
```

---

## 🌐 网络配置

### 设置代理环境变量 (永久)

```bash
echo 'export http_proxy=http://127.0.0.1:12334' >> ~/.bashrc
echo 'export https_proxy=http://127.0.0.1:12334' >> ~/.bashrc
echo 'export no_proxy=localhost,127.0.0.1,192.168.0.0/16,10.0.0.0/8' >> ~/.bashrc
source ~/.bashrc
```

### APT 使用代理

```bash
sudo nano /etc/apt/apt.conf.d/95proxies
```

添加：

```
Acquire::http::Proxy "http://127.0.0.1:12334";
Acquire::https::Proxy "http://127.0.0.1:12334";
```

---

## 📞 技术支持

### 查看安装包信息

```bash
cd ~/jetson-install
cat VERSION.txt
```

### 检查系统信息

```bash
# Jetson 信息
cat /etc/nv_tegra_release

# Ubuntu 版本
lsb_release -a

# 架构
uname -m
```

### 完整诊断

```bash
# 服务状态
sudo systemctl status sing-box

# 配置验证
sudo sing-box check -c /etc/sing-box/config.json

# 端口监听
sudo ss -tlnp | grep 12334

# 数据库检查
ls -lh /var/lib/sing-box/

# 日志
sudo journalctl -u sing-box -n 50
```

---

## 📚 相关文档

- `JETSON_GUIDE.md` - Jetson 完整指南
- `QUICK_REFERENCE.md` - 快速参考
- `README.md` - 完整文档

---

**祝您使用愉快！** 🚀🤖
