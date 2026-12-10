set -gx DOCKER_API_VERSION "1.52"

set -l __monitors 1
if command -q xrandr
    set __monitors (xrandr --listactivemonitors 2>/dev/null | grep -c '^ *[0-9]\+:')
    test -z "$__monitors"; and set __monitors 1
end

if command -q tmux; and test -z "$TMUX"; and status is-interactive; and test "$__monitors" -le 1
    if tmux has-session -t (whoami) 2>/dev/null
        tmux attach -t (whoami)
    else
        tmux new-session -s (whoami)
    end
end
