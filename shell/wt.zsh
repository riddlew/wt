# Source this file from ~/.zshrc (after placing wt on PATH).
wt() {
  case "${1:-}" in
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
        print -r -- "$destination"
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
        print -r -- "${path##*/}"
        if [[ -d "$path" ]] && dir=$(command git -C "$path" rev-parse --absolute-git-dir 2>/dev/null); then
          name=$(command git config --file "$dir/wt-name" --get wt.name 2>/dev/null || :)
          [[ -z "$name" ]] || printf '%s\n' "$name"
        fi ;;
      'branch refs/heads/'*)
        print -r -- "${line#branch refs/heads/}" ;;
    esac
  done < <(command git worktree list --porcelain 2>/dev/null)
}
_wt() {
  local -a commands branches worktrees
  commands=(config clone create co cd sw switch ls status rm remove pr mr copy migrate cleanup prune rename name info version help)
  if (( CURRENT == 2 )); then
    compadd -- "${commands[@]}"
  else
    case "${words[2]}" in
      clone|create|co|checkout|pr|mr|copy)
        [[ "${words[CURRENT-1]}" == --name ]] && return 0
        if [[ "${words[CURRENT]}" == --n* ]]; then compadd -- --name; return; fi ;;
    esac
    case "${words[2]}" in
      co|checkout)
        branches=("${(@f)$(command git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null)}")
        compadd -- "${branches[@]}" ;;
      create)
        if (( CURRENT == 3 )); then
          branches=("${(@f)$(command git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null)}")
          compadd -- --detach --name "${branches[@]}"
        elif [[ "${words[3]}" == --detach ]]; then
          if (( CURRENT == 5 )); then
            branches=("${(@f)$(command git for-each-ref --format='%(refname:short)' refs/heads refs/remotes refs/tags 2>/dev/null)}")
            compadd -- HEAD "${branches[@]}"
          fi
        else
          branches=("${(@f)$(command git for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null)}")
          compadd -- "${branches[@]}"
        fi ;;
      rm|remove|cd|sw|switch|copy|rename|name)
        [[ "${words[2]}" == rename && "$CURRENT" -ne 3 ]] && return 0
        [[ "${words[2]}" == name && "$CURRENT" -ne 4 ]] && return 0
        local -a matches
        matches=("${(@f)$(_wt_worktree_candidates)}")
        typeset -U matches
        (( ${#matches[@]} )) && compadd -- "${matches[@]}" ;;
      config) compadd show get set unset --global --local;;
    esac
  fi
}
if (( $+functions[compdef] )); then compdef _wt wt; fi
