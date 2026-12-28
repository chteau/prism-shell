# Tells Prism when a command that took a while ends. Add to ~/.zshrc:  source /opt/prism/session/prism.zsh
zmodload zsh/datetime; autoload -Uz add-zsh-hook
_prism_start() { _prism_cmd=$1 _prism_at=$EPOCHSECONDS }
_prism_end() {
  local code=$? took=$(( EPOCHSECONDS - ${_prism_at:-$EPOCHSECONDS} )) cmd=$_prism_cmd
  _prism_at= _prism_cmd=
  (( took >= 15 && code != 130 )) || return
  case ${cmd%% *} in claude|vim|nvim|nano|less|man|ssh|top|htop|btop|tmux|watch|journalctl|sudo|su|zsh|bash|python|python3|node) return ;; esac
  prism done $code $took "$cmd" &>/dev/null &!
}
add-zsh-hook preexec _prism_start; add-zsh-hook precmd _prism_end
