FROM archlinux:base-devel

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8

# 1. تنظیم Locale و بهینه‌سازی pacman و makepkg برای محیط داکر
RUN sed -i 's/#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen && \
    locale-gen && \
    sed -i 's/ debug/ !debug/g' /etc/makepkg.conf && \
    pacman -Syu --noconfirm

# 2. نصب Hyprland، استک گرافیکی Mesa/Vulkan، ابزارهای Wayland و noVNC
RUN pacman -S --noconfirm --needed \
    # کامپوزیتور و مدیریت نشست بدون systemd
    hyprland seatd polkit xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
    qt5-wayland qt6-wayland \
    # درایورهای گرافیکی متن‌باز (سخت‌افزاری + رندر نرم‌افزاری llvmpipe)
    mesa mesa-utils vulkan-icd-loader vulkan-swrast vulkan-intel vulkan-radeon \
    # استریم تصویر Wayland به مرورگر
    wayvnc novnc websockify python-numpy \
    # ابزارهای شخصی‌سازی (Ricing) برای فاز دوم
    waybar kitty rofi-wayland swww swaync \
    grim slurp wl-clipboard thunar gvfs \
    # صدا (برای جلوگیری از خطای ماژول صدای Waybar)
    pipewire wireplumber pipewire-pulse \
    # فونت‌های ضروری و Nerd Fonts برای نمایش صحیح آیکون‌ها
    ttf-jetbrains-mono-nerd ttf-font-awesome noto-fonts noto-fonts-emoji \
    # ابزارهای کاربردی ترمینال
    git curl wget unzip nano vim htop fastfetch jq socat sudo shadow && \
    # لینک کردن vnc.html به index.html برای باز شدن مستقیم صفحه با آدرس ریشه پورت
    ln -sf /usr/share/webapps/novnc/vnc.html /usr/share/webapps/novnc/index.html && \
    rm -rf /var/cache/pacman/pkg/*

# 3. ساخت کاربر غیرریشه (اجباری برای اجرای Hyprland و yay)
ARG USERNAME=archuser
ARG USER_UID=1000
ARG USER_GID=1000

RUN groupadd --gid ${USER_GID} ${USERNAME} && \
    groupadd -f seat && \
    useradd --uid ${USER_UID} --gid ${USER_GID} -G wheel,video,render,seat -m -s /bin/bash ${USERNAME} && \
    echo "%wheel ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/wheel && \
    chmod 0440 /etc/sudoers.d/wheel

# 4. نصب yay-bin از AUR برای دسترسی به پکیج‌های سفارشی
USER ${USERNAME}
WORKDIR /tmp
RUN git clone --depth=1 https://aur.archlinux.org/yay-bin.git && \
    cd yay-bin && \
    makepkg -si --noconfirm && \
    cd /tmp && rm -rf /tmp/yay-bin ~/.cache/*

# 5. آماده‌سازی مسیر کانفیگ‌ها و اسکریپت ورودی
USER root
WORKDIR /home/${USERNAME}
COPY --chmod=755 docker/entrypoint.sh /usr/local/bin/entrypoint.sh

# پورت پیش‌فرض رابط وب noVNC
EXPOSE 6080

ENV RESOLUTION=1920x1080 \
    REFRESH_RATE=60 \
    USERNAME=archuser

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
