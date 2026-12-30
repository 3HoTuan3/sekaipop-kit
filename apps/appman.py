#!/usr/bin/env python3
"""Quản lý ứng dụng: liệt kê app, gỡ cài đặt và dọn dữ liệu còn sót lại."""
import os, re, shlex, shutil, sqlite3, subprocess, threading
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gio, GLib, Pango

HOME = os.path.expanduser("~")
ROOTS = [HOME + p for p in ("/.config", "/.cache", "/.local/share", "/.local/state", "/.var/app", "")]
# Tên quá chung hoặc thuộc hệ thống: không bao giờ coi là dữ liệu riêng của một app.
GENERIC = set("""applications icons fonts themes systemd google mozilla kde gtk gtk3 gtk4 config cache local share
state var app autostart dbus trash keyrings python python3 bash zsh env sh flatpak java electron wine desktop
hypr quickshell sekaipop ssh gnupg pki mime dconf pulse pipewire snap bin lib opt usr run settings files
terminal browser editor player viewer manager org com io dev net md""".split())
# Gói không cho gỡ từ đây.
PROTECTED = re.compile(r"^(kernel|systemd|glibc|bash|zsh|sudo|dnf|rpm|polkit|hyprland|quickshell|sddm|gdm|"
                       r"plasma-(workspace|desktop|login)|gnome-(shell|session)|NetworkManager|pipewire|mutter|kwin|"
                       r"xorg|mesa|akmod|nvidia|xorg-x11-drv-nvidia)($|-)")

def norm(s):
    return re.sub(r"[^a-z0-9]", "", s.lower())

def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, env=dict(os.environ, LANG="C.UTF-8"))

def size_of(path):
    out = run("du", "-sb", "--", path).stdout.split()
    return int(out[0]) if out else 0

def human(n):
    for u in ("B", "KB", "MB"):
        if n < 1024:
            return f"{n:.0f} {u}"
        n /= 1024
    return f"{n:.1f} GB"

def exec_path(cmdline):
    try:
        words = shlex.split(cmdline)
    except ValueError:
        return ""
    while words and (words[0] == "env" or "=" in words[0].split("/")[0]):
        words.pop(0)
    return words[0] if words else ""

HISTORY = "/usr/lib/sysimage/libdnf5/transaction_history.sqlite"
GROUPS = ["Bạn tự cài (Fedora / kho phần mềm)", "Flatpak", "AppImage (tự cắm)", "Cài tay (/opt, thủ công)",
          "Lối tắt hỏng", "Cài kèm theo app khác", "Có sẵn theo máy"]

def rpm_origin():
    """(gói có từ lúc dựng bộ cài, gói bạn gõ lệnh / bấm cài) theo lịch sử dnf."""
    try:
        db = sqlite3.connect(f"file:{HISTORY}?mode=ro&immutable=1", uri=True)
        q = """select distinct n.name from trans_item i join rpm r on r.item_id = i.item_id
               join pkg_name n on n.id = r.name_id where i.action_id = 1 and """
        # Hai giao dịch đầu là lúc dựng bộ cài.
        stock = {x for x, in db.execute(q + "i.trans_id <= 2")}
        user = {x for x, in db.execute(q + "i.trans_id > 2 and i.reason_id in (2, 6)")}
        return stock, user
    except sqlite3.Error:
        return set(), set()

def group_of(a, stock, user):
    fixed = {"flatpak": 1, "appimage": 2, "opt": 3, "manual": 3, "broken": 4}
    if a["kind"] in fixed:
        return fixed[a["kind"]]
    if a["pkg"] in stock or not stock:
        return 6
    return 0 if a["pkg"] in user else 5

