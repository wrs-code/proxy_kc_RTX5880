# 迁移检查清单

使用此清单确保迁移过程顺利完成。

---

## 📋 迁移前准备 (x86 系统)

- [ ] 确认当前 sing-box 服务正常运行
  ```bash
  sudo systemctl status sing-box
  ```

- [ ] 确认代理功能正常
  ```bash
  export http_proxy=http://127.0.0.1:12334
  curl https://www.google.com
  ```

- [ ] 记录当前配置信息
  - 监听端口: ___________
  - 代理服务器: ___________
  - 特殊配置: ___________

---

## 📦 导出阶段 (x86 系统)

- [ ] 运行导出脚本
  ```bash
  cd /home/crrc/wrs/proxy/migration
  ./1_export.sh
  ```

- [ ] 确认生成了备份文件
  ```bash
  ls -lh singbox-backup-*.tar.gz
  ```

- [ ] 记录备份文件名: ___________________________

---

## 🚚 传输阶段

选择一种传输方式并完成:

### 方式 A: 网络传输 (scp/rsync)
- [ ] 确认目标系统 IP 地址: ___________
- [ ] 确认可以 SSH 连接到目标系统
- [ ] 传输文件
  ```bash
  scp -r migration/ user@ip:/tmp/
  ```
- [ ] 在目标系统确认文件完整性
  ```bash
  ls -lh /tmp/migration/
  tar -tzf /tmp/migration/singbox-backup-*.tar.gz | head
  ```

### 方式 B: 物理媒介 (U盘等)
- [ ] 复制 migration 文件夹到 U盘
- [ ] 在目标系统挂载 U盘
- [ ] 复制文件到目标系统
- [ ] 确认文件完整性

---

## 🎯 导入阶段 (ARM Ubuntu 系统)

### 系统检查
- [ ] 确认系统架构
  ```bash
  uname -m  # 应显示 aarch64 或 arm64
  ```

- [ ] 确认系统版本
  ```bash
  lsb_release -a  # 应显示 Ubuntu
  ```

- [ ] 确认网络连接
  ```bash
  ping -c 3 8.8.8.8
  ```

### 运行导入脚本
- [ ] 进入 migration 目录
  ```bash
  cd /tmp/migration  # 或你的实际路径
  ```

- [ ] 确认脚本可执行
  ```bash
  chmod +x 2_import_arm.sh
  ```

- [ ] 运行导入脚本
  ```bash
  ./2_import_arm.sh
  ```

- [ ] 脚本执行过程中确认每个步骤成功:
  - [ ] ✓ 解压备份文件
  - [ ] ✓ 安装系统依赖
  - [ ] ✓ 下载 sing-box ARM64 版本
  - [ ] ✓ 恢复配置目录
  - [ ] ✓ 恢复脚本文件
  - [ ] ✓ 配置 systemd 服务
  - [ ] ✓ 下载 GeoIP/GeoSite 数据库
  - [ ] ✓ 启动服务

---

## ✅ 验证阶段 (ARM Ubuntu 系统)

### 服务状态检查
- [ ] sing-box 服务运行中
  ```bash
  sudo systemctl status sing-box
  # 应显示 "active (running)"
  ```

- [ ] 查看服务日志无错误
  ```bash
  sudo journalctl -u sing-box -n 50 --no-pager
  ```

### 配置文件检查
- [ ] 配置文件存在并有效
  ```bash
  ls -l /etc/sing-box/config.json
  sudo sing-box check -c /etc/sing-box/config.json
  ```

- [ ] GeoIP/GeoSite 数据库存在
  ```bash
  ls -lh /var/lib/sing-box/
  # 应有 geoip.db 和 geosite.db
  ```

### 功能测试
- [ ] 本地代理端口监听
  ```bash
  ss -tlnp | grep 12334
  ```

- [ ] HTTP 代理测试
  ```bash
  curl -x http://127.0.0.1:12334 https://www.google.com -I
  ```

- [ ] 获取出口 IP
  ```bash
  export http_proxy=http://127.0.0.1:12334
  curl https://api.ipify.org
  # 记录 IP: ___________
  ```

- [ ] 测试访问国外网站
  ```bash
  curl -I https://www.google.com
  curl -I https://www.youtube.com
  ```

- [ ] 测试访问国内网站 (如使用规则模式)
  ```bash
  curl -I https://www.baidu.com
  ```

### 管理脚本测试
- [ ] 管理脚本可用
  ```bash
  cd ~/wrs/proxy
  ./proxy.sh
  ```

- [ ] 测试关键功能:
  - [ ] 查看服务状态
  - [ ] 启用/禁用代理环境变量
  - [ ] 测试代理连接

---

## 🔧 优化配置 (可选)

- [ ] 设置开机自启动 (已默认启用)
  ```bash
  sudo systemctl is-enabled sing-box
  ```

- [ ] 添加 bashrc 别名
  ```bash
  echo "alias proxy='$HOME/wrs/proxy/proxy.sh'" >> ~/.bashrc
  source ~/.bashrc
  ```

- [ ] 配置全局代理环境变量 (可选)
  ```bash
  cd ~/wrs/proxy
  ./proxy.sh
  # 选择 "全局启用代理"
  ```

---

## 📊 性能基准测试 (可选)

- [ ] 测试下载速度
  ```bash
  export http_proxy=http://127.0.0.1:12334
  wget -O /dev/null https://speed.cloudflare.com/__down?bytes=10000000
  ```

- [ ] 测试延迟
  ```bash
  curl -x http://127.0.0.1:12334 -o /dev/null -s -w "总耗时: %{time_total}s\n" https://www.google.com
  ```

- [ ] 对比 x86 系统性能:
  - x86 延迟: _____ ms
  - ARM 延迟: _____ ms

---

## 🎉 迁移完成

- [ ] 所有检查项通过
- [ ] 记录迁移日期: ___________
- [ ] 备份文件已安全保存
- [ ] 更新文档和密码管理器中的服务器信息

---

## 🆘 故障排除

如果遇到问题,请按以下顺序检查:

### 服务无法启动
1. 查看详细日志
   ```bash
   sudo journalctl -u sing-box -n 100 --no-pager
   ```

2. 验证配置文件
   ```bash
   sudo sing-box check -c /etc/sing-box/config.json
   ```

3. 检查端口占用
   ```bash
   sudo ss -tlnp | grep 12334
   ```

### 代理无法连接
1. 确认服务运行
   ```bash
   sudo systemctl status sing-box
   ```

2. 检查防火墙
   ```bash
   sudo ufw status
   ```

3. 测试本地连接
   ```bash
   telnet 127.0.0.1 12334
   ```

### 性能问题
1. 检查系统资源
   ```bash
   top
   free -h
   ```

2. 查看 sing-box 进程
   ```bash
   ps aux | grep sing-box
   ```

3. 考虑优化配置或升级硬件

---

## 📝 备注

记录迁移过程中的特殊情况或注意事项:

_______________________________________________
_______________________________________________
_______________________________________________
_______________________________________________
