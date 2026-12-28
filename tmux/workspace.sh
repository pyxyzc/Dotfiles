#!/usr/bin/env bash
# Entry points for the Linux tmux bindings. Keep paths and history out of shell code.
set -euo pipefail
unset FZF_DEFAULT_OPTS FZF_DEFAULT_OPTS_FILE FZF_DEFAULT_COMMAND
umask 077

popup() {
    local action=$1 client=$2 pane=$3
    if ! command -v fzf >/dev/null; then
        tmux display-message -c "$client" 'fzf is missing. Install the Dotfiles tools bundle.'
        return
    fi
    tmux display-popup -E -w 85% -h 75% -c "$client" -t "$pane" \
        -d '#{pane_current_path}' bash "$0" "$action" "$client" "$pane"
}

# fzf returns an index, never a shell fragment or a parsed label.
projects() {
    local client=$1 id title path parent root picked index
    local -a paths=() sessions=() rows=() roots
    local -A seen=()
    while IFS=$'\t' read -r id title path; do
        [[ $id =~ ^\$[0-9]+$ && -n $path ]] || continue
        rows+=("${#rows[@]}"$'\t'"[open] $title  $path")
        paths+=("$path")
        sessions+=("$id")
        seen["$path"]=1
    done < <(tmux list-sessions -F $'#{session_id}\t#{session_name}\t#{session_path}')

    parent=$PWD
    while [[ $parent != / && ! -e "$parent/.git" ]]; do
        parent=$(dirname -- "$parent")
    done
    [[ $parent != / ]] || parent=$PWD
    IFS=: read -ra roots <<< "${TMUX_PROJECT_ROOTS:-$HOME/Code:$HOME/code:$HOME/projects:$HOME/src:/workspace:/workspaces:/data/code}"
    while IFS= read -r -d '' path; do
        path=${path%/}
        [[ -n $path && $path != *[[:cntrl:]]* && -z ${seen["$path"]:-} ]] || continue
        rows+=("${#rows[@]}"$'\t'"       $path")
        paths+=("$path")
        sessions+=('')
        seen["$path"]=1
    done < <(
        printf '%s\0' "$parent"
        for root in "${roots[@]}"; do
            [[ -d $root ]] || continue
            root=$(cd -P -- "$root" && pwd) || continue
            if command -v fd >/dev/null; then
                fd -0 -t d -d 1 --no-ignore --color never . "$root"
            else
                find "$root" -mindepth 1 -maxdepth 1 -type d ! -name '.*' -print0
            fi
        done
    )
    picked=$(printf '%s\n' "${rows[@]}" | fzf --no-multi --delimiter=$'\t' --with-nth=2.. \
        --layout=reverse --prompt='Project> ' --header='Enter: open or switch    Esc: cancel') || return 0
    index=${picked%%$'\t'*}
    [[ $index =~ ^[0-9]+$ && $index -lt ${#paths[@]} ]] || return 0
    id=${sessions[index]}
    if [[ -z $id ]]; then
        id=$(create_project "${paths[index]}")
    fi
    tmux switch-client -c "$client" -t "$id"
}

create_project() {
    local path=$1 name id cwd
    [[ -d $path ]] || return 1
    name=${path##*/}
    name=${name//[^[:alnum:]_-]/_}
    [[ $name != -* ]] || name="project$name"
    if tmux has-session -t "=$name" 2>/dev/null; then
        # Two project roots may contain the same directory name.
        local sum
        sum=$(printf %s "$path" | sha256sum)
        name+="-${sum:0:8}"
    fi
    # -c is a tmux format, so escape literal # characters.
    cwd=${path//#/##}
    id=$(tmux new-session -dP -F '#{session_id}' -s "$name" -c "$cwd" -n Code \
        bash -ic 'vim; exec bash -i') || return 1
    tmux new-window -d -t "$id:" -c "$cwd" -n Build || return 1
    tmux new-window -d -t "$id:" -c "$cwd" -n Debug || return 1
    printf '%s\n' "$id"
}

history_search() {
    local client=$1 pane=$2 picked key text file line session
    picked=$(tmux capture-pane -pJ -S - -t "$pane" |
        fzf --no-multi --tac --no-sort --layout=reverse --expect=ctrl-e \
            --prompt='History> ' --header='Enter: copy    Ctrl-E: open file:line    Esc: cancel') || return 0
    key=${picked%%$'\n'*}
    text=${picked#*$'\n'}
    [[ -n $text ]] || return 0
    if [[ $key == ctrl-e ]]; then
        if [[ $text =~ ^([^:]+):([1-9][0-9]*)(:.*)?$ ]]; then
            file=${BASH_REMATCH[1]}
            line=${BASH_REMATCH[2]}
            if [[ -f $file && -r $file ]]; then
                session=$(tmux display-message -p -t "$pane" '#{session_id}')
                tmux new-window -t "$session:" -c "${PWD//#/##}" -n Error vim "+$line" -- "$file"
                return
            fi
        fi
        tmux display-message -c "$client" 'Expected a readable file:line: diagnostic in the current directory.'
        return
    fi
    printf '%s' "$text" | tmux load-buffer -
    tmux display-message -c "$client" 'Copied to tmux buffer. Paste with prefix + ]'
}

save_layout() {
    local scripts="$HOME/.tmux/plugins/tmux-resurrect/scripts"
    [[ -f $scripts/save.sh && $(tmux show-options -gqv @dotfiles-autosave) == on ]] || return 0
    # Resurrect names snapshots to the second. A second save in that second
    # can overwrite and then delete the file pointed to by "last".
    tmux wait-for -L dotfiles-save
    trap 'tmux wait-for -U dotfiles-save' EXIT
    if (
        set +eu
        # shellcheck disable=SC1091
        source "$scripts/helpers.sh"
        [[ -f $(resurrect_file_path) ]]
    ); then
        return 0
    fi
    bash "$scripts/save.sh" quiet
}

case "${1:-}" in
    popup) popup "$2" "$3" "$4" ;;
    projects) projects "$2" ;;
    history) history_search "$2" "$3" ;;
    save) save_layout ;;
    tick)
        # Only one delayed command per server, even after a configuration reload.
        tmux run-shell -b -d 900 'bash ~/.tmux-workspace.sh tick'
        save_layout ;;
    *) exit 2 ;;
esac
