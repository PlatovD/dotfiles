#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES=(fish tmux bin htop mc kitty profile)
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
WITH_PKGS=0
WITH_DEV=0
WITH_FISHER=0

usage() {
    cat <<'EOF'
Использование: ./install.sh [флаг ...]

  (без флагов)  разложить симлинки
  --packages    установить базовые пакеты
  --dev         установить dev-пакеты
  --fisher      восстановить плагины fish
  --dry-run     показать действия без изменений
  -h, --help    справка
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run)  DRY_RUN=1 ;;
        --packages) WITH_PKGS=1 ;;
        --dev)      WITH_DEV=1 ;;
        --fisher)   WITH_FISHER=1 ;;
        -h|--help)  usage; exit 0 ;;
        *)          printf 'Неизвестный флаг: %s\n\n' "$arg" >&2; usage >&2; exit 2 ;;
    esac
done

log()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m xx\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

detect_pm() {
    local pm
    for pm in apt-get pacman dnf brew; do
        if command -v "$pm" >/dev/null 2>&1; then printf '%s' "$pm"; return 0; fi
    done
    printf 'none'
}

install_pkgs() {
    [ "$#" -gt 0 ] || return 0
    case "$(detect_pm)" in
        apt-get) run sudo apt-get update -qq; run sudo apt-get install -y "$@" ;;
        pacman)  run sudo pacman -S --needed --noconfirm "$@" ;;
        dnf)     run sudo dnf install -y "$@" ;;
        brew)    run brew install "$@" ;;
        none)    warn "пакетный менеджер не найден: $*" ;;
    esac
}

read_list() { grep -vE '^[[:space:]]*(#|$)' "$DOTFILES_DIR/packages/$1" || true; }

install_list() {
    local file="$1" pkgs=()
    [ -f "$DOTFILES_DIR/packages/$file" ] || die "нет packages/$file"
    mapfile -t pkgs < <(read_list "$file")
    if [ "${#pkgs[@]}" -eq 0 ]; then return 0; fi
    log "Пакеты из packages/$file (${#pkgs[@]})"
    install_pkgs "${pkgs[@]}"
}

ensure_stow() {
    if command -v stow >/dev/null 2>&1; then
        log "Stow: $(stow --version | head -1)"
        return 0
    fi
    log "Устанавливаю Stow"
    install_pkgs stow
    command -v stow >/dev/null 2>&1 || die "Stow не установился"
}

is_ours() { [ -L "$1" ] && [ "$(readlink -f "$1")" = "$(readlink -f "$2")" ]; }

backup_move() {
    local rel="$1"
    mkdir -p "$(dirname "$BACKUP_DIR$rel")"
    run mv "$HOME$rel" "$BACKUP_DIR$rel"
    warn "~$rel -> $BACKUP_DIR$rel"
}

backup_one() {
    local src="$1" rel="$2"
    local target="$HOME$rel" f name
    if [ -L "$target" ]; then
        is_ours "$target" "$src" || backup_move "$rel"
        return 0
    fi
    if [ -d "$src" ] && [ -d "$target" ]; then
        for f in "$src"/* "$src"/.[!.]*; do
            [ -e "$f" ] || continue
            name="${f##*/}"
            backup_one "$f" "$rel/$name"
        done
        return 0
    fi
    if [ -e "$target" ]; then backup_move "$rel"; fi
    return 0
}

prepare() {
    local pkg f prefix
    if [ -e "$HOME/.config/fish" ] && [ ! -L "$HOME/.config/fish" ]; then
        backup_move "/.config/fish"
    fi
    for pkg in "${PACKAGES[@]}"; do
        [ -d "$DOTFILES_DIR/$pkg" ] || continue
        prefix="$DOTFILES_DIR/$pkg/"
        for f in "$prefix"* "$prefix".[!.]*; do
            [ -e "$f" ] || continue
            backup_one "$f" "/${f#"$prefix"}"
        done
    done
    run mkdir -p "$HOME/.local/bin"
}

restore_fisher() {
    if ! command -v fish >/dev/null 2>&1; then
        warn "fish не установлен"
        return 0
    fi
    log "Плагины fish"
    run fish -c 'command -q fisher; or curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source'
    run fish -c 'fisher update'
}

main() {
    [ -d "$DOTFILES_DIR/fish" ] || die "не репозиторий dotfiles: $DOTFILES_DIR"
    ensure_stow
    if [ "$WITH_PKGS" -eq 1 ]; then install_list base.txt; fi
    if [ "$WITH_DEV" -eq 1 ]; then install_list dev.txt; fi
    prepare
    log "Симлинки: ${PACKAGES[*]}"
    run stow -v -d "$DOTFILES_DIR" -t "$HOME" "${PACKAGES[@]}"
    if [ "$WITH_FISHER" -eq 1 ]; then restore_fisher; fi
    log "Готово"
    if [ -d "$BACKUP_DIR" ]; then printf '    бэкап: %s\n' "$BACKUP_DIR"; fi
}

main