def scan():
    dirs = [HOME + "/.local/share"] + os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")
    dirs += [HOME + "/.local/share/flatpak/exports/share", "/var/lib/flatpak/exports/share"]
    apps, seen = [], set()
    for d in dirs:
        d = os.path.join(d.rstrip("/"), "applications")
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if not f.endswith(".desktop") or f in seen or f == "sekai-appman.desktop":
                continue
            path = os.path.join(d, f)
            kf = GLib.KeyFile()
            try:
                kf.load_from_file(path, GLib.KeyFileFlags.NONE)
                def get(k):
                    try:
                        return kf.get_string("Desktop Entry", k)
                    except GLib.Error:
                        return ""
                if get("Type") != "Application":
                    continue
                seen.add(f)
                if get("NoDisplay") == "true" or get("Hidden") == "true":
                    continue
                name = kf.get_locale_string("Desktop Entry", "Name", None)
                cmd, icon = get("Exec"), get("Icon")
            except GLib.Error:
                continue
            if path.startswith(HOME) and os.path.exists("/usr/share/applications/" + f):
                path = "/usr/share/applications/" + f   # lối tắt chỉnh riêng của một app hệ thống
            exe = exec_path(cmd)
            full = exe if exe.startswith("/") else (shutil.which(exe) or "")
            a = dict(id=f[:-8], name=name, icon=icon, desktop=path, exe=full or exe, kind="manual", pkg="")
            if "/flatpak/exports/" in path:
                a.update(kind="flatpak", pkg=a["id"])
            elif not full or not os.path.exists(full):
                a["kind"] = "broken"
            elif full.lower().endswith(".appimage"):
                a["kind"] = "appimage"
            elif full.startswith("/opt/"):
                a["kind"] = "opt"
            apps.append(a)
    # Gói RPM nào sở hữu file .desktop (hỏi một lần cho tất cả).
    system = [a for a in apps if a["desktop"].startswith("/usr/")]
    if system:
        out = run("rpm", "-qf", "--qf", "%{NAME}\n", *[a["desktop"] for a in system]).stdout.splitlines()
        if len(out) == len(system):
            for a, pkg in zip(system, out):
                if " " not in pkg:
                    a.update(kind="rpm", pkg=pkg)
    stock, user = rpm_origin()
    for a in apps:
        a["group"] = group_of(a, stock, user)
    return sorted(apps, key=lambda a: (a["group"], a["name"].lower()))

def keys_of(a):
    raw = [a["id"], a["id"].split(".")[-1], a["name"], a["pkg"], os.path.basename(a["exe"])]
    if a["exe"].startswith("/opt/"):
        raw.append(a["exe"].split("/")[2])
    raw += [re.sub(r"(?i)\.appimage$|[-_](app|desktop|browser|stable|bin)$", "", r) for r in raw]
    return {k for k in map(norm, raw) if len(k) >= 3 and k not in GENERIC}

def leftovers(a):
    keys = keys_of(a)
    found = []
    def match(entry):
        n = norm(entry)
        # trùng tên, hoặc tên kèm số phiên bản (AndroidStudio2024.3)
        return n in keys or any(len(k) >= 6 and n.startswith(k) and n[len(k):].isdigit() for k in keys)
    for root in ROOTS:
        if not os.path.isdir(root):
            continue
        for e in os.listdir(root):
            p = os.path.join(root, e)
            if root == HOME:
                if e.startswith(".") and e not in (".config", ".cache", ".local", ".var") and match(e[1:]):
                    found.append(p)
                continue
            if match(e):
                found.append(p)
            elif os.path.isdir(p) and not os.path.islink(p) and (norm(e) not in GENERIC or norm(e) in ("google", "mozilla")):
                # thư mục của hãng: ~/.config/Google/AndroidStudio..., BraveSoftware/Brave-Browser
                try:
                    found += [os.path.join(p, c) for c in os.listdir(p) if match(c)]
                except OSError:
                    pass
    auto = os.path.join(HOME, ".config/autostart", a["id"] + ".desktop")
    if os.path.exists(auto):
        found.append(auto)
    return sorted(set(found))

def program_items(a):
    """Những thứ tạo nên chính chương trình: (nhãn, loại, đường dẫn hoặc gói)."""
    items = []
    k = a["kind"]
    if k == "rpm":
        items.append((f"Gói Fedora: {a['pkg']}", "rpm", a["pkg"]))
    elif k == "flatpak":
        items.append((f"Flatpak: {a['pkg']} (kèm dữ liệu trong ~/.var/app)", "flatpak", a["pkg"]))
    else:
        if k == "appimage" and a["exe"].startswith(HOME + "/"):
            items.append((a["exe"], "trash", a["exe"]))
        if k == "opt":
            parts = a["exe"].split("/")
            top = "/".join(parts[:3])
            if len(parts) > 3 and run("rpm", "-qf", top).returncode != 0:
                items.append((f"{top}  (cần mật khẩu, xoá hẳn)", "opt", top))
            elif len(parts) > 3:
                pkg = run("rpm", "-qf", "--qf", "%{NAME}", a["exe"]).stdout
                if pkg and " " not in pkg:
                    items.append((f"Gói Fedora: {pkg}", "rpm", pkg))
        if a["desktop"].startswith(HOME + "/"):
            items.append((a["desktop"], "trash", a["desktop"]))
    return items

