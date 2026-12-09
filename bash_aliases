# ~/.bash_aliases
# vim:ft=bash fdm=marker

# Local aliases {{{
# Aliases used only in this machine (not synched with git)
if [ -f ~/.bash_aliases_local ]; then
    . ~/.bash_aliases_local
fi
# }}}
# ls {{{
alias la='ls -ACF'
alias ldot='ls -d .*'
alias ll='ls -AlFh'
# }}}
# git {{{
alias g='git'
alias gs='git status -s'
alias gss='git status'
alias gd='improvedGitDiff'
alias gfu='improvedGitFixup'
alias gdc='improvedGitDiff --cached'
alias ga='git add'
alias gp='git push'
alias gc='git commit'
alias gl='git pull --rebase'
alias glg='git log'
alias glgs='git log --show-signature'
alias glgp='git log -p'
alias glgn='git log --name-only'
alias gco='git checkout'
alias glgme='git log --author "$(git config user.name)"'
alias glgpme='git log -p --author "$(git config user.name)"'
alias gcoi='git checkout $(git branch | fzf)'
alias glgi='fzf-show-commits'
alias glgd='fzf-search-diff'

# Taken from fshow - git commit browser on https://github.com/junegunn/fzf/wiki/examples#git
fzf-show-commits() {
  git log --graph --color=always \
      --format="%C(auto)%h%d %s %C(black)%C(bold)%cr" "$@" |
  fzf --ansi --no-sort --reverse --tiebreak=index --bind=ctrl-s:toggle-sort \
      --bind "ctrl-m:execute:
                (grep -o '[a-f0-9]\{7\}' | head -1 |
                xargs -I % sh -c 'git show --color=always % | less -R') << 'FZF-EOF'
                {}
FZF-EOF"
}

# Search for commits containing a diff matching a query string in fzf
fzf-search-diff() {
    local fmt='%C(auto)%h%d %s %C(yellow)%C(bold)%cr'
    local git_log="git log --color=always --format=\"$fmt\""

    # Build the sh -c script using a placeholder for the git log command.
    # Expanding $reload_script inside a double-quoted string later lets us wrap
    # it in single quotes (for sh -c '...')
    # Here "$1" is the query typed in fzf and passed as {q} in change:reload:sh
    # if the query is not defined we default to a simple git log command
    local reload_script='[ -n "$1" ] && GIT_LOG -G "$1" || GIT_LOG'
    reload_script="${reload_script//GIT_LOG/$git_log}"

    # The command in $() extracts the commit hash from the selected line
    # $'...' lets us use \' for literal single quotes and \\{ for literal \{
    # The \{7\} form is required: fzf would expand {7} as its 7th-field placeholder
    local preview=$'git show --color=always $(echo {} | grep -o \'[a-f0-9]\\{7\\}\' | head -1)'
    local bind_scroll='ctrl-j:preview-down,ctrl-k:preview-up'

    fzf < /dev/null \
        --ansi --no-sort --reverse --tiebreak=index \
        --disabled \
        --bind "start:reload:$git_log" \
        --bind "change:reload:sh -c '$reload_script' -- {q}" \
        --preview "$preview" \
        --preview-window top,80%,wrap \
        --bind "$bind_scroll" \
        --bind "ctrl-m:execute:
                  (grep -o '[a-f0-9]\{7\}' | head -1 |
                  xargs -I % sh -c 'git show --color=always % | less -R') << 'FZF-EOF'
                  {}
FZF-EOF"
}

