# Sing-box 迁移工具包 - 总览

专为 **Nvidia Jetson (Ubuntu 18.04)** 优化的完整迁移方案

---

## 📚 文件说明

### 🔧 执行脚本

| 文件名 | 用途 | 运行位置 |
|--------|------|----------|
| `0_download_all_for_jetson.sh` | **下载所有 ARM64 资源** (离线包) | x86 系统 |
| `1_export.sh` | 导出当前配置 | x86 系统 |
| `2_import_arm.sh` | 在线安装 (需要网络) | Jetson |
| `3_update_databases.sh` | 更新 GeoIP/GeoSite 数据库 | x86 或 Jetson |

### 📖 文档

| 文件名 | 内容 |
|--------|------|
| `JETSON_GUIDE.md` | **Jetson 专用详细指南** (推荐先看) |
| `QUICKSTART.md` | 三步快速开始 |
| `README.md` | 完整文档和故障排除 |
| `CHECKLIST.md` | 迁移检查清单 |
| `INDEX.md` | 本文件 (总览) |

---

## 🎯 推荐使用流程

### 针对 Jetson (Ubuntu 18.04) - 离线安装方案 ⭐

这是**最推荐**的方式，适合网络受限或追求稳定性的场景。

#### 步骤 1: 在 x86 系统上准备离线包

```bash
cd /home/crrc/wrs/proxy/migration
./0_download_all_for_jetson.sh
```

**输出**: `jetson-singbox-offline-YYYYMMDD_HHMMSS.tar.gz`

#### 步骤 2: 传输到 Jetson

```bash
# 通过网络
scp jetson-singbox-offline-*.tar.gz jetson@jetson-ip:~/

# 或使用 U盘/SD卡物理传输
```

#### 步骤 3: 在 Jetson 上安装

```bash
tar -xzf jetson-singbox-offline-*.tar.gz
cd offline-package
sudo ./install_offline.sh
```

**完成！** 🎉

---

### 在线安装方案 (需要 Jetson 有网络)

如果 Jetson 可以访问 GitHub，可以使用在线安装:

#### 步骤 1: 导出配置

```bash
cd /home/crrc/wrs/proxy/migration
./1_export.sh
```

#### 步骤 2: 传输 migration 文件夹

```bash
scp -r migration/ jetson@jetson-ip:~/
```

#### 步骤 3: 在 Jetson 上导入

```bash
cd ~/migration
./2_import_arm.sh
```

---

## 🔑 关键特性

### ✅ 完全相对路径

所有脚本使用相对路径，确保跨系统兼容:
- ✓ 不依赖固定的项目路径
- ✓ migration 文件夹可以放在任何位置
- ✓ 支持多次迁移和重复使用

### ✅ 离线安装支持

`0_download_all_for_jetson.sh` 会下载:
- ✓ sing-box ARM64 二进制 (v1.9.7)
- ✓ GeoIP 数据库 (最新版)
- ✓ GeoSite 数据库 (最新版)
- ✓ 所有配置文件
- ✓ 自动安装脚本

### ✅ Ubuntu 18.04 优化

针对 Jetson Ubuntu 18.04 的特殊处理:
- ✓ 兼容旧版 CA 证书
- ✓ 使用稳定版 sing-box (1.9.7)
- ✓ 考虑内存限制 (Nano 2GB)
- ✓ 电源管理建议

### ✅ 故障恢复

每个关键步骤都有:
- ✓ 备份机制
- ✓ 验证检查
- ✓ 详细日志
- ✓ 回滚方案

---

## 📦 生成的文件结构

### 离线包解压后

```
offline-package/
├── binaries/
│   └── sing-box-1.9.7-linux-arm64.tar.gz    # ARM64 二进制
├── databases/
│   ├── geoip.db                              # IP 地理位置库
│   └── geosite.db                            # 域名分类库
├── configs/
│   ├── sing-box/                             # 系统配置
│   ├── *.json                                # 配置文件
│   ├── *.sh                                  # 脚本
│   └── *.md                                  # 文档
├── install_offline.sh                        # 自动安装脚本
├── README.txt                                # 简要说明
└── VERSION_INFO.txt                          # 版本信息
```

### 安装后在 Jetson 上

