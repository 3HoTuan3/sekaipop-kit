# lib/fedora.sh: what SekaiPop needs on Fedora. Sourced by install.sh.
# SekaiPop's own dependency installer only knows pacman, so these are the same jobs with dnf:
# packages, fonts, services, the video group.

HYPRLAND_COPR=lionheartp/Hyprland   # the one the Hyprland wiki names; also has Quickshell and matugen
FEDORA_MINIMUM=44                   # the oldest release that COPR builds for
SHADER_QT=6.12                      # the .qsb files in SekaiPop are built with this Qt; older ones can't read them
ICON_FONT_COMMIT=10ecc14790612ca8fd164e3f4ffe9c16fc50d5b7
ICON_FONT_FILE='MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf'

FEDORA_PACKAGES=(
    # compositor, shell, Qt
    hyprland hypridle hyprpicker hyprsunset quickshell matugen
    qt6-qtbase qt6-qtdeclarative qt6-qtmultimedia qt6-qtsvg qt6-qtimageformats qt6-qtwayland qt6-qtshadertools
    # session
    dbus polkit mesa-dri-drivers mesa-vulkan-drivers xorg-x11-server-Xwayland
    xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk xdg-utils xdg-user-dirs
    gnome-keyring libsecret gvfs upower
    # sound, network, bluetooth
    pipewire pipewire-alsa pipewire-pulseaudio pipewire-utils pulseaudio-utils wireplumber playerctl
    NetworkManager NetworkManager-wifi nm-connection-editor bluez blueman
    # tools the shell calls
    libnotify wl-clipboard cliphist jq curl git python3 python3-numpy grim slurp swappy wf-recorder wtype
    ImageMagick tesseract tesseract-langpack-eng brightnessctl ddcutil zenity kitty cava easyeffects
    # look
    fontconfig google-noto-sans-fonts google-noto-sans-cjk-fonts google-noto-color-emoji-fonts
    adwaita-icon-theme adw-gtk3-theme qt6ct dconf glib2 xrdb libcanberra sound-theme-freedesktop
    # this kit
    rofi breeze-icon-theme zstd
)

check_fedora() {
    local release
    release=$(rpm -E %fedora)
    [ "$release" -ge "$FEDORA_MINIMUM" ] || die "Cần Fedora $FEDORA_MINIMUM trở lên (máy đang là Fedora $release)."
    command -v git >/dev/null || sudo dnf install -y git
}

install_fedora_packages() {
    local packages=("${FEDORA_PACKAGES[@]}")
    # These have alternatives that conflict with each other (RPM Fusion's ffmpeg, tuned-ppd):
    # keep the one that is there.
    command -v ffmpeg >/dev/null || packages+=(ffmpeg-free)
    rpm -q --whatprovides ppd-service >/dev/null 2>&1 || packages+=(tuned-ppd)
    command -v dolphin nautilus >/dev/null || packages+=(Thunar tumbler)

    sudo dnf install -y dnf5-plugins
    sudo dnf copr enable -y "$HYPRLAND_COPR"
    sudo dnf install -y "${packages[@]}"
}

install_fedora_fonts() {
    local fonts=$DATA/fonts/sekaipop temporary
    if ! fc-list | grep -q 'Material Symbols Rounded'; then
        mkdir -p "$fonts"
        curl -fsSL --retry 3 -g -o "$fonts/$ICON_FONT_FILE.part" \
            "https://raw.githubusercontent.com/google/material-design-icons/$ICON_FONT_COMMIT/variablefont/${ICON_FONT_FILE//,/%2C}"
        mv "$fonts/$ICON_FONT_FILE.part" "$fonts/$ICON_FONT_FILE"
    fi
    if ! fc-list | grep -q 'Google Sans Flex'; then
        temporary=$(mktemp -d)
        git clone -q --depth 1 --recurse-submodules https://github.com/end-4/google-sans-flex "$temporary/font"
        mkdir -p "$fonts"
        find "$temporary/font" -name '*.ttf' -exec cp -t "$fonts" {} +
        rm -rf "$temporary"
    fi
    fc-cache -f "$fonts"
}

enable_fedora_services() {
    sudo systemctl enable --now NetworkManager bluetooth upower
    sudo usermod -aG video "$(id -un)"   # brightness keys
    xdg-user-dirs-update
}

# Fedora 44 has Qt 6.11.
rebuild_shaders_for_older_qt() {
    local qt
    qt=$(rpm -q --qf '%{VERSION}' qt6-qtbase)
    [ "$(printf '%s\n' "$SHADER_QT" "$qt" | sort -V | head -n 1)" = "$SHADER_QT" ] && return
    PATH=/usr/lib64/qt6/bin:$PATH bash "$CONFIG/quickshell/sekaipop/shaders/compile-shaders.sh" >/dev/null
}
