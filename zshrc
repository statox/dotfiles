#~/.zshrc
# vim:fdm=marker

# DD setup {{{
# laptop-setup.sh installs in local path
export PATH="$HOME/.local/bin:$PATH"

# dogbrew shell-hooks: if you don't want this to be called, comment it out and dogbrew will honour that on subsequent updates.  See also the more dangerous `dogbrew self setup --disable-shell-hooks`.
[ -f "/opt/dogbrew/share/etc/dogbrew/init.zsh" ] && . "/opt/dogbrew/share/etc/dogbrew/init.zsh"
# BEGIN ANSIBLE MANAGED BLOCK
# Load homebrew shell variables
# Setup generated this fragment. In nested Brew, let brew decide using its original PATH.
if [[ -n ${HOMEBREW_BREW_FILE:-} && -n ${HOMEBREW_PATH:-} ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv zsh)"
elif [[ "${PATH-}:" != "/opt/homebrew/bin:/opt/homebrew/sbin:"* ]]; then
  export HOMEBREW_PREFIX="/opt/homebrew";
  export HOMEBREW_CELLAR="/opt/homebrew/Cellar";
  export HOMEBREW_REPOSITORY="/opt/homebrew";
  fpath[1,0]="/opt/homebrew/share/zsh/site-functions";
  export FPATH;
  export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}";
  [ -z "${MANPATH-}" ] || { export MANPATH="${MANPATH%"${MANPATH##*[!:]}"}"; export MANPATH=":${MANPATH#"${MANPATH%%[!:]*}"}"; };
  export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}";
fi

# Force certain more-secure behaviours from homebrew
export HOMEBREW_NO_INSECURE_REDIRECT=1
export HOMEBREW_CASK_OPTS=--require-sha
export HOMEBREW_DIR=/opt/homebrew
export HOMEBREW_BIN=/opt/homebrew/bin

# Load python shims. --no-rehash skips the shim-directory rescan that
# pyenv otherwise runs on every shell startup (a noticeable per-shell
# cost); shims are still added to PATH. Run `pyenv rehash` manually after
# installing a package that adds a new executable (e.g. a pip console
# script).
eval "$(pyenv init - --no-rehash)"

# Load ruby shims. --no-rehash for the same reason; run `rbenv rehash`
# after installing a gem that adds an executable.
eval "$(rbenv init - --no-rehash)"

# Load direnv hook
eval "$(direnv hook zsh)"

# Load git-dd completions for zsh
autoload -Uz _git_dd

# Prefer GNU binaries to Macintosh binaries.
export PATH="/opt/homebrew/opt/coreutils/libexec/gnubin:$PATH"

# Add datadog devtools binaries to the PATH
export PATH="$HOME/dd/devtools/bin:$PATH"

# Point GOPATH to our go sources
export GOPATH="$HOME/go"

# Add binaries that are go install-ed to PATH
export PATH="$GOPATH/bin:$PATH"

# Point DATADOG_ROOT to where Datadog repositories are cloned
export DATADOG_ROOT="$HOME/dd"

# store key in the login keychain instead of aws-vault managing a hidden keychain
export AWS_VAULT_KEYCHAIN_NAME=login

# tweak session times so you don't have to re-enter passwords every 5min
export AWS_SESSION_TTL=24h
export AWS_ASSUME_ROLE_TTL=1h

# Helm switch from storing objects in kubernetes configmaps to
# secrets by default, but we still use the old default.
export HELM_DRIVER=configmap

# Go 1.16+ sets GO111MODULE to off by default with the intention to
# remove it in Go 1.18, which breaks projects using the dep tool.
# https://blog.golang.org/go116-module-changes
export GO111MODULE=auto
# Configure Go to pull go.ddbuild.io packages.
export GONOSUMDB=github.com/DataDog,go.ddbuild.io
export GOPRIVATE=
export GOPROXY="https://depot-read-api-go.us1.ddbuild.io/magicmirror/magicmirror/@current/|https://depot-read-api-go.us1.ddbuild.io/magicmirror/magicmirror/@current/|https://depot-read-api-go.us1.ddbuild.io/magicmirror/testing/@current/"
# END ANSIBLE MANAGED BLOCK
# }}}


# Python alias {{{
    # Hacky hack: By default on Ubuntu `python` is not available but `python3` is.
    # The `python` command is needed by git-prompt plugin
    # TODO find a way to fix that properly
    # Note: This alias is here since September 2022. It's probably not worth fixing in the end
    alias python='python3'
# }}}
# Plugins {{{
    plugins=(bgnotify colored-man-pages docker docker-compose extract git-prompt npm nvm z)
    # Don't let oh-my-zsh plugins install their aliases
    zstyle ':omz:plugins:*' aliases no
    zstyle ':omz:plugins:z' aliases yes
# }}}
# NVM {{{
# We use the oh-my-zsh nvm plugin to load nvm so this configuration must happen before sourcing oh-my-zsh

# Using lazy loading to considerably reduce zsh startup time
zstyle ':omz:plugins:nvm' lazy yes
# list of commands which trigger loading nvm. Nvim is here because some LSP servers need node in the path
zstyle ':omz:plugins:nvm' lazy-cmd git nvim terraform uv
# }}}
# Miscelanious zsh configuration {{{
    # perform cd when something which is not a command is entered
    setopt autocd
    # beep on error in zle
    setopt beep
    # report the status of background jobs immediately
    setopt notify
    # sanity check for 'rm *'
    setopt rm_star_wait
    # allows Bash style comments on command line
    setopt interactivecomments
    # spelling corrector
    setopt correct_all

    setopt extendedglob nomatch
# }}}
# Vim like keybinding {{{
    # Use Vi-like keybinding
    set -o vi

    # Use beam shape cursor on startup.
    echo -ne '\e[5 q'

    # Fix cursor shape when starting a command {{{
        _fix_cursor() {
           echo -ne '\e[5 q'
        }
        precmd_functions+=(_fix_cursor)
    # }}}
# }}}
# Variables definitions {{{
    # set vim as default editor
    export VISUAL=vim
    export EDITOR=$VISUAL

    # User configuration
    export PATH="/usr/local/bin:/usr/bin:/bin:/usr/local/games:/usr/games:$PATH"
    export MANPATH="/usr/local/man:$MANPATH"

    # local bin
    export PATH="$HOME/.bin:$PATH"
    export PATH="$HOME/.local/bin:$PATH"

    # yarn
    export PATH="$HOME/.yarn/bin:$HOME/.config/yarn/global/node_modules/.bin:$PATH"

    # snaps
    export PATH="$PATH:/snap/bin/"

    # Path to oh-my-zsh installation.
    export ZSH=~/.oh-my-zsh
# }}}
# Completion {{{
    # enable completion
    autoload -Uz compinit && compinit
    zmodload zsh/complist

    # added by zsh auto install
    zstyle :compinstall filename "$HOME/.zshrc"

    # allow autocomplet on zshrc aliases and selection of suggestions
    zstyle ':completion:*' menu select
    # setopt completealiases

    # pick item but stay in the menu
    bindkey -M menuselect "+" accept-and-menu-complete

    # Avoid polluting home with .zcompdump* files
    # https://stackoverflow.com/a/71271754/4194289
    export ZSH_COMPDUMP=$ZSH/cache/.zcompdump-$HOST

    # command auto-correction.
    ENABLE_CORRECTION="true"

    # display red dots whilst waiting for completion.
    COMPLETION_WAITING_DOTS="true"

    # That's weird but it allows aliases like 'gco' to get proper completion
    setopt no_complete_aliases

    # File generated with npm completion > ~/.npm_completion.sh
    [ -f ~/.npm_completion.sh ] && source ~/.npm_completion.sh
# }}}
# History {{{
    # append entries in history files instead of deleting the existing file
    setopt inc_append_history
    # append timestamp to history
    setopt extended_history
    # don't put duplicate lines in the history.
    setopt hist_ignore_dups
    # don't put lines beginning with space character
    setopt hist_ignore_space
    # beep when trying to acces an unexisting entry in history
    setopt hist_beep

    #command execution timestamp shown in the history command output.
    # The optional three formats: "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
    HIST_STAMPS="%d/%m/%y %T"

    # for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
    HISTSIZE=100000
    HISTFILESIZE=200000

    # Lines configured by zsh-newuser-install
    HISTFILE=~/.histfile
    SAVEHIST=100000
# }}}
# Key binding {{{
    bindkey -v

    # Arrows for reverse search
    bindkey '^[[A' up-line-or-search
    bindkey '^[[B' down-line-or-search

    bindkey '^a' beginning-of-line
    bindkey '^e' end-of-line
# }}}
# Sourcing oh my zsh {{{
    source $ZSH/oh-my-zsh.sh
# }}}
# Aliases {{{
    if [ -f ~/.bash_aliases ]; then
        . ~/.bash_aliases
    fi
# }}}
# Fancy prompt {{{
    autoload -U promptinit
    autoload -U colors && colors
    promptinit

# One can use the shell command spectrum_ls to know which color to
# use in the variable $FG

# Customize git-prompt colors
export ZSH_THEME_GIT_PROMPT_BRANCH="%{$fg_bold[yellow]%}"

# Don't try to indent these lines, it messes up the prompt
PROMPT="\
%{$FG[025]%}%n\
%{$reset_color%}@\
%{$FG[100]%}%m\
%{$reset_color%} "

# the plugin git-prompt already set the first part of RPROMPT
RPROMPT=$RPROMPT"\
%{$FG[202]%}%3~\
%{$reset_color%}"
# }}}
# FZF configuration {{{
    # This config works with fzf 0.60+, on Ubuntu that requires installing the binary instead of using the apt repo version
    # Set FZF to use ag if it is installed
    command -v ag >/dev/null 2>&1 && export FZF_DEFAULT_COMMAND='ag --nocolor -f --hidden --ignore .git -g ""'
    export FZF_DEFAULT_OPTS='--height 90% --border none --no-separator'
    # Setup the keybinding for ctrl-r, ctrl-t, etc
    source <(fzf --zsh)
# }}}
# Claude Conde Devcontainer setup {{{
    # See https://github.com/statox/claude-devcontainer
    # export CLAUDE_DEVCONTAINER_HOME="$HOME/.claude_devcontainer"
    # source "$CLAUDE_DEVCONTAINER_HOME/shell-init.sh"
# }}}
# Mise-en-place setup {{{
if command -v mise >/dev/null 2>&1; then
    eval "$(mise activate zsh)"
fi
# }}}

# Wezterm workspace domains completion {{{
    # Complete `wezterm connect ws:<tab>` with the Datadog workspace domains
    # defined in config/wezterm/datadog.lua (from the `Host workspace-<name>`
    # aliases written by the workspaces CLI). Must come after oh-my-zsh, whose
    # compinit would reset this compdef.
    _wezterm_with_workspaces() {
        if [[ $words[2] == connect && $PREFIX != -* ]] && (( CURRENT == 3 )); then
            local -a domains
            domains=(${(f)"$(sed -n 's/^Host workspace-\([^ ]*\).*/ws:\1/p' ~/.ssh/workspaces/*.config(N) /dev/null)"})
            compadd -X 'workspace domains' -a domains && return
        fi
        _wezterm "$@"
    }
    compdef _wezterm_with_workspaces wezterm
# }}}
#
export MOCHA_COLORS=true