```
/usr/local/bin/sing-box                # 二进制文件
/etc/sing-box/config.json              # 配置文件
/var/lib/sing-box/*.db                 # 数据库
/etc/systemd/system/sing-box.service   # 系统服务
~/wrs/proxy/proxy.sh                   # 管理脚本
```

---

## 🚀 快速参考

### 常用命令

```bash
# 服务管理
sudo systemctl start|stop|restart|status sing-box

# 查看日志
sudo journalctl -u sing-box -f

# 测试代理
export http_proxy=http://127.0.0.1:12334
curl https://www.google.com

# 使用管理脚本
cd ~/wrs/proxy && ./proxy.sh
```

### 重要端口

- **12334**: HTTP/SOCKS5 混合代理端口

### 关键路径

- 配置: `/etc/sing-box/config.json`
- 数据库: `/var/lib/sing-box/`
- 日志: `journalctl -u sing-box`

---

## 🎓 学习路径

### 新手建议

1. **先看**: `JETSON_GUIDE.md` - Jetson 专用指南
2. **快速上手**: `QUICKSTART.md` - 三步完成
3. **详细了解**: `README.md` - 完整文档
4. **执行安装**: `0_download_all_for_jetson.sh` - 下载资源

### 高级用户

1. 直接运行脚本
2. 参考 `CHECKLIST.md` 检查每步
3. 遇到问题查看故障排除章节

---

## ⚠️ 重要注意事项

### 针对 Jetson

1. **电源**: 建议使用 10W 模式，避免 5W 模式下不稳定
2. **散热**: 长时间运行建议添加散热器或风扇
3. **内存**: Nano 2GB 版本注意内存使用
4. **存储**: 建议至少 8GB 可用空间

### 针对 Ubuntu 18.04

1. **EOL**: Ubuntu 18.04 已接近生命周期结束
2. **更新**: 定期运行 `sudo apt-get update`
3. **CA 证书**: 如遇 SSL 错误，更新 ca-certificates

---

## 📊 兼容性矩阵

| 源系统 | 目标系统 | 脚本 | 状态 |
|--------|----------|------|------|
| x86_64 Linux | Jetson (Ubuntu 18.04) | 0_download | ✅ 完全支持 |
| x86_64 Linux | ARM64 Ubuntu 18.04 | 0_download | ✅ 完全支持 |
| x86_64 Linux | ARM64 Ubuntu 20.04+ | 2_import | ✅ 在线安装 |
| x86_64 Linux | Raspberry Pi 4/5 | 0_download | ✅ 完全支持 |
| 任何 Linux | 任何 ARM64 | 3_update | ✅ 数据库更新 |

---

## 🔄 版本控制

### 当前版本

- sing-box: **v1.9.7** (稳定版，兼容 Ubuntu 18.04)
- 脚本版本: **1.0**
- 更新日期: 2024-12-09

### 更新 sing-box 版本

修改 `0_download_all_for_jetson.sh`:
```bash
SING_BOX_VERSION="1.9.7"  # 改为其他版本
```

---

## 💡 提示和技巧

### 优化下载速度

如果 GitHub 下载慢，脚本会自动尝试 ghproxy.com 镜像

### 离线环境

完全离线环境推荐流程:
1. 在有网络的机器上运行 `0_download_all_for_jetson.sh`
2. 物理传输 tar.gz 文件到 Jetson
3. 无需任何网络即可安装

### 多设备部署

离线包可以重复使用:
- 一次下载
- 部署到多台 Jetson 设备
- 适合批量部署场景

---

## 📞 支持

### 自助排查

1. 查看日志: `sudo journalctl -u sing-box -n 100`
2. 验证配置: `sing-box check -c /etc/sing-box/config.json`
3. 检查系统: `uname -m` (应为 aarch64)

### 常见问题

详见各文档的故障排除章节:
- `JETSON_GUIDE.md` - Jetson 特定问题
- `README.md` - 通用问题

---

## 🎯 下一步

安装完成后，建议:

1. **测试连接**: 确保代理工作正常
2. **配置开机自启**: `sudo systemctl enable sing-box`
3. **设置别名**: 方便快速管理
   ```bash
   echo "alias proxy='~/wrs/proxy/proxy.sh'" >> ~/.bashrc
   ```
4. **定期更新数据库**: 运行 `3_update_databases.sh`

---

## 📜 许可证

MIT License

**Enjoy your proxy on Jetson!** 🚀🤖
