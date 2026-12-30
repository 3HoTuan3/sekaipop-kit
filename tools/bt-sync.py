#!/usr/bin/env python3
"""Chép khoá ghép đôi Bluetooth từ Windows sang Linux (dual boot).

Thứ tự: ghép đôi trên Linux -> khởi động Windows, ghép đôi lại -> về Linux, chạy:
    sudo python3 -I bt-sync.py
Ổ Windows chỉ được gắn để ĐỌC. File khoá cũ trên Linux được sao lưu (.bak).
Chỉ xử lý thiết bị Bluetooth thường (tai nghe, loa), không xử lý thiết bị LE (một số chuột, bàn phím).
"""
import glob, json, os, re, shutil, subprocess, sys, tempfile

if os.geteuid() != 0:
    sys.exit("Chạy bằng: sudo python3 -I " + sys.argv[0])
try:
    import hivex
except ImportError:
    sys.exit("Thiếu thư viện đọc registry. Chạy: sudo dnf install python3-hivex")

def mac(raw):
    return ":".join(raw[i:i + 2] for i in range(0, 12, 2)).upper()

def windows_keys():
    """{(adapter, device): KEY} từ registry của Windows."""
    disks = json.loads(subprocess.check_output(["lsblk", "-J", "-p", "-o", "NAME,FSTYPE"]))["blockdevices"]
    parts = [p["name"] for d in disks for p in d.get("children", []) if p["fstype"] == "ntfs"]
    for part in parts:
        mnt = tempfile.mkdtemp()
        if subprocess.run(["mount", "-t", "ntfs3", "-o", "ro", part, mnt], capture_output=True).returncode:
            print(f"Không gắn được {part} (Windows đang ngủ đông? Hãy tắt Fast Startup).")
            os.rmdir(mnt)
            continue
        try:
            hive = os.path.join(mnt, "Windows/System32/config/SYSTEM")
            if not os.path.exists(hive):
                continue
            h = hivex.Hivex(hive)
            select = h.node_get_child(h.root(), "Select")
            current = h.value_dword(h.node_get_value(select, "Current"))
            node = h.node_get_child(h.root(), f"ControlSet{current:03d}")
            for name in ("Services", "BTHPORT", "Parameters", "Keys"):
                node = node and h.node_get_child(node, name)
            keys = {}
            for adapter in h.node_children(node) if node else []:
                for value in h.node_values(adapter):
                    device = h.value_key(value)
                    data = h.value_value(value)[1]
                    if re.fullmatch("[0-9a-fA-F]{12}", device) and len(data) == 16:
                        keys[mac(h.node_name(adapter)), mac(device)] = data.hex().upper()
            return keys
        finally:
            subprocess.run(["umount", mnt])
            os.rmdir(mnt)
    sys.exit("Không tìm thấy registry Windows.")

def main():
    keys, changed = windows_keys(), 0
    for (adapter, device), key in keys.items():
        info = f"/var/lib/bluetooth/{adapter}/{device}/info"
        if not os.path.exists(info):
            print(f"{device}: chưa ghép đôi trên Linux, bỏ qua")
            continue
        text = open(info).read()
        new, n = re.subn(r"(?ms)(^\[LinkKey\]\n(?:(?!\[).*\n)*?Key=)[0-9A-Fa-f]{32}", r"\g<1>" + key, text)
        name = (re.search(r"^Name=(.*)$", text, re.M) or [None, device])[1]
        if not n:
            print(f"{name}: không có LinkKey (thiết bị LE?), bỏ qua")
        elif new == text:
            print(f"{name}: khoá đã khớp")
        else:
            shutil.copy2(info, info + ".bak")
            open(info, "w").write(new)
            print(f"{name}: đã cập nhật khoá")
            changed += 1
    if changed:
        subprocess.run(["systemctl", "restart", "bluetooth"])
        print("Xong. Bật tai nghe để nó tự kết nối.")

main()
