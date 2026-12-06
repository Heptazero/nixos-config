#!/usr/bin/env bash
# 用你之前那份「首尔 Reality + Hysteria2」配置替换系统里的 mihomo 设置
# 用法： sudo bash ~/setup-proxy.sh
set -uo pipefail

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行：sudo bash ~/setup-proxy.sh"; exit 1; }

SRC=${XDG_CONFIG_HOME:-$HOME/.config}/mihomo/config.yaml
GEO=${XDG_DATA_HOME:-$HOME/.local/share}/mihomo/geo
DATA=/var/lib/private/mihomo
CFG=/etc/nixos/proxy.yaml
STAMP=$(date +%Y%m%d-%H%M%S)

echo ">> 1/5 备份旧配置"
cp -a "$CFG" "$CFG.bak-$STAMP" && echo "    已备份到 $CFG.bak-$STAMP"

echo ">> 2/5 安装新配置"
# 600：这份文件里有 vless uuid，等同密码。mihomo 是 DynamicUser + LoadCredential，
# 由 systemd 以 root 读一次拷进 tmpfs，所以 600 不影响它启动。
install -m 600 "$SRC" "$CFG" || exit 1

echo ">> 3/5 安装 geo 数据（缺了会去 GitHub 下载，然后启动失败）"
mkdir -p "$DATA"
for f in geoip.metadb geosite.dat; do
  install -m 644 "$GEO/$f" "$DATA/$f" || exit 1
  chown --reference="$DATA" "$DATA/$f" 2>/dev/null
done
ls -lh "$DATA" | sed 's/^/    /'

echo ">> 4/5 重启 mihomo"
systemctl restart mihomo
sleep 4

if ! systemctl is-active --quiet mihomo; then
  echo "!!  启动失败，最近日志："
  journalctl -u mihomo -n 25 --no-pager
  echo "!!  正在回滚..."
  cp -a "$CFG.bak-$STAMP" "$CFG"
  systemctl restart mihomo
  echo "!!  已回滚到原配置"
  exit 1
fi

echo ">> 5/5 测试"
curl -sS -o /dev/null -w "    google.com  %{http_code}  %{time_total}s\n" -m 25 -x http://127.0.0.1:7890 https://www.google.com
curl -sS -o /dev/null -w "    baidu.com   %{http_code}  %{time_total}s\n" -m 25 -x http://127.0.0.1:7890 https://www.baidu.com
printf "    出口 IP     "; curl -sS -m 25 -x http://127.0.0.1:7890 https://api.ipify.org; echo
echo
echo "完成。终端里 http_proxy 已经指向 127.0.0.1:7890，新开的程序自动生效。"
