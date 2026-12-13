#!/usr/bin/env bash

# Список зависимостей Lumen, разделённый по способу установки.

# Пакеты из официальных репозиториев Arch.
LUMEN_REPO_PACKAGES=(
    # Сборка
    cmake
    ninja
    pkgconf
    git

    # Qt: оболочка и плагины
    qt6-base
    qt6-declarative
    qt6-shadertools
    qt6-tools
    qt6-connectivity
    qt6-imageformats

    # Библиотеки, которые линкует оболочка
    libqalculate
    libpipewire
    aubio
    lm_sensors
    openssl

    # Плагин AirPods
    libpulse

    # Экран блокировки
    pam

    # Оборудование
    brightnessctl
    ddcutil
    networkmanager
    power-profiles-daemon
    bluez
    bluez-utils

    # Рабочий стол
    libnotify
    xdg-utils
    grim
    slurp
    swappy
    hyprpolkitagent

    # Шрифты
    ttf-material-symbols-variable
    ttf-rubik-vf
    ttf-cascadia-code-nerd

    # CLI: обои, схемы, скриншоты, запись
    python
    python-pillow
    dart-sass
    wl-clipboard
    gpu-screen-recorder
    dconf
    cliphist
    fuzzel

    # Скрипты Lumen
    jq
    fish
    bash
)

# Пакеты, которых нет в официальных репозиториях.
LUMEN_AUR_PACKAGES=(
    libcava
    qt6-m3shapes-git
    python-materialyoucolor
    caelestia-cli
)

# Команды, без которых оболочка не работает. Проверяются после установки.
LUMEN_REQUIRED_COMMANDS=(
    quickshell
    caelestia
    hyprctl
    wpctl
    nmcli
    bluetoothctl
    brightnessctl
    notify-send
    xdg-open
    grim
    slurp
    python3
    jq
)

# Команды для сборки: без них не соберутся ни оболочка, ни демоны плагинов.
LUMEN_BUILD_COMMANDS=(
    gcc
    g++
    make
    cmake
    ninja
    pkg-config
    git
)