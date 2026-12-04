# Source this file from ~/.bashrc (after placing wt on PATH).
wt() {
  case "${1-}" in
    cd|sw|switch|co|checkout|create|clone|pr|mr)
      local destination
      destination=$(command wt --print-path "$@") || return $?
      [[ -n "$destination" ]] && builtin cd -- "$destination"
      ;;
    rename)
      local previous_root previous_pwd destination
      previous_root=$(command git rev-parse --show-toplevel 2>/dev/null || :)
      previous_pwd=$PWD
      destination=$(command wt --print-path "$@") || return $?
      if [[ -n "$previous_root" && ! -d "$previous_root" && "$previous_pwd" == "$previous_root"* ]]; then
        builtin cd -- "$destination${previous_pwd#"$previous_root"}"
      else
        printf '%s\n' "$destination"
      fi
      ;;
    *) command wt "$@" ;;
  esac
}
# Complete permanent names, checked-out branches and directory names.
_wt_worktree_candidates() {
  local line path dir name
  while IFS= read -r line || [[ -n "$line" ]]; do
    case "$line" in
      'worktree '*)
        path=${line#worktree }
        printf '%s\n' "${path##*/}"
        if [[ -d "$path" ]] && dir=$(command git -C "$path" rev-parse --absolute-git-dir 2>/dev/null); then
          name=$(command git config --file "$dir/wt-name" --get wt.name 2>/dev/null || :)
          [[ -z "$name" ]] || printf '%s\n' "$name"
        fi ;;
      'branch refs/heads/'*)
        printf '%s\n' "${line#branch refs/heads/}" ;;
    esac
  done < <(command git worktree list --porcelain 2>/dev/null) | LC_ALL=C sort -u
}
_wt_complete() {
  local cmd="${COMP_WORDS[1]-}" cur="${COMP_WORDS[COMP_CWORD]-}" opts
  if (( COMP_CWORD == 1 )); then
    opts='config clone create co cd sw switch ls status rm remove pr mr copy migrate cleanup prune rename name info version help'
  else
    case "$cmd" in
      clone|create|co|checkout|pr|mr|copy)
        if [[ "${COMP_WORDS[COMP_CWORD-1]-}" == --name ]]; then COMPREPLY=(); return 0; fi
        if [[ "$cur" == --n* ]]; then COMPREPLY=( $(compgen -W '--name' -- "$cur") ); return 0; fi ;;
    esac
    case "$cmd" in
      co|checkout) opts="$(git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null)" ;;
      create)
        if (( COMP_CWORD == 2 )); then
          opts="--detach --name $(git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null)"
        elif [[ "${COMP_WORDS[2]-}" == --detach ]]; then
          if (( COMP_CWORD == 4 )); then
            opts="HEAD $(git for-each-ref --format='%(refname:short)' refs/heads refs/remotes refs/tags 2>/dev/null)"
          else opts=''; fi
        else
          opts="$(git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null)"
        fi ;;

      rm|remove|cd|sw|switch|copy|rename|name)
        COMPREPLY=()
        if [[ "$cmd" == name ]]; then (( COMP_CWORD == 3 )) || return 0
        elif [[ "$cmd" != copy ]]; then (( COMP_CWORD == 2 )) || return 0; fi
        local candidate
        while IFS= read -r candidate; do
          [[ "$candidate" == "$cur"* ]] && COMPREPLY+=("$candidate")
        done < <(_wt_worktree_candidates)
        return 0 ;;
      config) opts='show get set unset --global --local' ;;
      *) opts='';;
    esac
  fi
  COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
}
complete -F _wt_complete wt
