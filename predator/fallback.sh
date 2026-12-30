#!/bin/bash
# Lúc khởi động: nếu linuwu_sense không nạp được (vd. sau khi cập nhật kernel) thì nạp lại driver gốc acer_wmi.
[ "$EUID" = 0 ] || { echo "Chạy bằng: sudo bash $0"; exit 1; }
cat > /etc/systemd/system/linuwu-sense-fallback.service <<'UNIT'
[Unit]
Description=Use acer_wmi when linuwu_sense cannot be loaded
After=systemd-modules-load.service
[Service]
Type=oneshot
ExecStart=/bin/sh -c '[ -d /sys/module/linuwu_sense ] || /usr/sbin/modprobe linuwu_sense || /usr/sbin/modprobe acer_wmi'
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload && systemctl enable --now linuwu-sense-fallback.service && echo "Đã bật tự quay về driver gốc."
