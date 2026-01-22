# 🚀 从这里开始！

欢迎使用 Sing-box Jetson 迁移工具包

---

## 📌 你的情况

- **源系统**: x86_64 Linux (当前系统)
- **目标系统**: Nvidia Jetson + Ubuntu 18.04
- **目标**: 迁移 sing-box 代理服务

---

## ⚡ 快速开始 (三步完成)

### 第 1 步: 下载所有资源 (在当前 x86 系统上)

```bash
cd /home/crrc/wrs/proxy/migration
./0_download_all_for_jetson.sh
```

**这个脚本会**:
- ✅ 下载 sing-box ARM64 版本
- ✅ 下载 GeoIP 和 GeoSite 数据库
- ✅ 打包所有配置文件
- ✅ 创建一个完整的离线安装包

**输出**: `jetson-singbox-offline-YYYYMMDD_HHMMSS.tar.gz`

---

### 第 2 步: 传输到 Jetson

**选择一种方式**:

#### 方式 A: 通过网络 (推荐)
```bash
scp jetson-singbox-offline-*.tar.gz jetson@你的jetson-ip:~/
```

#### 方式 B: 通过 U盘
1. 复制 `jetson-singbox-offline-*.tar.gz` 到 U盘
2. 插入 Jetson 并复制文件

---

### 第 3 步: 在 Jetson 上安装

```bash
# 解压
tar -xzf jetson-singbox-offline-*.tar.gz

# 进入目录
cd offline-package

# 运行安装
sudo ./install_offline.sh
```

**完成！** 🎉

---

## ✅ 验证安装

```bash
# 检查服务
sudo systemctl status sing-box

# 测试代理
export http_proxy=http://127.0.0.1:12334
curl https://www.google.com
```

---

## 📚 详细文档

如需更多信息,请查看:

| 文档 | 内容 |
|------|------|
| **JETSON_GUIDE.md** | Jetson 专用完整指南 (强烈推荐) |
| **INDEX.md** | 所有文件和功能总览 |
| **QUICKSTART.md** | 备用快速指南 |
| **README.md** | 完整文档和故障排除 |
| **CHECKLIST.md** | 详细检查清单 |

---

## 🔧 所有可用脚本

| 脚本 | 用途 | 在哪里运行 |
|------|------|-----------|
| `0_download_all_for_jetson.sh` | 下载 ARM64 资源 (离线包) | ⭐ x86 系统 |
| `1_export.sh` | 导出配置 (在线安装用) | x86 系统 |
| `2_import_arm.sh` | 在线安装 (需网络) | Jetson |
| `3_update_databases.sh` | 更新数据库 | x86 或 Jetson |

---

## ⚙️ 关键特性

✅ **完全离线安装** - 无需 Jetson 联网
✅ **相对路径设计** - 可在任何位置运行
✅ **Ubuntu 18.04 优化** - 针对 Jetson 系统
✅ **自动化安装** - 一键完成所有配置
✅ **完整备份** - 安全可靠的迁移

---

## 🆘 遇到问题?

### 常见问题

**Q: GitHub 下载太慢怎么办?**
A: 脚本会自动尝试使用 ghproxy.com 镜像

**Q: 服务启动失败?**
A: 查看日志 `sudo journalctl -u sing-box -n 50`

**Q: 配置文件在哪?**
A: `/etc/sing-box/config.json`

**Q: 如何管理代理?**
A: 使用管理脚本 `cd ~/wrs/proxy && ./proxy.sh`

### 更多帮助

查看详细的故障排除指南:
- `JETSON_GUIDE.md` - Jetson 特定问题
- `README.md` - 通用问题解答

---

## 💡 温馨提示

### 针对 Jetson Nano 2GB 用户

如果你的 Jetson 内存较小:
1. 使用 10W 电源模式 (不要用 5W)
2. 考虑启用 ZRAM 增加可用内存
3. 保持良好散热

详见 `JETSON_GUIDE.md` 的性能优化章节

---

## 📞 下一步

1. ✅ 运行 `0_download_all_for_jetson.sh`
2. ✅ 传输文件到 Jetson
3. ✅ 在 Jetson 上安装
4. ✅ 测试代理连接
5. ✅ 享受高速网络！

**开始吧!** 🚀

---

**专为 Nvidia Jetson 用户打造** 🤖
**版本**: 1.0 | **更新**: 2024-12-09
