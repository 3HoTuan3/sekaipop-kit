# SekaiPop Kit

Bộ cài một lệnh cho [SekaiPop](https://github.com/Blapples/SekaiPop), desktop shell chạy trên Hyprland và Quickshell. Kit tải SekaiPop từ repo gốc ở một phiên bản cố định, áp bản vá, rồi cài thêm preset, icon thư mục, phím tắt và màn hình đăng nhập SDDM.

Đây là bản tùy biến không chính thức. Nếu cần SekaiPop nguyên gốc và mới nhất, hãy dùng repo gốc.

## Yêu cầu

- Arch Linux, CachyOS hoặc EndeavourOS
- Hyprland 0.55 trở lên
- User thường có quyền `sudo`
- Driver GPU đã cài sẵn; kit không đụng tới driver

## Cài đặt

```bash
git clone https://github.com/khang-ngo4444/sekaipop-kit
cd sekaipop-kit
./install.sh
```

Cài xong, đăng xuất và chọn phiên **Hyprland** (không phải uwsm).

| Tùy chọn | Tác dụng |
|---|---|
| `--yes` | Không hỏi xác nhận |
| `--sddm TÊN` | Chọn màn hình đăng nhập, mặc định `simple`; `none` để bỏ qua |
| `--no-deps` | Không cài gói |

Cập nhật bằng `git pull && ./install.sh`.

> [!WARNING]
> Không dùng nút **Update now** trong Settings của SekaiPop: nó ghi đè bản vá bằng bản gốc. Nếu lỡ bấm, chạy lại `./install.sh`.

## Thay đổi so với bản gốc

Bản vá [`patches/sekaipop.patch`](patches/sekaipop.patch) dựa trên commit [`5234432`](https://github.com/Blapples/SekaiPop/commit/5234432ba51d054a8505fe3516b316bdecf2494e).

- **Quick Panel:** chữ thông báo lớn hơn, danh sách mở rộng khi cuộn, có hiệu ứng và tên nút khi trỏ chuột.
- **Màn hình khóa:** thêm kiểu Calm, không có ô mật khẩu, gõ phím tạo gợn sóng.
- **Wi-Fi:** kết nối, ngắt, quên mạng và nhập lại mật khẩu sai ngay trong danh sách.
- **Thông báo:** app ưu tiên vẫn báo khi bật Không làm phiền; bấm vào thì chuyển tới cửa sổ.
- **Bar và Overview:** không còn chồng chữ khi thiếu chỗ; Overview nằm ngang.
- **Chụp vùng màn hình:** không còn kẹt khi chơi game toàn màn hình.
- **Đã bỏ:** equalizer Sekai Pad.

Kit còn có 11 preset, Alt+Tab kiểu Windows và 12 màn hình đăng nhập. Chạy `sekai-sddm` để đổi màn hình đăng nhập.

## Phím tắt

| Phím | Tác dụng |
|---|---|
| `Super + /` | Xem mọi phím tắt |
| `Super + N` | Quick Panel |
| `Super + I` | Settings |
| `Super + L` | Khóa màn hình |
| `Super + T` | Menu preset |
| `Super + F9` | Preset ngẫu nhiên |
| `Super + Q` | Đóng cửa sổ; game Steam và Discord thì thoát hẳn |
| `Super + Shift + Q` | Buộc dừng ứng dụng, mất dữ liệu chưa lưu |

Phím riêng đặt trong `~/.config/hypr/custom/keybinds.lua`. Chạy lại `install.sh` sẽ thay file này và giữ bản cũ trong thư mục sao lưu.

## Sao lưu và khôi phục

| Phần | Cách khôi phục |
|---|---|
| Config Hyprland | `~/.cache/sekaipop-kit/SekaiPop/install.sh --restore` |
| File khác bị thay | Chép lại từ `~/.config/sekaipop-kit-backup-*` |
| Màn hình đăng nhập | Xóa `/etc/sddm.conf.d/zz-sekai-theme.conf`; nếu có `/etc/sddm.conf.before-sekai` thì chép đè lên `/etc/sddm.conf` |

## Xử lý sự cố

- **Shell không khởi động:** xem `qs -c sekaipop log` và kiểm tra đã chọn đúng phiên Hyprland.
- **Báo "is not a type" sau khi cập nhật:** chạy `qs kill -c sekaipop; qs -c sekaipop -d`.
- **Thiếu preset:** lỗi mạng khi tải, chạy lại `./install.sh`.

Lỗi do bản vá xin báo tại repo này, không báo cho tác giả SekaiPop.

## Giấy phép và nguồn

Phát hành theo [GPL-3.0](LICENSE), giống SekaiPop. Kit dựa trên [SekaiPop](https://github.com/Blapples/SekaiPop) của Blapples và [dots-hyprland](https://github.com/end-4/dots-hyprland) của end-4. Nguồn của theme SDDM và icon nằm trong [NOTICE.md](NOTICE.md).

Dự án fan không chính thức, không liên kết với SEGA, Colorful Palette hay Crypton Future Media.
