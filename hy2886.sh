#!/bin/bash
# Hysteria2 一键安装 + 自动显示节点链接 + 服务信息

CONFIG_DIR="/etc/hysteria"
SERVICE_FILE="/etc/systemd/system/hysteria.service"
BINARY="/usr/local/bin/hysteria"
PORT=2095
PASSWORD="lzp20060810"
PEER="www.bing.com"
UP="100mbps"
DOWN="100mbps"

# 安装 Hysteria2
install_hysteria() {
    echo "==== 安装 Hysteria2 ===="
    systemctl stop hysteria 2>/dev/null
    systemctl disable hysteria 2>/dev/null
    rm -f $SERVICE_FILE
    systemctl daemon-reload
    rm -rf $CONFIG_DIR
    rm -f $BINARY
    ufw delete allow $PORT/tcp 2>/dev/null
    ufw delete allow $PORT/udp 2>/dev/null

    # 下载最新 Hysteria2
    wget -q https://github.com/HyNetwork/hysteria/releases/download/v2.6.7/hysteria-linux-amd64.tar.gz -O /tmp/hysteria.tar.gz
    tar -xzf /tmp/hysteria.tar.gz -C /tmp
    mv /tmp/hysteria $BINARY
    chmod +x $BINARY

    mkdir -p $CONFIG_DIR

    # 生成自签证书
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
      -keyout $CONFIG_DIR/key.pem -out $CONFIG_DIR/cert.pem \
      -subj "/CN=$PEER"

    # 生成 YAML 配置
cat > $CONFIG_DIR/hysteria-server.yaml <<EOC
listen: :$PORT
tls:
  cert: $CONFIG_DIR/cert.pem
  key: $CONFIG_DIR/key.pem
auth:
  type: password
  password: $PASSWORD
bandwidth:
  up: $UP
  down: $DOWN
EOC

# 写入 systemd 服务
cat > $SERVICE_FILE <<EOC
[Unit]
Description=Hysteria2 Server
After=network.target

[Service]
ExecStart=$BINARY server -c $CONFIG_DIR/hysteria-server.yaml
Restart=on-failure
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
EOC

    systemctl daemon-reload
    systemctl enable hysteria
    systemctl start hysteria
    ufw allow $PORT/tcp
    ufw allow $PORT/udp

    echo "==== 安装完成 ===="
    show_link
    show_service_info
}

# 显示节点链接
show_link() {
    echo "==== 节点链接 ===="
    echo "hysteria2://$PASSWORD@$(curl -s ifconfig.me):$PORT/?insecure=1#Hysteria2-Node"
}

# 显示服务相关信息
show_service_info() {
    echo "==== Hysteria2 服务信息 ===="
    echo "服务文件: $SERVICE_FILE"
    echo "常用 systemctl 命令:"
    echo "  启动: sudo systemctl start hysteria"
    echo "  停止: sudo systemctl stop hysteria"
    echo "  重启: sudo systemctl restart hysteria"
    echo "  查看状态: sudo systemctl status hysteria"
    echo "  开机自启: sudo systemctl enable hysteria"
    echo "  取消开机自启: sudo systemctl disable hysteria"
    echo "当前服务状态:"
    systemctl status hysteria --no-pager
}

# 卸载 Hysteria2
uninstall_hysteria() {
    echo "==== 卸载 Hysteria2 ===="
    systemctl stop hysteria 2>/dev/null
    systemctl disable hysteria 2>/dev/null
    rm -f $SERVICE_FILE
    systemctl daemon-reload
    rm -rf $CONFIG_DIR
    rm -f $BINARY
    ufw delete allow $PORT/tcp 2>/dev/null
    ufw delete allow $PORT/udp 2>/dev/null
    echo "==== 卸载完成 ===="
}

# 菜单交互
menu() {
    while true; do
        echo
        echo "Hysteria2 管理脚本"
        echo "1) 安装/重装"
        echo "2) 卸载"
        echo "3) 启动"
        echo "4) 停止"
        echo "5) 重启"
        echo "6) 显示节点链接"
        echo "7) 显示服务信息/命令"
        echo "0) 退出"
        read -p "请选择操作: " choice </dev/tty
        case $choice in
            1) install_hysteria ;;
            2) uninstall_hysteria ;;
            3) systemctl start hysteria ;;
            4) systemctl stop hysteria ;;
            5) systemctl restart hysteria ;;
            6) show_link ;;
            7) show_service_info ;;
            0) exit 0 ;;
            *) echo "无效选项";;
        esac
    done
}

menu