#!/bin/bash
[ "$EUID" = 0 ] || { echo "Chạy bằng: sudo bash $0"; exit 1; }
systemctl disable linuwu-sense-perms.service linuwu-sense-fallback.service 2>/dev/null
rm -f /etc/systemd/system/linuwu-sense-fallback.service
modprobe -r linuwu_sense 2>/dev/null
dkms remove linuwu-sense/1.0 --all
rm -rf /usr/src/linuwu-sense-1.0 /etc/modprobe.d/linuwu-sense.conf /etc/modules-load.d/linuwu-sense.conf \
  /etc/tmpfiles.d/linuwu-sense.conf /etc/systemd/system/linuwu-sense-perms.service \
  /etc/dkms/framework.conf.d/linuwu-akmods-key.conf /etc/udev/rules.d/70-sekai-peripherals.rules
systemctl daemon-reload; udevadm control --reload
modprobe acer_wmi && echo "Đã khôi phục driver gốc acer_wmi."
