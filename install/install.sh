#!/usr/bin/env bash

set -euo pipefail

ROOT=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)
. "$ROOT/install/lib/common.sh"
. "$ROOT/install/lib/packages.sh"

HYPR_DIR="$LUMEN_CONFIG_HOME/hypr"
HYPRLAND_LUA="$HYPR_DIR/hyprland.lua"
HYPRLAND_CONF="$HYPR_DIR/hyprland.conf"
AUTOSTART="$HYPR_DIR/autostart.lua"
BINDINGS="$HYPR_DIR/bindings.lua"

INSTALL_DIR="${LUMEN_INSTALL_DIR:-/etc/xdg/quickshell/lumen}"
GUARD_UNIT="$LUMEN_CONFIG_HOME/systemd/user/lumen-guard.service"
SLEEP_LOCK_UNIT="omarchy-sleep-lock.service"
OWE_UNIT="owe.service"

MODE="install"
LOCAL=0
SKIP_PACKAGES=0
SKIP_START=0

usage() {
    cat <<'EOF'
lumen installer

  install.sh install [--local] [--no-packages] [--no-start] [--dry-run]
  install.sh upgrade [--no-start] [--dry-run]
  install.sh uninstall [--dry-run]
  install.sh status

  --local        run the shell straight from this checkout
  --no-packages  do not install missing system packages
  --no-start     configure everything but leave the running shell alone
  --dry-run      print every change without touching the system
EOF
}

while (($#)); do
    case "$1" in
        install|upgrade|uninstall|status) MODE=$1 ;;
        --local) LOCAL=1 ;;
        --no-packages) SKIP_PACKAGES=1 ;;
        --no-start) SKIP_START=1 ;;
        --dry-run) LUMEN_DRY_RUN=1 ;;
        -h|--help) usage; exit 0 ;;
        *) lumen_die "unknown argument: $1" ;;
    esac
    shift
done

platform_name() {
    if [[ -d /usr/share/omarchy ]]; then
        printf 'omarchy'
    elif [[ -f /etc/arch-release ]]; then
        printf 'arch'
    else
        printf 'other'
    fi
}

