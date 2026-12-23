# sekaipop-kit

Cài [SekaiPop](https://github.com/Blapples/SekaiPop) (Hyprland + Quickshell) kèm bản vá, preset, icon thư mục, phím tắt và màn hình đăng nhập SDDM, bằng một lệnh.

Dành cho Arch, CachyOS, EndeavourOS. Cần Hyprland 0.55 trở lên. Tự cài driver GPU trước.

```bash
git clone https://github.com/khang-ngo4444/sekaipop-kit
cd sekaipop-kit
./install.sh
```

Chạy bằng user thường. Xong thì đăng xuất và chọn phiên **Hyprland** (không phải uwsm).

| Tùy chọn | Tác dụng |
|---|---|
| `--yes` | Không hỏi gì |
| `--sddm TÊN` | Màn hình đăng nhập khác thay cho `simple`, hoặc `none` để bỏ qua |
| `--no-deps` | Không cài gói nào |

Config Hyprland cũ được giữ ở `~/.config/hypr.sekaipop-backup-*`, các file khác ở `~/.config/sekaipop-kit-backup-*`.

## Có gì

- **11 preset**: Hoa sương, Tàn lửa, Hành tinh mộng, Mặt nước lặng, Trời hạ, Cân Đẩu Vân, Rừng thì thầm, Sóng sao, Nắng xuyên rừng, Đảo ngủ quên, Bến chiều.
- **Màn hình đăng nhập**: [simple-sddm-2](https://github.com/JaKooLit/simple-sddm-2) của JaKooLit. Chạy `sekai-sddm` nếu muốn đổi sang 11 cái khác. Để bỏ, xóa `/etc/sddm.conf.d/zz-sekai-theme.conf`.
- Alt+Tab kiểu Windows, menu preset (Super+T), preset ngẫu nhiên (Super+F9 và mỗi lần đăng nhập).

## Khác gì SekaiPop gốc

`patches/sekaipop.patch` (sửa trong tháng 11 và 12/2026, trên commit `5234432`):

- viết lại danh sách Wi-Fi: kết nối, ngắt, quên mạng, nhập lại mật khẩu sai;
- thanh bar không còn chồng chữ khi hết chỗ; Overview nằm ngang;
- app ưu tiên vẫn báo khi bật Không làm phiền; bấm thông báo thì chuyển tới cửa sổ;
- bộ chọn vùng chụp không còn kẹt khi chơi game toàn màn hình;
- chữ rõ hơn: pill nhạc giữ chữ đậm khi tạm dừng, hình nền trong phone tối đi và chữ có viền đậm;
- bỏ equalizer Sekai Pad.

**Đừng bấm "Update now" trong Settings của SekaiPop**: nó tải bản gốc đè lên bản vá. Muốn cài lại thì chạy `./install.sh`.

## License

Code trong repo này là GPL-3.0, giống SekaiPop. Nguồn từng phần ở [NOTICE.md](NOTICE.md).
