# Arch Linux + Hyprland Desktop in Browser (Docker)

اجرای کامل دسکتاپ **Arch Linux** به همراه کامپوزیتور مدرن **Hyprland** (Wayland/Aquamarine) و شخصی‌سازی **Catppuccin Mocha** داخل کانتینر داکر با قابلیت کنترل کامل از طریق مرورگر وب (**noVNC** + **wayvnc**).

## ویژگی‌ها
- **معماری بومی Wayland:** اجرای Hyprland بدون نیاز به `systemd` با استفاده از `seatd` و نمایشگر مجازی `HEADLESS-1`.
- **طراحی چشم‌نواز (Catppuccin Mocha Rice):** شامل **Waybar** شیشه‌ای، **Kitty**، **Rofi-Wayland**، **SwayNC**، والپیپر پویای **swww** و افکت **Kawase Blur**.
- **پشتیبانی از سه سیستم‌عامل:** اسکریپت‌های آماده برای **Linux** (اجرای مستقیم با GPU یا `vkms`)، **macOS** (از طریق Lima) و **Windows** (از طریق Multipass).
- **تغییر زنده تنظیمات (Live Hot-Reload):** پوشه `dotfiles/` به‌صورت مستقیم به کانتینر متصل است و تغییرات ظاهری بلافاصله اعمال می‌شوند.
- **دسترسی کامل به مخازن:** دارای کاربر غیرریشه (`archuser`) به همراه `pacman` و `yay` (AUR).

---

## ساختار پروژه

```text
arch-hyprland-web/
├── Dockerfile                  # ایمیج آرچ لینوکس + Hyprland + wayvnc + noVNC
├── docker/
│   └── entrypoint.sh           # مدیریت مجوز /dev/dri، seatd و استریم وب
├── dotfiles/                   # کانفیگ‌های ظاهری (مشترک برای هر ۳ سیستم‌عامل)
│   ├── hypr/                   # تنظیمات Hyprland، انیمیشن‌ها، Blur و شورت‌کات‌ها
│   ├── waybar/                 # نوار وضعیت شناور
│   ├── kitty/                  # ترمینال شفاف با فونت JetBrainsMono Nerd
│   ├── rofi/                   # منوی لانچر برنامه‌ها
│   ├── swaync/                 # مرکز اعلان‌ها
│   └── wallpapers/             # والپیپرهای دسکتاپ
└── platforms/
    ├── linux/                  # اجرای مستقیم روی دسکتاپ یا سرور لینوکس
    ├── macos/                  # اجرا روی مک (Apple Silicon & Intel) با Lima
    └── windows/                # اجرا روی ویندوز با Multipass
