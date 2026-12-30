#!/usr/bin/env bash
# install.sh [--yes] [--sddm NAME|none] [--no-deps]
# SekaiPop + these changes, presets, folder icons, keybinds and an SDDM login screen.
#   --yes         no questions
#   --sddm NAME   login screen: simple (default), another from bin/sekai-sddm --list, or none
#   --no-deps     install no packages
# Run as a normal user on Arch (and distros based on it) or Fedora. Your old configs are kept as backups.
set -euo pipefail

SEKAIPOP_REPO=https://github.com/Blapples/SekaiPop.git
SEKAIPOP_COMMIT=eb0b04b73c57ebe7717b941855e791ef2413421c   # the version the patch was made for
KIT=$(cd "$(dirname "$0")" && pwd)
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
SOURCE=${XDG_CACHE_HOME:-$HOME/.cache}/sekaipop-kit/SekaiPop
BIN=$HOME/.local/bin
WALLPAPERS=$HOME/Pictures/Wallpapers
PRESETS=$CONFIG/sekaipop/presets
PREVIEWS=$DATA/sekaipop/preset-previews
BACKUP=$CONFIG/sekaipop-kit-backup-$(date +%Y%m%d-%H%M%S)

yes=0 deps=1 sddm=simple
while [ $# -gt 0 ]; do
    case "$1" in
        --yes) yes=1 ;;
        --no-deps) deps=0 ;;
        --sddm) shift; sddm=${1:?--sddm needs a name} ;;
        -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
        *) echo "unknown option: $1 (try --help)" >&2; exit 2 ;;
    esac
    shift
done

step() { printf '\n\e[1;36m== %s\e[0m\n' "$1"; }
warn() { printf '\e[33m! %s\e[0m\n' "$1"; }
die() { printf '\e[31mx %s\e[0m\n' "$1" >&2; exit 1; }

# shellcheck source=lib/fedora.sh
. "$KIT/lib/fedora.sh"

