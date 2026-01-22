# 快速开始指南

## 三步完成迁移

### 步骤 1: 在 x86 系统上导出 (当前系统)

```bash
cd /home/crrc/wrs/proxy/migration
./1_export.sh
```

✓ 完成后会生成 `singbox-backup-YYYYMMDD_HHMMSS.tar.gz`

---

### 步骤 2: 传输到 ARM Ubuntu

**选择一种方式:**

#### 方式 A: 通过网络 (推荐)
```bash
# 在 x86 系统上执行
scp -r migration/ user@arm-ubuntu:/tmp/
```

#### 方式 B: 通过 U盘
1. 复制 `migration` 文件夹到 U盘
2. 在 ARM 系统上插入 U盘并复制文件

---

### 步骤 3: 在 ARM Ubuntu 上导入

```bash
cd /tmp/migration  # 或你复制到的位置
./2_import_arm.sh
```

✓ 自动完成所有配置，服务将自动启动！

---

## 验证安装

```bash
# 检查服务
sudo systemctl status sing-box

# 测试代理
export http_proxy=http://127.0.0.1:12334
curl https://www.google.com

# 使用管理脚本
cd ~/wrs/proxy
./proxy.sh
```

---

## 需要帮助?

查看完整文档: `README.md`
