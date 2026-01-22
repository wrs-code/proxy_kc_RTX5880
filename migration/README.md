# Sing-box 代理迁移工具

从 x86 Linux 迁移到 ARM Ubuntu 的完整解决方案

## 概述

本工具包帮助您将 sing-box 代理配置从 x86 架构的 Linux 系统迁移到 ARM 架构的 Ubuntu 系统（如树莓派、ARM 服务器等）。

## 迁移步骤

### 第一步: 在 x86 系统上导出配置

在当前的 x86 Linux 系统上运行导出脚本:

```bash
cd /home/crrc/wrs/proxy/migration
chmod +x 1_export.sh
./1_export.sh
```

这将创建一个备份文件 `singbox-backup-YYYYMMDD_HHMMSS.tar.gz`，包含:
- 所有配置文件 (*.json)
- 管理脚本 (proxy.sh 等)
- systemd 服务配置
- sing-box 版本信息

### 第二步: 传输文件到 ARM Ubuntu 系统

将整个 `migration` 文件夹复制到目标 ARM Ubuntu 系统。

可以使用以下任一方式:

**方式 1: 使用 scp**
```bash
# 在 x86 系统上执行
scp -r /home/crrc/wrs/proxy/migration user@arm-ubuntu-ip:/tmp/
```

**方式 2: 使用 U盘或其他存储设备**
```bash
# 复制 migration 文件夹到 U盘
cp -r /home/crrc/wrs/proxy/migration /media/usb/

# 在 ARM 系统上从 U盘复制
cp -r /media/usb/migration ~/
```

**方式 3: 使用网络共享 (NFS/Samba)**

### 第三步: 在 ARM Ubuntu 上导入配置

在 ARM Ubuntu 系统上运行导入脚本:

```bash
cd ~/migration  # 根据实际路径调整
chmod +x 2_import_arm.sh
./2_import_arm.sh
```

脚本将自动完成:
1. ✓ 检测 ARM64 架构
2. ✓ 安装系统依赖 (wget, curl, tar)
3. ✓ 下载并安装 sing-box ARM64 版本
4. ✓ 恢复所有配置文件
5. ✓ 配置 systemd 服务
6. ✓ 下载 GeoIP/GeoSite 数据库
7. ✓ 启动并验证服务

## 支持的系统

### 源系统 (导出)
- x86_64 Linux (任何发行版)
- 已安装并配置好的 sing-box

### 目标系统 (导入)
- ARM64/aarch64 Ubuntu (20.04, 22.04, 24.04)
- Debian ARM64 (理论上也支持，但建议使用 Ubuntu)
- 其他基于 Debian 的 ARM64 系统

### 典型使用场景
- 树莓派 4/5 (Raspberry Pi)
- ARM 云服务器 (AWS Graviton, 阿里云 ARM 等)
- Orange Pi, Banana Pi 等 ARM 开发板
- Apple Silicon Mac (M1/M2) 运行 Ubuntu ARM

## 迁移后验证

### 检查服务状态
```bash
sudo systemctl status sing-box
```

### 查看日志
```bash
sudo journalctl -u sing-box -f
```

### 测试代理连接
```bash
# 临时启用代理
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334

# 测试连接
curl -I https://www.google.com
curl https://api.ipify.org  # 查看出口 IP
```

### 使用管理脚本
```bash
cd ~/wrs/proxy
./proxy.sh
```

## 配置说明

### 目录结构 (迁移后)

```
/home/user/wrs/proxy/           # 脚本和配置目录
├── proxy.sh                    # 代理管理脚本
├── config-japan-lowrate.json   # 全局模式配置
├── rule-mode-config.json       # 规则模式配置
├── proxy_readme.md             # 使用说明
└── RULE_MODE_GUIDE.md          # 规则模式指南

/etc/sing-box/                  # 系统配置目录
└── config.json                 # 当前使用的配置

/usr/local/bin/                 # 二进制文件
└── sing-box                    # sing-box ARM64 版本

/var/lib/sing-box/              # 数据库目录
├── geoip.db                    # IP 地理位置数据库
└── geosite.db                  # 域名分类数据库

/etc/systemd/system/            # systemd 服务
└── sing-box.service            # sing-box 系统服务
```

