Sing-box 梯子配置文档
基本信息

客户端: sing-box
本地代理端口: 12334 (HTTP/SOCKS5混合模式)
配置文件: /etc/sing-box/config.json
管理接口: http://127.0.0.1:16756

快速使用
bash# 启动/停止服务
sudo systemctl start sing-box
sudo systemctl stop sing-box
sudo systemctl restart sing-box

# 查看状态和日志
sudo systemctl status sing-box
sudo journalctl -u sing-box -f

# 设置代理环境变量
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334
export all_proxy=socks5://127.0.0.1:12334

# 测试连接
curl https://www.google.com
curl https://api.ipify.org
代理配置（在 ~/.bashrc）
bash# 代理环境变量
export http_proxy=http://127.0.0.1:12334
export https_proxy=http://127.0.0.1:12334
export all_proxy=socks5://127.0.0.1:12334
export no_proxy=localhost,127.0.0.1,192.168.0.0/16,10.0.0.0/8,*.local

# 快捷命令
alias proxy-on='export http_proxy=http://127.0.0.1:12334 https_proxy=http://127.0.0.1:12334 all_proxy=socks5://127.0.0.1:12334'
alias proxy-off='unset http_proxy https_proxy all_proxy'
alias proxy-test='curl https://www.google.com && curl https://api.ipify.org'
节点信息
配置包含多个 0.1 倍率节点，支持自动选择最快节点：
