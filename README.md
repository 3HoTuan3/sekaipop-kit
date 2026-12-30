# SekaiPop Kit

Bộ cài một lệnh cho [SekaiPop](https://github.com/Blapples/SekaiPop), desktop shell chạy trên Hyprland và Quickshell. Dùng được trên **Arch Linux** và **Fedora**.

Kit lấy SekaiPop từ repo gốc, áp bản vá, rồi cài thêm preset, icon thư mục và màn hình đăng nhập SDDM. Đây là bản tùy biến không chính thức; nếu cần SekaiPop nguyên gốc, hãy dùng repo gốc.

> [!IMPORTANT]
> Bộ cài thay config Hyprland của bạn và cài thêm nhiều gói. Hãy tạo điểm khôi phục bằng `timeshift` hoặc `snapper` trước khi chạy.

## Hỗ trợ

| Hệ điều hành | Nguồn gói |
|---|---|
| Arch Linux, CachyOS, EndeavourOS | Repo chính thức và AUR |
| Fedora 44, 45 | Repo chính thức và COPR [`lionheartp/Hyprland`](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/) |

## Trước khi cài

- Dùng user thường có quyền `sudo`, không chạy bằng root.
- Cập nhật hệ thống và khởi động lại nếu có kernel mới.
- **NVIDIA:** tự cài driver trước. Kit không đụng tới driver.

## Cài đặt

**Arch**

```bash
sudo pacman -S --needed git
git clone --depth=1 https://github.com/3HoTuan3/sekaipop-kit ~/sekaipop-kit
cd ~/sekaipop-kit
./install.sh
```

**Fedora**

```bash
sudo dnf install git
git clone --depth=1 https://github.com/3HoTuan3/sekaipop-kit ~/sekaipop-kit
cd ~/sekaipop-kit
./install.sh
```

Cài xong, khởi động lại và chọn phiên **Hyprland** ở màn hình đăng nhập, không chọn bản *uwsm*. Nhấn `Super + /` để xem mọi phím tắt.

## Có gì khác bản gốc

- **Quick Panel:** nút xếp theo lưới như điện thoại, thông báo dễ đọc hơn và kéo rộng được.
- **Màn hình khóa:** thêm kiểu Calm, gõ phím tạo gợn sóng, có nút điều khiển nhạc.
- **Wi-Fi:** kết nối, quên mạng, nhập lại mật khẩu và chọn mạng nối trước, ngay trong danh sách.
- **Thông báo:** app ưu tiên vẫn báo khi bật Không làm phiền.
- **Bar và Overview:** không còn chồng chữ khi thiếu chỗ.
- **Thêm:** 11 preset, Alt+Tab kiểu Windows, 12 màn hình đăng nhập.
- **Bỏ:** equalizer Sekai Pad.
- **Popup pin:** một danh sách cho tai nghe Bluetooth, chuột, bàn phím không dây và DAC/AMP USB (bấm để đổi đầu ra).
- **Acer Predator / Nitro:** nhiệt độ, tốc độ quạt, chế độ máy, giới hạn sạc (xem dưới).
- **Chuông:** mở điện thoại thẳng vào thông báo.
- **Điện thoại:** vuốt hoặc lăn chuột để chuyển giữa bảng điều khiển và danh sách app.
- **Cửa sổ:** nút phóng to dùng được, thanh bar tự ẩn khi phóng to, bỏ nút thu nhỏ.
- **Thời tiết:** tùy chọn dùng vị trí máy.

Toàn bộ thay đổi nằm trong [`patches/sekaipop.patch`](patches/sekaipop.patch), dựa trên commit [`eb0b04b`](https://github.com/Blapples/SekaiPop/commit/eb0b04b73c57ebe7717b941855e791ef2413421c).

## Sau khi cài

**Cập nhật**

```bash
cd ~/sekaipop-kit && git pull && ./install.sh
```

> [!WARNING]
> Không dùng nút **Update now** trong Settings của SekaiPop: nó ghi đè bản vá. Nếu lỡ bấm, chạy lại `./install.sh`.

**Đổi màn hình đăng nhập:** chạy `sekai-sddm` rồi chọn trong danh sách.

**Đang dùng GDM hoặc trình đăng nhập khác:** kit không tự thay. Muốn chuyển sang SDDM:

```bash
sudo systemctl disable gdm
sudo systemctl enable sddm
```

**Thêm phím tắt riêng:** sửa `~/.config/hypr/custom/keybinds.lua`. Lần cài sau sẽ thay file này, bản cũ nằm trong thư mục sao lưu.

## Acer Predator / Nitro

```bash
sudo bash ~/.local/share/sekai-predator/install.sh
```

Script tải [Linuwu-Sense](https://github.com/0x7375646F/Linuwu-Sense) ở một commit cố định, kiểm tra driver có ghi tên máy bạn không, rồi cài qua DKMS. Máy không được hỗ trợ thì script dừng, không đổi driver.

> [!WARNING]
> Đây là module kernel của bên thứ ba, **thay** driver `acer_wmi`. Nếu module không nạp được (ví dụ sau khi cập nhật kernel), máy tự quay về `acer_wmi` khi khởi động. Gỡ hẳn: `sudo bash ~/.local/share/sekai-predator/uninstall.sh`.

Mới thử trên **Predator PHN16-71, Fedora 44**. Các máy khác và Arch chưa được thử.

## Chuột, bàn phím không dây

Đọc được pin qua đầu thu CompX (USB vendor `373b`) và ROYUAN (`3151`), theo giao thức trong [perikit](https://github.com/hasiiib/perikit). `install.sh` cấp quyền đọc cho tài khoản đang đăng nhập.

## Dual boot: tai nghe Bluetooth phải ghép lại

Ghép trên Linux, rồi ghép lại trong Windows, về Linux chạy:

```bash
sudo python3 -I ~/.local/share/sekai-btsync/bt-sync.py
```

Cần thư viện Python của `hivex` (Fedora: `python3-hivex`, Arch: `hivex`).

## Lỗi thường gặp

- **Đăng nhập vào chỉ thấy màn hình trống:** kiểm tra đã chọn phiên Hyprland thường, rồi xem `qs -c sekaipop log`.
- **Báo "is not a type" sau khi cập nhật:** chạy `qs kill -c sekaipop; qs -c sekaipop -d`.
- **Báo thiếu gói hoặc thiếu preset:** mạng bị ngắt khi tải, chạy lại `./install.sh`.
- **Fedora, màn hình đăng nhập động không chạy video:** cài `ffmpeg` từ [RPM Fusion](https://rpmfusion.org/Configuration), hoặc chọn theme tĩnh.
- **Fedora, không hiện số gói cần cập nhật:** SekaiPop chỉ đếm được gói của Arch.

Lỗi khác xin báo ở [Issues](https://github.com/3HoTuan3/sekaipop-kit/issues) của repo này, không báo cho tác giả SekaiPop.

## Khôi phục

```bash
~/.cache/sekaipop-kit/SekaiPop/install.sh --restore   # trả lại config Hyprland cũ
sudo rm /etc/sddm.conf.d/zz-sekai-theme.conf          # trả lại màn hình đăng nhập cũ
```

Các file khác bị thay nằm trong `~/.config/sekaipop-kit-backup-*`. Nếu có `/etc/sddm.conf.before-sekai`, chép nó đè lên `/etc/sddm.conf`.

## Cảm ơn

- [SekaiPop](https://github.com/Blapples/SekaiPop) của Blapples, nền tảng của bộ này.
- [dots-hyprland](https://github.com/end-4/dots-hyprland) của end-4, config Hyprland mà SekaiPop dựa vào.
- [Arch-Hyprland](https://github.com/JaKooLit/Arch-Hyprland) và [Fedora-Hyprland](https://github.com/JaKooLit/Fedora-Hyprland) của JaKooLit, mẫu cho cách trình bày bộ cài.
- [COPR Hyprland](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/) của lionheartp cho Fedora.

Nguồn của theme SDDM và icon nằm trong [NOTICE.md](NOTICE.md).

## Giấy phép

[GPL-3.0](LICENSE), giống SekaiPop. Dự án fan không chính thức, không liên kết với SEGA, Colorful Palette hay Crypton Future Media.

## Kiểu Smooth

Chọn ở Settings → Thanh trên → Kiểu → **Smooth** (lấy cảm hứng từ [fursonek/smooth](https://github.com/fursonek/smooth), viết lại, không chép mã).

- Thanh trên dạng đảo kính: workspace, CPU/RAM (bấm xem chi tiết), mạng (tốc độ, chọn Wi-Fi), khay, thời tiết, bảng cài nhanh.
- Settings có cột mục bên trái và chữ tiếng Việt kèm giải thích.