### 端口配置

默认端口: **12334** (HTTP/SOCKS5 混合代理)

修改端口: 编辑 `/etc/sing-box/config.json`
```json
{
  "inbounds": [
    {
      "listen_port": 12334  # 修改为其他端口
    }
  ]
}
```

## 常见问题

### Q1: 导入脚本报错 "不是 ARM64"
**A:** 确认目标系统是 ARM64 架构:
```bash
uname -m  # 应输出 aarch64 或 arm64
```

### Q2: sing-box 下载失败
**A:** 脚本会自动尝试使用 GitHub 镜像。如果仍然失败:
1. 手动从 [sing-box releases](https://github.com/SagerNet/sing-box/releases) 下载 `sing-box-*-linux-arm64.tar.gz`
2. 解压并复制到 `/usr/local/bin/sing-box`
3. 重新运行导入脚本

### Q3: 服务启动失败
**A:** 查看详细日志:
```bash
sudo journalctl -u sing-box -n 50 --no-pager
```

常见原因:
- 配置文件语法错误
- 端口被占用
- GeoIP/GeoSite 数据库缺失

### Q4: 代理无法连接外网
**A:** 检查:
1. 服务是否运行: `sudo systemctl status sing-box`
2. 配置中的服务器地址是否正确
3. 网络是否畅通: `ping 8.8.8.8`
4. 防火墙设置

### Q5: 想要在新系统上使用不同的端口
**A:** 迁移后修改配置:
```bash
sudo nano /etc/sing-box/config.json
# 修改 listen_port
sudo systemctl restart sing-box
# 同时更新 proxy.sh 中的端口号
nano ~/wrs/proxy/proxy.sh
# 查找并替换 12334 为新端口
```

## 架构差异说明

### x86_64 vs ARM64
- sing-box 二进制文件不兼容，必须使用对应架构的版本
- 配置文件完全兼容，无需修改
- GeoIP/GeoSite 数据库通用，可以直接使用

### 性能考虑
- ARM64 性能取决于具体硬件 (树莓派 4/5 足以胜任日常代理使用)
- 建议: 树莓派 4 (4GB+) 或更高配置
- 如需高性能代理，建议使用 ARM 云服务器

## 卸载

如需完全卸载 sing-box:

```bash
# 停止并禁用服务
sudo systemctl stop sing-box
sudo systemctl disable sing-box

# 删除文件
sudo rm -f /usr/local/bin/sing-box
sudo rm -f /etc/systemd/system/sing-box.service
sudo rm -rf /etc/sing-box
sudo rm -rf /var/lib/sing-box
sudo systemctl daemon-reload

# 删除脚本 (可选)
rm -rf ~/wrs/proxy
```

## 技术支持

如遇到问题:
1. 查看日志: `sudo journalctl -u sing-box -n 100`
2. 验证配置: `sing-box check -c /etc/sing-box/config.json`
3. 检查服务: `sudo systemctl status sing-box`

## 更新说明

### 更新 sing-box 版本
```bash
# 下载最新版本 (ARM64)
VERSION="1.10.0"  # 替换为最新版本
wget https://github.com/SagerNet/sing-box/releases/download/v${VERSION}/sing-box-${VERSION}-linux-arm64.tar.gz
tar -xzf sing-box-${VERSION}-linux-arm64.tar.gz
sudo cp sing-box-${VERSION}-linux-arm64/sing-box /usr/local/bin/
sudo systemctl restart sing-box
```

### 更新 GeoIP/GeoSite 数据库
```bash
sudo wget -O /var/lib/sing-box/geoip.db \
  https://github.com/SagerNet/sing-geoip/releases/latest/download/geoip.db

sudo wget -O /var/lib/sing-box/geosite.db \
  https://github.com/SagerNet/sing-geosite/releases/latest/download/geosite.db

sudo systemctl restart sing-box
```

## 许可证

MIT License

## 相关链接

- [sing-box 官方文档](https://sing-box.sagernet.org)
- [sing-box GitHub](https://github.com/SagerNet/sing-box)
- [GeoIP 数据库](https://github.com/SagerNet/sing-geoip)
- [GeoSite 数据库](https://github.com/SagerNet/sing-geosite)