# Copy a file over an existing one, keeping the old one when it differs.
put() { # put <source> <destination>
    if [ -f "$2" ] && ! cmp -s "$1" "$2"; then
        mkdir -p "$BACKUP$(dirname "${2#"$HOME"}")"
        cp -a "$2" "$BACKUP${2#"$HOME"}"
    fi
    install -D -m "$(stat -c %a "$1")" "$1" "$2"
}

check_system() {
    [ "$(id -u)" != 0 ] || die "Chạy bằng user thường, đừng dùng root."
    if command -v pacman >/dev/null; then
        distro=arch
        command -v git >/dev/null || sudo pacman -S --needed --noconfirm git
    elif [ -f /etc/fedora-release ]; then
        distro=fedora
        check_fedora
    else
        die "Kit hỗ trợ Arch (và distro dựa trên Arch) hoặc Fedora."
    fi
}

# On Arch, SekaiPop's own installer (next step) installs the packages, after a system update.
install_packages() {
    step "1/5 Gói phần mềm"
    if [ "$deps" = 0 ]; then echo "Bỏ qua (--no-deps)"; return; fi
    if [ "$distro" = arch ]; then echo "Cài cùng SekaiPop ở bước sau"; return; fi
    install_fedora_packages
    install_fedora_fonts
    enable_fedora_services
}

install_shell() {
    step "2/5 SekaiPop (tải từ GitHub gốc, commit ${SEKAIPOP_COMMIT:0:7}) + bản vá"
    mkdir -p "$(dirname "$SOURCE")"
    [ -d "$SOURCE/.git" ] || git clone -q "$SEKAIPOP_REPO" "$SOURCE"
    git -C "$SOURCE" cat-file -e "$SEKAIPOP_COMMIT" 2>/dev/null || git -C "$SOURCE" fetch -q origin
    git -C "$SOURCE" checkout -q --force --detach "$SEKAIPOP_COMMIT"
    git -C "$SOURCE" clean -qfd
    git -C "$SOURCE" apply --whitespace=nowarn "$KIT/patches/sekaipop.patch"
    local options=(--hypr full --kitty keep)
    [ "$yes" = 1 ] && options+=(--yes)
    # Its dependency step is pacman only; on Fedora install_packages has done that job.
    if [ "$deps" = 0 ] || [ "$distro" = fedora ]; then options+=(--no-deps); fi
    "$SOURCE/install.sh" "${options[@]}" || warn "Installer của SekaiPop báo lỗi ở trên; vẫn cài tiếp phần còn lại."
    [ -f "$CONFIG/quickshell/sekaipop/shell.qml" ] || die "SekaiPop chưa được cài."
    if [ "$distro" = fedora ]; then
        rebuild_shaders_for_older_qt
    elif [ "$deps" = 1 ]; then
        sudo pacman -S --needed --noconfirm rofi imagemagick breeze-icons libnotify curl zstd matugen
    fi
}

download_wallpaper() { # download_wallpaper <file> <url> <sha256>
    local target=$WALLPAPERS/$1
    if [ -f "$target" ] && echo "$3  $target" | sha256sum --quiet -c - 2>/dev/null; then return 0; fi
    mkdir -p "$(dirname "$target")"
    curl -fsSL --retry 3 -o "$target.part" "$2" && echo "$3  $target.part" | sha256sum --quiet -c - || {
        rm -f "$target.part"
        return 1
    }
    mv "$target.part" "$target"
}

install_preset() { # install_preset <name> <wallpaper file>
    local rendered
    rendered=$(mktemp)
    sed "s|@HOME@|$HOME|g" "$KIT/presets/$1.json" > "$rendered"
    chmod 644 "$rendered"
    put "$rendered" "$PRESETS/$1.json"
    rm -f "$rendered"
    magick -quiet "$2" -resize 480x270^ -gravity center -extent 480x270 "$PREVIEWS/$1.png"
}

install_presets() {
    step "3/5 Preset, hình nền, icon thư mục"
    mkdir -p "$PRESETS" "$PREVIEWS" "$DATA/icons" "$WALLPAPERS"
    tar --zstd -xf "$KIT/icons/sekai-folders.tar.zst" -C "$DATA/icons"

    local default=$WALLPAPERS/default-wallpaper.png preset file url sha256
    cp "$SOURCE/sekaipop/assets/images/default-wallpaper.png" "$default"
    install_preset goc "$default"

    while IFS=$'\t' read -r preset file url sha256 _; do
        echo "  $preset"
        if download_wallpaper "$file" "$url" "$sha256"; then
            install_preset "$preset" "$WALLPAPERS/$file"
        else
            warn "Không tải được hình của '$preset' ($url); bỏ qua preset này. Chạy lại để thử lại."
        fi
    done < <(grep -v '^#' "$KIT/data/wallpapers.tsv")

    montage "$PREVIEWS"/{canh2d,do,dao-may,cay-co-thu}.png -tile 2x2 -geometry 240x135+0+0 "$PREVIEWS/random.png" 2>/dev/null \
        || cp "$PREVIEWS/goc.png" "$PREVIEWS/random.png"
    [ -f "$CONFIG/sekaipop/settings.json" ] || install -D -m 644 "$KIT/data/settings.json" "$CONFIG/sekaipop/settings.json"
}

install_desktop() {
    step "4/5 Phím tắt, Alt+Tab, menu preset"
    local script file
    for script in "$KIT"/bin/*; do put "$script" "$BIN/${script##*/}"; done
    put "$KIT/data/sddm.tsv" "$DATA/sekaipop-kit/sddm.tsv"
    put "$KIT/patches/silent.patch" "$DATA/sekaipop-kit/silent.patch"
    put "$KIT/quickshell/alttab.qml" "$CONFIG/quickshell/alttab/shell.qml"
    put "$KIT/rofi/sekai-preset.rasi" "$CONFIG/rofi/sekai-preset.rasi"
    for file in "$KIT"/hypr/custom/*.lua; do put "$file" "$CONFIG/hypr/custom/${file##*/}"; done
    # Hyprland has no minimise; the button only freezes Chromium apps, so take it away.
    command -v gsettings >/dev/null && gsettings set org.gnome.desktop.wm.preferences button-layout 'icon:maximize,close' || true
    for file in "$KIT"/predator/*.sh; do put "$file" "$DATA/sekai-predator/${file##*/}"; done
    put "$KIT/tools/bt-sync.py" "$DATA/sekai-btsync/bt-sync.py"
    install_apps
    install_peripheral_rules
}

