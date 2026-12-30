#!/bin/bash
# Cài Linuwu-Sense cho laptop Acer Predator / Nitro mà driver này hỗ trợ, và cấp quyền cho popup pin.
# Gỡ: sudo bash uninstall.sh
set -euo pipefail
[ "$EUID" = 0 ] || { echo "Chạy bằng: sudo bash $0"; exit 1; }
USER_NAME=${SUDO_USER:?"hãy chạy bằng sudo từ tài khoản của bạn"}
GROUP=$(id -gn "$USER_NAME")
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=https://github.com/0x7375646F/Linuwu-Sense.git
COMMIT=4483b6c38b9bb963ac9ada9ca476578e0c63cc08      # bản đã thử; đổi thì đọc lại mã trước
SRC=/usr/src/linuwu-sense-1.0
die() { echo "x $1" >&2; exit 1; }

VENDOR=$(cat /sys/class/dmi/id/sys_vendor)
MODEL=$(cat /sys/class/dmi/id/product_name)
case "$VENDOR/$MODEL" in Acer/Predator\ *|Acer/Nitro\ *) ;; *) die "Chỉ dành cho Acer Predator / Nitro (máy này: $VENDOR $MODEL)." ;; esac

echo "== 1/4 Tải, build và ký module"
if command -v dnf >/dev/null; then
    dnf install -y dkms "kernel-devel-$(uname -r)" gcc make git
elif command -v pacman >/dev/null; then
    pacman -S --needed --noconfirm dkms "$(cat "/usr/lib/modules/$(uname -r)/pkgbase")-headers" gcc make git
else
    die "Chỉ hỗ trợ Fedora và Arch."
fi
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
git clone -q "$REPO" "$TMP/repo"
git -C "$TMP/repo" checkout -q "$COMMIT"
grep -qF "\"$MODEL\"" "$TMP/repo/src/linuwu_sense.c" || die "Driver chưa hỗ trợ $MODEL, không cài gì thêm."

# Secure Boot bật thì module phải được ký bằng khoá đã đăng ký
KEY=/etc/pki/akmods/private/private_key.priv
CERT=/etc/pki/akmods/certs/public_key.der
if mokutil --sb-state 2>/dev/null | grep -q "SecureBoot enabled"; then
    [ -e $KEY ] && [ -e $CERT ] && mokutil --test-key $CERT 2>/dev/null | grep -q "already enrolled" || die \
"Secure Boot đang bật mà chưa có khoá ký đã đăng ký. Fedora: sudo dnf install akmods mokutil; sudo kmodgenca -a;
  sudo mokutil --import $CERT; khởi động lại, chọn Enroll MOK, rồi chạy lại script này."
    mkdir -p /etc/dkms/framework.conf.d
    printf 'mok_signing_key=%s\nmok_certificate=%s\n' "$(readlink -f $KEY)" "$(readlink -f $CERT)" > /etc/dkms/framework.conf.d/linuwu-akmods-key.conf
fi

dkms remove linuwu-sense/1.0 --all >/dev/null 2>&1 || true
rm -rf $SRC
mkdir -p $SRC
cp -r "$TMP/repo/src" "$TMP/repo/LICENSE" $SRC/
printf 'obj-m := src/linuwu_sense.o\n' > $SRC/Makefile
cat > $SRC/dkms.conf <<'DKMS'
PACKAGE_NAME="linuwu-sense"
PACKAGE_VERSION="1.0"
AUTOINSTALL="yes"
MAKE[0]="make -C ${kernel_source_dir} M=${dkms_tree}/${PACKAGE_NAME}/${PACKAGE_VERSION}/build modules"
CLEAN="make -C ${kernel_source_dir} M=${dkms_tree}/${PACKAGE_NAME}/${PACKAGE_VERSION}/build clean"
BUILT_MODULE_NAME[0]="linuwu_sense"
BUILT_MODULE_LOCATION[0]="src/"
DEST_MODULE_LOCATION[0]="/extra"
DKMS
dkms install linuwu-sense/1.0

echo "== 2/4 Quyền đọc pin receiver chuột / bàn phím"
cat > /etc/udev/rules.d/70-sekai-peripherals.rules <<'RULES'
SUBSYSTEM=="hidraw", ENV{ID_USB_VENDOR_ID}=="3151", ENV{ID_USB_INTERFACE_NUM}=="02", TAG+="uaccess"
SUBSYSTEM=="hidraw", ENV{ID_USB_VENDOR_ID}=="373b", ENV{ID_USB_INTERFACE_NUM}=="01", TAG+="uaccess"
RULES
udevadm control --reload && udevadm trigger --subsystem-match=hidraw

echo "== 3/4 Nạp module thay cho acer_wmi"
modprobe -r acer_wmi || true
if ! modprobe linuwu_sense; then
    echo "Nạp module thất bại, khôi phục acer_wmi."; modprobe acer_wmi; exit 1
fi
echo "blacklist acer_wmi" > /etc/modprobe.d/linuwu-sense.conf
echo linuwu_sense > /etc/modules-load.d/linuwu-sense.conf

echo "== 4/4 Cho phép $USER_NAME chỉnh chế độ, quạt, sạc"
D="/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi"
S=$D/predator_sense
[ -d "$S" ] || S=$D/nitro_sense
{
    echo "z /sys/firmware/acpi/platform_profile 0664 root $GROUP"
    echo "z $S/fan_speed 0664 root $GROUP"
    echo "z $S/battery_limiter 0664 root $GROUP"
} > /etc/tmpfiles.d/linuwu-sense.conf
# lúc khởi động tmpfiles có thể chạy trước khi module nạp xong: chạy lại sau khi nạp
cat > /etc/systemd/system/linuwu-sense-perms.service <<'UNIT'
[Unit]
Description=Permissions for the Predator controls
After=systemd-modules-load.service
[Service]
Type=oneshot
ExecStartPre=/usr/bin/sleep 3
ExecStart=/usr/bin/systemd-tmpfiles --create /etc/tmpfiles.d/linuwu-sense.conf
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable linuwu-sense-perms.service
bash "$HERE/fallback.sh"
sleep 2
systemd-tmpfiles --create /etc/tmpfiles.d/linuwu-sense.conf
[ -d "$S" ] && echo "XONG. Bấm vào pin trên thanh để dùng." || echo "Module đã nạp nhưng không có bảng điều khiển cho máy này; gỡ bằng uninstall.sh."
