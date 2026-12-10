# dotfiles

## Что где

| Каталог в репо | Куда разворачивается |
|---|---|
| `fish/` | `~/.config/fish` |
| `tmux/` | `~/.tmux.conf` |
| `bin/` | `~/.local/bin` |
| `htop/` | `~/.config/htop` |
| `mc/` | `~/.config/mc` |
| `kitty/` | `~/.config/kitty` |
| `profile/` | `~/.profile` |

`~/.config/fish` — симлинк на каталог: правки и `funcsave` сразу попадают в репозиторий.

## Как применить

```bash
git clone <URL репозитория> ~/dotfiles
cd ~/dotfiles
./install.sh
```

С пакетами и плагинами fish:

```bash
./install.sh --packages --dev --fisher
chsh -s "$(command -v fish)"
```

Старые конфиги переносятся в `~/.dotfiles-backup/<дата>/`.