improvedGitDiff() {
    local cached=false
    # If a single -c/--cached argument is passed, set cached mode
    if [ "$#" -eq 1 ] && { [ "$1" = "-c" ] || [ "$1" = "--cached" ]; }; then
        cached=true
    # If any other argument(s) are passed behave like git diff
    elif [ "$#" -gt 0 ]; then
        git diff "$@"
        return 0
    fi

    local cached_flag=""
    $cached && cached_flag="--cached"

    # Open fzf with currently modified files as choices
    # The preview window shows the diff for the file
    # $(git rev-parse --show-toplevel) returns the root of the git directory
    # and {-1} is the file path from the root directory
    # We need that otherwise then calling the function from a subdirectory in the project won't work
    preview="git diff $cached_flag --color=always -- $(git rev-parse --show-toplevel)/{-1}"
    # bind options: Use
    # ctrl-j/ctrl-k to scroll the preview
    bind_scroll='ctrl-j:preview-down,ctrl-k:preview-up'

    x0='left,1%,wrap'
    xLeft='left,32%,wrap'
    xCenter='left,50%,wrap'
    xRight='left,64%,wrap'
    x100='left,99%,wrap'
    bind_resize_left="left:change-preview-window($xCenter|$xLeft|$x0)"
    bind_resize_right="right:change-preview-window($xCenter|$xRight|$x100)"

    y0='top,90%,wrap'
    y1='top,75%,wrap'
    bind_resize_b="ctrl-b:change-preview-window($y0|$y1)"
    local selection=$(git diff $cached_flag --name-only | fzf \
        --multi \
        --ansi \
        --reverse \
        --preview-border none \
        --border none \
        --preview "$preview" \
        --preview-window left,50%,wrap \
        --bind "$bind_scroll" \
        --bind "$bind_resize_left" \
        --bind "$bind_resize_right" \
        --bind "$bind_resize_b")

    # Put the selected lines in the next prompt line (only work with ZSH)
    if [ -n "$selection" ] && [ -n "$ZSH_VERSION" ]; then
        # Make the file paths relative to the current directory so that the command can be used from nested directories in the repo
        # Also apply sed 's/[()]/\\\\&/g' to escape all ( and ) in paths (this is useful in the front end of my monorepo with directories like `routes/(apps)`
        local git_root=$(git rev-parse --show-toplevel)
        # macOS ships BSD realpath which doesn't support --relative-to, use GNU coreutils' grealpath when available
        local realpath_cmd=realpath
        command -v grealpath >/dev/null 2>&1 && realpath_cmd=grealpath
        local converted=$(echo "$selection" | while IFS= read -r f; do "$realpath_cmd" --relative-to="$PWD" "$git_root/$f"; done | sed 's/[()]/\\\\&/g' | tr '\n' ' ')

        # TODO find a way to move the cursor to the begining of the line (probably with zle, but that implies registering the function as a ZLE widget)
        print -z -- " ${converted% }"
    fi
}

