# If not running interactively, don't do anything
[ -z "${PS1-}" ] && return

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# enable bash completion in interactive shells
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

# Set a fancy prompt that includes current git branch
parse_git_branch() {
    if command -v git >/dev/null 2>&1; then
        local branch
        branch=$(git branch --show-current 2>/dev/null)
        [ -n "$branch" ] && echo " ($branch)"
    fi
}

PS1="\[\033[01;32m\]\u \[\033[01;33m\]➜ \[\033[01;34m\]\w\[\033[01;33m\]\$(parse_git_branch)\[\033[00m\] \$ "

get_container_engine() {
    if [ -f /run/.containerenv ] || [ -f /.containerenv ] || grep -q "libpod\|podman" /proc/self/cgroup 2>/dev/null; then
        echo "podman"
    elif [ -f /.dockerenv ] || grep -q "docker" /proc/self/cgroup 2>/dev/null; then
        echo "docker"
    else
        echo "container"
    fi
}

alias host='echo "$(cat /etc/hostname) @ $(get_container_engine)"'