missing_packages() {
    local pkg missing=()
    for pkg in "$@"; do
        pacman -Qq "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
    done
    if (( ${#missing[@]} )); then
        printf '%s\n' "${missing[@]}"
    fi
    return 0
}

aur_helper() {
    command -v paru 2>/dev/null || command -v yay 2>/dev/null || true
}

install_repo_packages() {
    local missing
    missing=$(missing_packages "$@")
    [[ -n $missing ]] || return 0

    lumen_step "Ставлю пакеты из репозиториев"
    lumen_log "$missing"
    # shellcheck disable=SC2086
    lumen_run sudo pacman -S --needed --noconfirm $missing
}

install_build_tools() {
    local missing=() cmd
    for cmd in "${LUMEN_BUILD_COMMANDS[@]}"; do
        command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
    done
    (( ${#missing[@]} )) || return 0

    lumen_step "Ставлю инструменты сборки"
    lumen_log "не хватает: ${missing[*]}"
    lumen_run sudo pacman -S --needed --noconfirm base-devel
}

install_aur_packages() {
    local missing
    missing=$(missing_packages "$@")
    [[ -n $missing ]] || return 0

    local helper
    helper=$(aur_helper)

    if [[ -n $helper ]]; then
        lumen_step "Ставлю пакеты из AUR через $(basename "$helper")"
        lumen_log "$missing"
        # shellcheck disable=SC2086
        if lumen_run "$helper" -S --needed --noconfirm $missing; then
            return 0
        fi
        lumen_warn "AUR-хелпер не справился, пробую собрать вручную"
    fi

    lumen_step "Собираю пакеты из AUR вручную"
    local tmp pkg
    tmp=$(mktemp -d)
    for pkg in $missing; do
        lumen_log "собираю $pkg"
        if ((LUMEN_DRY_RUN)); then
            lumen_log "[dry] git clone https://aur.archlinux.org/$pkg.git"
            continue
        fi

        if ! git clone --depth 1 "https://aur.archlinux.org/$pkg.git" "$tmp/$pkg" >/dev/null 2>&1; then
            lumen_warn "не удалось скачать $pkg"
            rm -rf "$tmp"
            return 1
        fi

        if ! (cd "$tmp/$pkg" && makepkg -si --noconfirm >/dev/null 2>&1); then
            lumen_warn "не удалось собрать $pkg"
            rm -rf "$tmp"
            return 1
        fi
    done
    rm -rf "$tmp"
    return 0
}

install_quickshell() {
    if quickshell --version >/dev/null 2>&1; then
        lumen_log "quickshell уже установлен"
        return 0
    fi

    lumen_step "Ставлю quickshell"
    if lumen_run sudo pacman -S --needed --noconfirm quickshell; then
        return 0
    fi

    lumen_warn "quickshell нет в репозиториях, пробую AUR"
    install_aur_packages quickshell-git || lumen_die "не удалось поставить quickshell"
}

verify_dependencies() {
    local missing=() cmd
    for cmd in "${LUMEN_REQUIRED_COMMANDS[@]}"; do
        command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
    done

    if (( ${#missing[@]} == 0 )); then
        lumen_log "все зависимости на месте"
        return 0
    fi

    lumen_warn "не хватает команд: ${missing[*]}"
    return 1
}

install_packages() {
    install_build_tools
    install_repo_packages "${LUMEN_REPO_PACKAGES[@]}"
    install_quickshell
    install_aur_packages "${LUMEN_AUR_PACKAGES[@]}"
}

install_shell_files() {
    lumen_step "Устанавливаю файлы оболочки"

    if ((LOCAL)); then
        local target="$LUMEN_CONFIG_HOME/quickshell/lumen"
        lumen_ensure_dir "$LUMEN_CONFIG_HOME/quickshell"
        lumen_run rm -rf "$target"
        lumen_run ln -sfn "$ROOT" "$target"
        lumen_log "режим разработки: $target -> $ROOT"
        return 0
    fi

    lumen_run sudo install -d "$INSTALL_DIR"
    for dir in assets cli components core modules plugins services utils; do
        lumen_run sudo rm -rf "$INSTALL_DIR/$dir"
        lumen_run sudo cp -a "$ROOT/$dir" "$INSTALL_DIR/$dir"
    done
    lumen_run sudo install -m644 "$ROOT/shell.qml" "$INSTALL_DIR/shell.qml"
    lumen_run sudo install -m644 "$ROOT/VERSION" "$INSTALL_DIR/VERSION"
    lumen_run sudo install -m644 "$ROOT/LICENSE" "$INSTALL_DIR/LICENSE"
}

install_scripts() {
    lumen_step "Устанавливаю команды"
    lumen_ensure_dir "$LUMEN_BIN_DIR"

    local file
    for file in lumen lumen-plugin lumen-plugin-setup lumen-update lumen-launcher lumen-session lumen-toggle lumen-guard; do
        # Через временный файл и rename: подмена на месте обнулила бы
        # скрипт, который прямо сейчас выполняется (апдейтер зовёт установщик).
        lumen_run install -m755 "$ROOT/install/bin/$file" "$LUMEN_BIN_DIR/.$file.new"
        lumen_run mv -f "$LUMEN_BIN_DIR/.$file.new" "$LUMEN_BIN_DIR/$file"
    done

    lumen_ensure_dir "$HOME/.local/lib/lumen"
    for file in common.sh shells.sh; do
        lumen_run install -m644 "$ROOT/install/lib/$file" "$HOME/.local/lib/lumen/.$file.new"
        lumen_run mv -f "$HOME/.local/lib/lumen/.$file.new" "$HOME/.local/lib/lumen/$file"
    done

    lumen_ensure_dir "$LUMEN_STATE_DIR"
    printf '%s\n' "$ROOT" > "$LUMEN_STATE_DIR/source"
    if [[ ! -f $LUMEN_MODE_FILE ]]; then
        printf 'lumen\n' > "$LUMEN_MODE_FILE"
    fi

    lumen_ensure_dir "$LUMEN_CONFIG_HOME/systemd/user"
    lumen_run install -m644 "$ROOT/install/units/lumen-guard.service" "$GUARD_UNIT"
}

configure_omarchy() {
    lumen_step "Настраиваю Omarchy"

    if [[ -f $HYPRLAND_LUA ]]; then
        lumen_backup_once "$HYPRLAND_LUA" >/dev/null || true
        lumen_write_block "$HYPRLAND_LUA" "autostart" 'package.loaded["default.hypr.autostart"] = true'
        lumen_log "штатный автозапуск оболочки Omarchy отключён"
    fi

    local default_autostart="/usr/share/omarchy/default/hypr/autostart.lua"
    if [[ -f $default_autostart && -f $AUTOSTART ]]; then
        lumen_backup_once "$AUTOSTART" >/dev/null || true

        local user="$HYPR_DIR/autostart.user.lua"
        [[ -f $user ]] || lumen_run cp -a "$AUTOSTART" "$user"

        local generated
        generated=$(mktemp)
        sed 's#^\([[:space:]]*\)hl\.exec_cmd("omarchy-launch-shell")[[:space:]]*$#\1hl.exec_cmd("'"$LUMEN_BIN_DIR"'/lumen-session")#' \
            "$default_autostart" > "$generated"

        {
            printf '%s\n' "-- >>> $LUMEN_MARKER: session"
            printf '%s\n' "-- Собрано из стандартного autostart.lua Omarchy, запуск оболочки"
            printf '%s\n' "-- заменён на lumen-session. Свои строки держите в autostart.user.lua."
            cat "$generated"
            printf '%s\n' "dofile(os.getenv(\"HOME\") .. \"/.config/hypr/autostart.user.lua\")"
            printf '%s\n' "-- <<< $LUMEN_MARKER: session"
        } > "$generated.out"

        lumen_run install -Dm644 "$generated.out" "$AUTOSTART"
        rm -f "$generated" "$generated.out"
        lumen_log "autostart запускает lumen-session"
    fi

    if [[ -f $BINDINGS ]]; then
        lumen_backup_once "$BINDINGS" >/dev/null || true
        lumen_write_block "$BINDINGS" "session" \
            "o.bind(\"SUPER + backslash\", \"Переключить оболочку\", \"$LUMEN_BIN_DIR/lumen-toggle\")
hl.unbind(\"SUPER + SPACE\")
o.bind(\"SUPER + SPACE\", \"Лаунчер\", \"$LUMEN_BIN_DIR/lumen-launcher\")"
        lumen_log "бинды Super+\\ и Super+Space добавлены"
    fi

    lumen_run systemctl --user disable --now "$SLEEP_LOCK_UNIT" >/dev/null 2>&1 || true
    lumen_run systemctl --user disable --now "$OWE_UNIT" >/dev/null 2>&1 || true
    lumen_log "блокировка сна и движок обоев Omarchy отключены"

    if ! pgrep -f hyprpolkitagent >/dev/null 2>&1; then
        lumen_run systemctl --user enable --now hyprpolkitagent.service >/dev/null 2>&1 || true
    fi
}

configure_arch() {
    lumen_step "Настраиваю Hyprland"

    if [[ -f $HYPRLAND_CONF ]]; then
        lumen_backup_once "$HYPRLAND_CONF" >/dev/null || true
        lumen_write_block "$HYPRLAND_CONF" "session" \
            "exec-once = $LUMEN_BIN_DIR/lumen-session
bind = SUPER, backslash, exec, $LUMEN_BIN_DIR/lumen-toggle"
        lumen_log "autostart и бинд Super+\\ добавлены в hyprland.conf"
    elif [[ -f $HYPRLAND_LUA ]]; then
        lumen_backup_once "$HYPRLAND_LUA" >/dev/null || true
        lumen_write_block "$HYPRLAND_LUA" "session" \
            "o.bind(\"SUPER + backslash\", \"Переключить оболочку\", \"$LUMEN_BIN_DIR/lumen-toggle\")
hl.unbind(\"SUPER + SPACE\")
o.bind(\"SUPER + SPACE\", \"Лаунчер\", \"$LUMEN_BIN_DIR/lumen-launcher\")
hl.exec_once(\"$LUMEN_BIN_DIR/lumen-session\")"
        lumen_log "autostart и бинд Super+\\ добавлены в hyprland.lua"
    else
        lumen_warn "конфиг Hyprland не найден, автозапуск придётся добавить вручную"
    fi

    if ! pgrep -f 'hyprpolkitagent|polkit-gnome|polkit-kde' >/dev/null 2>&1; then
        lumen_warn "агент polkit не запущен, запросы пароля не появятся"
    fi
}

configure_hyprland_look() {
    lumen_step "Настраиваю вид Hyprland"

    if [[ -f $HYPRLAND_LUA ]]; then
        lumen_run hyprctl eval 'hl.config({ general = { border_size = 0, gaps_in = 0, gaps_out = 0 }, decoration = { rounding = 25 } }); hl.animation({ leaf = "workspaces", enabled = true, speed = 8, bezier = "default", style = "slidevert" }); hl.layer_rule({ match = { namespace = "lumen-drawers" }, blur = true })' || true
    else
        lumen_run hyprctl keyword general:gaps_in 0 || true
        lumen_run hyprctl keyword general:gaps_out 0 || true
        lumen_run hyprctl keyword general:border_size 0 || true
        lumen_run hyprctl keyword decoration:rounding 25 || true
        lumen_run hyprctl keyword animation "workspaces,1,8,default,slidevert" || true
        lumen_run hyprctl keyword layerrule "blur, match:namespace lumen-drawers" || true
    fi

    lumen_log "скругления 25 отступы 0 рамка 0 столы вертикально размытие включено"
}

install_wallpapers() {
    local source="$ROOT/wallpapers"
    local target="${LUMEN_WALLPAPERS_DIR:-$HOME/Pictures/Wallpapers}"

    [[ -d $source ]] || return 0

    lumen_step "Ставлю обои"
    lumen_ensure_dir "$target"

    local count=0 file
    for file in "$source"/*; do
        [[ -f $file ]] || continue
        # Не перезаписываем то, что пользователь уже положил сам.
        [[ -e $target/$(basename "$file") ]] && continue
        lumen_run cp -a "$file" "$target/"
        count=$((count + 1))
    done

    lumen_log "добавлено обоев: $count, каталог: $target"
}

setup_builtin_plugins() {
    lumen_step "Настраиваю встроенные плагины"

    local plugin_dir="$LUMEN_CONFIG_HOME/quickshell/lumen/plugins/system"
    [[ -d $plugin_dir ]] || return 0

    local manifest id
    while IFS= read -r manifest; do
        [[ -n $manifest ]] || continue
        id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("id",""))' "$manifest" 2>/dev/null)
        [[ -n $id ]] || continue

        if ((LUMEN_DRY_RUN)); then
            lumen_log "[dry] lumen plugin setup $id"
            continue
        fi

        lumen_log "настраиваю $id"
        "$LUMEN_BIN_DIR/lumen-plugin" setup "$id" || lumen_warn "плагин $id не настроен, включите вручную в настройках"
    done < <(find "$plugin_dir" -mindepth 2 -maxdepth 3 -name manifest.json -type f 2>/dev/null)
}

enable_guard() {
    lumen_step "Включаю супервизор оболочки"
    lumen_run systemctl --user daemon-reload
    lumen_run systemctl --user enable --now lumen-guard.service
}

start_shell() {
    lumen_step "Запускаю Lumen"
    lumen_run "$LUMEN_BIN_DIR/lumen-session" lumen
}

do_install() {
    local platform
    platform=$(platform_name)

    printf 'Lumen installer\n'
    lumen_log "платформа: $platform"

    if ((!SKIP_PACKAGES)) && [[ $platform != other ]]; then
        install_packages || lumen_warn "часть зависимостей не установилась"
    fi

    install_shell_files
    install_scripts

    case "$platform" in
        omarchy) configure_omarchy ;;
        arch) configure_arch ;;
        *) lumen_warn "неизвестный дистрибутив, настраиваю как обычный Hyprland"; configure_arch ;;
    esac

    configure_hyprland_look
    install_wallpapers
    setup_builtin_plugins

    verify_dependencies || lumen_warn "оболочка может работать неполноценно"

    if ((SKIP_START)); then
        lumen_log "конфигурация готова, запуск пропущен"
        return 0
    fi

    enable_guard
    start_shell

    lumen_step "Готово"
    lumen_log "Super+\\ переключает оболочки"
    lumen_log "конфиг: $LUMEN_CONFIG_HOME/lumen"
    lumen_log "раскладка виджетов: $LUMEN_CONFIG_HOME/lumen/layout.json"
}

do_upgrade() {
    # Живую оболочку останавливаем до замены файлов: она читает их из
    # каталога установки, и удаление на ходу её роняет.
    if ((!SKIP_START)) && ((!LOCAL)); then
        lumen_step "Останавливаю оболочку"
        lumen_run pkill -f "quickshell -c lumen" >/dev/null 2>&1 || true
        sleep 1
    fi

    lumen_step "Обновляю файлы оболочки"
    install_shell_files
    install_scripts
    install_wallpapers
    setup_builtin_plugins
    verify_dependencies || lumen_warn "оболочка может работать неполноценно"

    if ((SKIP_START)); then
        lumen_log "файлы обновлены, перезапуск пропущен"
        return 0
    fi

    lumen_step "Перезапускаю оболочку"
    lumen_run "$LUMEN_BIN_DIR/lumen" shell --restart >/dev/null 2>&1 || lumen_warn "оболочка не перезапустилась"
}

do_uninstall() {
    lumen_step "Отключаю супервизор"
    lumen_run systemctl --user disable --now lumen-guard.service >/dev/null 2>&1 || true
    lumen_run rm -f "$GUARD_UNIT"

    lumen_step "Убираю правки конфигов"
    lumen_remove_block "$HYPRLAND_LUA" "autostart"
    lumen_remove_block "$HYPRLAND_LUA" "session"
    lumen_remove_block "$HYPRLAND_CONF" "session"
    lumen_remove_block "$AUTOSTART" "session"
    lumen_remove_block "$BINDINGS" "session"

    lumen_step "Возвращаю службы Omarchy"
    lumen_run systemctl --user enable --now "$SLEEP_LOCK_UNIT" >/dev/null 2>&1 || true
    lumen_run systemctl --user enable --now "$OWE_UNIT" >/dev/null 2>&1 || true

    lumen_step "Убираю файлы"
    lumen_run rm -f "$LUMEN_BIN_DIR/lumen" "$LUMEN_BIN_DIR/lumen-plugin" "$LUMEN_BIN_DIR/lumen-plugin-setup" "$LUMEN_BIN_DIR/lumen-update" "$LUMEN_BIN_DIR/lumen-launcher" "$LUMEN_BIN_DIR/lumen-session" "$LUMEN_BIN_DIR/lumen-toggle" "$LUMEN_BIN_DIR/lumen-guard"
    lumen_run rm -rf "$LUMEN_CONFIG_HOME/quickshell/lumen"

    lumen_step "Возвращаю оболочку Omarchy"
    if [[ -d /usr/share/omarchy ]]; then
        lumen_run "$LUMEN_BIN_DIR/lumen-session" omarchy >/dev/null 2>&1 || true
        lumen_run /usr/share/omarchy/bin/omarchy-launch-shell >/dev/null 2>&1 || true
    fi

    lumen_log "готово"
}

do_status() {
    local guard
    guard=$(systemctl --user is-active lumen-guard.service 2>/dev/null || true)

    printf 'платформа:      %s\n' "$(platform_name)"
    printf 'режим:          %s\n' "$(cat "$LUMEN_MODE_FILE" 2>/dev/null || printf 'lumen')"
    printf 'супервизор:     %s\n' "${guard:-нет}"
    printf 'оболочки:       %s\n' "$(quickshell list -a -j 2>/dev/null | grep -o '"config_path": *"[^"]*"' | cut -d'"' -f4 | tr '\n' ' ')"
    printf 'конфиг:         %s\n' "$LUMEN_CONFIG_HOME/lumen"
}

case "$MODE" in
    install) do_install ;;
    upgrade) do_upgrade ;;
    uninstall) do_uninstall ;;
    status) do_status ;;
esac