improvedGitFixup() {
    # Make it easier to fixup a commit:
    #  $ git add ./whatever
    #  $ improvedGitFixup (or gfu) # choose the commit to update from the fzf list
    #       ^ this creates a new commit with some special commit message that git autosquash knows how to handle
    #  $ git rebase -i --autosquash origin/master # does the autosquash, which squashes the commits into the right commits

    if [ "$#" -gt 1 ]; then
        echo "Usage: [commit]"
        echo "Expected 0 or 1 args, got $#"
        return 1
    fi

    if $(git diff --cached --quiet); then
        echo "No files have been staged. Use 'git add' before running this command."
        return 1
    fi

    COMMIT_TO_FIXUP=$1
    if [ -z $COMMIT_TO_FIXUP ]; then
        preview="git log -p -n1 --color=always {1}"
        bind_scroll='ctrl-j:preview-down,ctrl-k:preview-up'
        COMMIT_TO_FIXUP=$(git log --color  --pretty=format:'%C(red)%h%C(reset) - %s %C(green)(%cr) %C(bold blue)<%an>%C(reset)' --abbrev-commit | fzf --ansi --reverse --preview "$preview" --preview-window top,80%,wrap --bind "$bind_scroll" | cut -d' ' -f1)
    fi

    git commit --fixup $COMMIT_TO_FIXUP

    PREVIOUS_COMMIT=$(git rev-parse --short "$COMMIT_TO_FIXUP^1")
    commandToRun="git rebase -i --autosquash $PREVIOUS_COMMIT"
    echo '\nCreated fixup commit. Run the following command to apply:\n'
    echo "    $commandToRun"
    echo "$commandToRun" | xclip -selection clipboard
    echo "       (Command is available in clipboard)"
}
# }}}
# node {{{
alias ni='node -i'
alias npmr='npm run'
alias pnpmr='pnpm run'
alias noded='node --inspect-brk'
# }}}
# vim {{{
alias v='nvim'
alias vi='vim'
alias n='nvim'
alias vim='nvim'
alias lvim='vim -S ~/Session.vim' # restore vim with a session file
# }}}
# man {{{
# Use fzf to fuzzy find man entries and display man page in preview window
alias man='improvedMan'
improvedMan() {
    # If any argument is passed behave like man
    if [ "$#" -gt 0 ]; then
        'man' "$@"
        return 0
    fi

    # bind options: Use
    # ctrl-j/ctrl-k to scroll the preview
    # ctrl-y to yank the current file name in the tmux buffer
    bind_yank='ctrl-y:execute-silent(tmux set-buffer $(echo -n {-1}))+abort'
    bind_scroll='ctrl-j:preview-down,ctrl-k:preview-up'
    preview="MANWIDTH=80 man {1}"
    man_page=$(man -k . | fzf -m --ansi --reverse --preview "$preview" --bind "$bind_yank" --bind "$bind_scroll" --preview-window right,50%,wrap)
    man_entry=$(cut -d ' ' -f1 <<< "$man_page")

    man "$man_entry"
}
# }}}
# cd {{{
alias ..='cd ../'
alias ...='cd ../../'
alias ....='cd ../../../'
alias .....='cd ../../../../'
alias ......='cd ../../../../../'
alias .......='cd ../../../../../../'
alias ........='cd ../../../../../../../'
alias .........='cd ../../../../../../../../'
alias ..........='cd ../../../../../../../../../'
# }}}
# ping {{{
# quickping with human readable timestamp
function p {
    ping -vD 8.8.8.8 | while read row
    do
        if [[ $row == \[*\]*  ]]; then
            DATE=$(date +"%d-%m-%y %T" -d @$(echo $row | grep -Eo "[0-9]{10}.[0-9]{6}"))
            sed -r -e "s/[0-9]{10}.[0-9]{6}/$DATE/g" -e 's/icmp.req.//g' <<< "$row"
        fi
    done
}

alias p1='ping 1.1.1.1'
# }}}
# Power management {{{
# shutdown
alias shutnow='sudo shutdown -h now'
# restart
alias restnow='sudo shutdown -r now'
# }}}
# Ag - the silver searcher {{{
alias agw='ag --word-regex'
# }}}
# Terraform {{{
alias tf="terraform"
# }}}
# Date and timestamps {{{
alias ts='date +"%s"'
alias ts2date='timestamp2date'
function timestamp2date {
    echo $(date -d @$1)
}
# }}}
# polybar {{{
if [ -f ~/.config/polybar/launch.sh ]; then
    alias polystart='source ~/.config/polybar/launch.sh &'
fi
# }}}
# z + fzf {{{
# directories navigation with z + fzf
# TODO add check for existance of the commands
alias zf='z $(z | fzf)'
# }}}
# sudo {{{
# https://askubuntu.com/a/22043
# alias sudo='sudo '
# Use sode with the current $PATH (useful when using docker)
alias sudop='sudo env PATH=$PATH'
# }}}
# docker {{{
docker() {
    # Custom docker compose format, pass through to other docker commands
    if [[ $* == "ps" ]]; then
          (echo -e "ID\tNAME\tIMAGE\tSTATUS\tCREATED"
          command docker ps --format '{{.ID}} {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.RunningFor}}' \
            | awk -F'\t' '{n=split($2,a,"/"); $2=a[n]; printf "%s\t%s\t%s\t%s\n",$1,$2,$3,$4}') \
            | column -t -s$'\t'
    elif [[ $* == "ps --complete" ]]; then
          (echo -e "ID\tNAME\tIMAGE\tSTATUS\tCREATED"
          command docker ps --format '{{.ID}} {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.RunningFor}}' \
            | awk -F'\t' '{n=split($2,a,"/"); $2=a[n]; printf "%s\t%s\t%s\t%s\n",$1,$2,$3,$4}') \
            | column -t -s$'\t'

            echo ""
            command docker ps --format="table {{.ID}} {{.Names}}\n\t{{.Ports}}\n\t{{.Mounts}}"
    else
        command docker "$@"
    fi
}