class Win(Gtk.Window):
    KINDS = {"rpm": "Fedora", "flatpak": "Flatpak", "appimage": "AppImage", "opt": "/opt",
             "manual": "Thủ công", "broken": "Lối tắt hỏng"}

    def __init__(self):
        super().__init__(title="Quản lý ứng dụng")
        self.set_default_size(980, 640)
        self.apps, self.current, self.checks = [], None, []
        box = Gtk.Box(spacing=10, margin=10)
        self.add(box)

        left = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        left.set_size_request(340, -1)
        self.search = Gtk.SearchEntry(placeholder_text="Tìm ứng dụng…")
        self.search.connect("search-changed", lambda *_: self.list.invalidate_filter())
        self.list = Gtk.ListBox()
        self.list.set_filter_func(lambda r: self.search.get_text().lower() in
                                  (r.app["name"] + " " + self.KINDS[r.app["kind"]]).lower())
        self.list.set_header_func(self.header)
        self.list.connect("row-selected", lambda _, r: r and self.show_app(r.app))
        sc = Gtk.ScrolledWindow(vexpand=True)
        sc.add(self.list)
        self.count = Gtk.Label(xalign=0)
        for w in (self.search, sc, self.count):
            left.pack_start(w, w is sc, w is sc, 0)
        box.pack_start(left, False, False, 0)

        right = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        self.title = Gtk.Label(xalign=0)
        self.info = Gtk.Label(xalign=0, wrap=True, selectable=True)
        self.items = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        sc2 = Gtk.ScrolledWindow(vexpand=True)
        sc2.add(self.items)
        bar = Gtk.Box(spacing=8)
        self.b_data = Gtk.Button(label="Chỉ xoá dữ liệu đã chọn", sensitive=False)
        self.b_all = Gtk.Button(label="Gỡ cài đặt", sensitive=False)
        self.b_all.get_style_context().add_class("destructive-action")
        self.b_data.connect("clicked", lambda *_: self.remove(False))
        self.b_all.connect("clicked", lambda *_: self.remove(True))
        bar.pack_end(self.b_all, False, False, 0)
        bar.pack_end(self.b_data, False, False, 0)
        for w in (self.title, self.info, sc2, bar):
            right.pack_start(w, w is sc2, w is sc2, 0)
        box.pack_start(right, True, True, 0)
        self.reload()

    def header(self, row, before):
        g = row.app["group"]
        if before is not None and before.app["group"] == g:
            row.set_header(None)
            return
        n = sum(a["group"] == g for a in self.apps)
        label = Gtk.Label(xalign=0, margin_top=12, margin_bottom=4, margin_start=6)
        label.set_markup(f"<b>{GLib.markup_escape_text(GROUPS[g])}</b>  ({n})")
        label.show()
        row.set_header(label)

    def reload(self):
        for r in self.list.get_children():
            r.destroy()
        self.apps = scan()
        for a in self.apps:
            row, h = Gtk.ListBoxRow(), Gtk.Box(spacing=10, margin=6)
            row.app = a
            if a["icon"].startswith("/") and os.path.exists(a["icon"]):
                img = Gtk.Image.new_from_gicon(Gio.FileIcon.new(Gio.File.new_for_path(a["icon"])), Gtk.IconSize.DND)
            else:
                img = Gtk.Image.new_from_icon_name(a["icon"] or "application-x-executable", Gtk.IconSize.DND)
            img.set_pixel_size(32)
            name = Gtk.Label(label=a["name"], xalign=0, ellipsize=Pango.EllipsizeMode.END)
            kind = Gtk.Label(label=self.KINDS[a["kind"]])
            kind.get_style_context().add_class("dim-label")
            h.pack_start(img, False, False, 0)
            h.pack_start(name, True, True, 0)
            h.pack_end(kind, False, False, 0)
            row.add(h)
            self.list.add(row)
        self.list.show_all()
        self.count.set_text(f"{len(self.apps)} ứng dụng")
        self.show_app(None)

    def show_app(self, a):
        self.current, self.checks = a, []
        for w in self.items.get_children():
            w.destroy()
        self.b_all.set_sensitive(False)
        self.b_data.set_sensitive(False)
        if not a:
            self.title.set_markup("<big><b>Chọn một ứng dụng ở bên trái</b></big>")
            self.info.set_text("")
            return
        self.title.set_markup(f"<big><b>{GLib.markup_escape_text(a['name'])}</b></big>")
        self.info.set_text(f"{self.KINDS[a['kind']]} · {a['exe']}\nĐang tìm dữ liệu…")

        def work():
            prog = [(l, t, v, None) for l, t, v in program_items(a)]
            data = [(p, "trash", p, size_of(p)) for p in leftovers(a)]
            GLib.idle_add(self.fill, a, prog, data)
        threading.Thread(target=work, daemon=True).start()

    def fill(self, a, prog, data):
        if a is not self.current or self.checks:
            return
        self.info.set_text(f"{self.KINDS[a['kind']]} · {a['exe']}")
        for head, group, is_data in (("Chương trình", prog, False), ("Dữ liệu và cài đặt của app", data, True)):
            h = Gtk.Label(xalign=0, margin_top=8)
            h.set_markup(f"<b>{head}</b>")
            self.items.pack_start(h, False, False, 0)
            if not group:
                self.items.pack_start(Gtk.Label(label="Không tìm thấy gì", xalign=0), False, False, 0)
            for label, kind, value, size in group:
                text = label.replace(HOME, "~") + (f"   —  {human(size)}" if size is not None else "")
                c = Gtk.CheckButton(label=text, active=True)
                c.get_child().set_line_wrap(True)
                c.get_child().set_line_wrap_mode(Pango.WrapMode.WORD_CHAR)
                self.items.pack_start(c, False, False, 0)
                self.checks.append((c, kind, value, is_data))
        self.items.show_all()
        self.b_all.set_sensitive(bool(prog))
        self.b_data.set_sensitive(bool(data))

    def ask(self, title, detail, buttons=Gtk.ButtonsType.OK_CANCEL):
        d = Gtk.MessageDialog(transient_for=self, modal=True, buttons=buttons, text=title)
        sc = Gtk.ScrolledWindow(min_content_height=220, min_content_width=520)
        sc.add(Gtk.Label(label=detail, xalign=0, yalign=0, wrap=True, selectable=True))
        d.get_message_area().pack_start(sc, True, True, 0)
        d.show_all()
        r = d.run()
        d.destroy()
        return r == Gtk.ResponseType.OK

    def remove(self, whole):
        picked = [(k, v) for c, k, v, is_data in self.checks if c.get_active() and (whole or is_data)]
        if not picked:
            return
        lines = []
        for kind, v in picked:
            if kind == "rpm":
                out = run("dnf", "remove", "--assumeno", v)
                names = re.findall(r"^ (\S+)\s+(?:x86_64|noarch|i686)\s", out.stdout, re.M)
                bad = [n for n in names or [v] if PROTECTED.match(n)]
                if bad or not names:
                    why = ("Gỡ gói này sẽ kéo theo phần hệ thống: " + ", ".join(bad[:8])) if bad else (out.stderr or out.stdout)
                    self.ask("Không gỡ được từ đây", why, Gtk.ButtonsType.CLOSE)
                    return
                lines.append(f"Gỡ {len(names)} gói Fedora:\n   " + "\n   ".join(names))
            elif kind == "flatpak":
                lines.append(f"Gỡ Flatpak {v} và dữ liệu của nó")
            elif kind == "opt":
                lines.append(f"XOÁ HẲN {v}")
            else:
                lines.append("Vào thùng rác: " + v.replace(HOME, "~"))
        if not self.ask(f"Thực hiện với {self.current['name']}?", "\n".join(lines) + "\n\nNhớ đóng app trước."):
            return
        self.set_sensitive(False)

        def work():
            errors = []
            # Gỡ chương trình trước; nếu thất bại (vd. huỷ mật khẩu) thì giữ nguyên dữ liệu.
            for kind, v in sorted(picked, key=lambda x: x[0] == "trash"):
                if kind == "trash" and errors:
                    break
                if kind == "rpm":
                    r = run("pkexec", "dnf", "remove", "-y", v)
                elif kind == "flatpak":
                    r = run("flatpak", "uninstall", "-y", "--delete-data", v)
                elif kind == "opt":
                    ok = os.path.dirname(os.path.realpath(v)) == "/opt"
                    r = run("pkexec", "rm", "-rf", "--", os.path.realpath(v)) if ok else None
                else:
                    r = run("gio", "trash", "--", v) if os.path.lexists(v) else None
                if r is not None and r.returncode != 0:
                    errors.append(f"{v}: {(r.stderr or r.stdout).strip()[-400:]}")
            GLib.idle_add(done, errors)

        def done(errors):
            self.set_sensitive(True)
            if errors:
                self.ask("Có lỗi", "\n".join(errors), Gtk.ButtonsType.CLOSE)
            else:
                self.ask("Xong", "File trong thùng rác vẫn chiếm ổ đĩa cho tới khi bạn đổ thùng rác.",
                         Gtk.ButtonsType.CLOSE)
            self.reload()
        threading.Thread(target=work, daemon=True).start()

if __name__ == "__main__":
    w = Win()
    w.connect("destroy", Gtk.main_quit)
    w.show_all()
    Gtk.main()