# Lets the logged-in user ask the mouse / keyboard receivers for their battery level.
install_peripheral_rules() {
    printf '%s\n' \
        'SUBSYSTEM=="hidraw", ENV{ID_USB_VENDOR_ID}=="3151", ENV{ID_USB_INTERFACE_NUM}=="02", TAG+="uaccess"' \
        'SUBSYSTEM=="hidraw", ENV{ID_USB_VENDOR_ID}=="373b", ENV{ID_USB_INTERFACE_NUM}=="01", TAG+="uaccess"' \
        | sudo tee /etc/udev/rules.d/70-sekai-peripherals.rules >/dev/null \
        && sudo udevadm control --reload && sudo udevadm trigger --subsystem-match=hidraw \
        || warn "Chưa cấp được quyền đọc pin chuột / bàn phím."
}

# The app manager reads dnf's history, so it is Fedora only.
install_apps() {
    [ "$distro" = fedora ] || return 0
    put "$KIT/apps/appman.py" "$DATA/sekai-appman/appman.py"
    mkdir -p "$DATA/applications"
    printf '[Desktop Entry]\nType=Application\nName=Quản lý ứng dụng\nExec=python3 -I "%s"\nIcon=system-software-install\nCategories=System;\n' \
        "$DATA/sekai-appman/appman.py" > "$DATA/applications/sekai-appman.desktop"
    # GNOME Settings refuses to start outside GNOME unless told otherwise
    local settings=/usr/share/applications/org.gnome.Settings.desktop
    if [ -f "$settings" ]; then
        sed 's|^Exec=|Exec=env XDG_CURRENT_DESKTOP=GNOME |' "$settings" > "$DATA/applications/org.gnome.Settings.desktop"
    fi
}

install_login_screen() {
    step "5/5 Màn hình đăng nhập SDDM"
    case "$sddm" in
        none) echo "Bỏ qua. Cài sau bằng: sekai-sddm" ;;
        *) "$KIT/bin/sekai-sddm" "$sddm" || warn "Chưa cài được SDDM theme; thử lại bằng: sekai-sddm" ;;
    esac
}

check_system
install_packages
install_shell
install_presets
install_desktop
install_login_screen

# A dropped download leaves a package out, and SekaiPop's installer goes on without it.
for program in Hyprland qs matugen; do
    command -v "$program" >/dev/null || die "Thiếu $program: có gói chưa tải được. Chạy lại ./install.sh."
done

step "Xong"
case "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)/$(cat /sys/class/dmi/id/product_name 2>/dev/null)" in
    Acer/Predator\ *|Acer/Nitro\ *) echo "Máy Acer Predator/Nitro: chỉnh quạt, chế độ, sạc 80% bằng: sudo bash $DATA/sekai-predator/install.sh" ;;
esac
[ -d "$BACKUP" ] && echo "File cũ của bạn: $BACKUP"
echo "Đăng xuất, chọn phiên 'Hyprland' (không phải uwsm) rồi đăng nhập lại."
echo "Super+T: menu preset   Super+F9: ngẫu nhiên   Super+/: mọi phím tắt   sekai-sddm: đổi màn hình đăng nhập"