# Lazdydocker https://github.com/jesseduffield/lazydocker
alias lzd='docker run --rm -it -v /var/run/docker.sock:/var/run/docker.sock -v /tmp/config:/.config/jesseduffield/lazydocker lazyteam/lazydocker'
# Dive https://github.com/wagoodman/dive
alias dive="docker run -ti --rm  -v /var/run/docker.sock:/var/run/docker.sock docker.io/wagoodman/dive"
# }}}
# ansible {{{
alias ansible-playbook='ansiblePlaybookDebug'
function ansiblePlaybookDebug {
    export ANSIBLE_STDOUT_CALLBACK=default
    echo -n "$@" | grep -q -- "-v" && export ANSIBLE_STDOUT_CALLBACK=yaml

    'ansible-playbook' "$@"
}
# }}}
# o - Open files or directory in GUI application {{{
# (xdg-open is better than gnome-open because it is desktop agnostic)
function o {
    # If no parameter is passed open current folder
    if [ $# -eq 0 ] || [ -z $@ ]; then
        xdg-open ./
    else
        xdg-open $@ 
    fi
}
# }}}
# Extract for common file formats {{{
# Create the function only on bash system, on zsh I use oh-my-zsh extract plugin
if [[ $SHELL =~ 'bash' ]]; then
    function extract {
        if [ -z "$1" ]; then
            # display usage if no parameters given
            echo "Usage: extract <path/file_name>.<zip|rar|bz2|gz|tar|tbz2|tgz|Z|7z|xz|ex|tar.bz2|tar.gz|tar.xz>"
        else
            if [ -f $1 ] ; then
                # creation of the folder where to extract the files
                #NAME=${1%.*}
                #mkdir $NAME && cd $NAME
                # extraction
                case $1 in
                    *.tar.bz2) tar xvjf ./$1 ;;
                    *.tar.gz) tar xvzf ./$1 ;;
                    *.tar.xz) tar xvJf ./$1 ;;
                    *.lzma) unlzma ./$1 ;;
                    *.bz2) bunzip2 ./$1 ;;
                    *.rar) unrar x -ad ./$1 ;;
                    *.gz) gunzip ./$1 ;;
                    *.tar) tar xvf ./$1 ;;
                    *.tbz2) tar xvjf ./$1 ;;
                    *.tgz) tar xvzf ./$1 ;;
                    *.zip) unzip ./$1 ;;
                    *.Z) uncompress ./$1 ;;
                    *.7z) 7z x ./$1 ;;
                    *.xz) unxz ./$1 ;;
                    *.exe) cabextract ./$1 ;;
                    *) echo "extract: '$1' - unknown archive method" ;;
                esac
            else
                echo "$1 - file does not exist"
            fi
        fi
    }
fi
# }}}
# Loop - looping through a command {{{
loop() {
    echo Starting: "$@"
    while true; do
        eval $(printf "%q " "$@")
        sleep 5;
    done
}

loopd() {
    CMD=""
    DELAY=1
    re='^[0-9]+$'

    # get the command and skip the first argument if it is a number
    if [[ $1 =~ $re  ]] ; then
        DELAY=$1
        CMD=$2
        for i in "${@:3}"; do
            CMD="$CMD $i"
        done
    else
        CMD=$@
    fi

    echo Starting: "$CMD"
    echo Delay: "$DELAY"
    while true; do
        eval $(printf "%q " "$CMD")
        sleep $DELAY;
    done
}
# }}}

alias copilot="npx copilot"
