# Login shells have already sourced zprofile.
[[ -o login ]] || source ~/.zprofile

# Add Homebrew completions to FPATH
if [ -n "$HOMEBREW_PREFIX" ]; then
  FPATH="$HOMEBREW_PREFIX/share/zsh/site-functions:$FPATH"
fi

# Enable completions
autoload -U compinit && compinit -C

# Enable regex moving
autoload -U zmv

# Style ZSH output
zstyle ':completion:*:descriptions' format '%U%B%F{red}%d%f%b%u'
zstyle ':completion:*:warnings' format '%BSorry, no matches for: %d%b'

# Case insensitive completion
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# Expand parameters, commands and arithmetic in prompts
setopt prompt_subst

# Colourful prompt with Git branch
git_branch() {
  local branch
  branch=$(git symbolic-ref --short HEAD 2>/dev/null) && printf '(%s) ' "$branch"
}

if [ "$USER" = "root" ]; then
  PROMPT='%B%F{magenta}'
elif [ -n "${SANDVAULT}" ]; then
  PROMPT='%B%F{yellow}'
elif [ -n "${SSH_CONNECTION}" ]; then
  PROMPT='%B%F{cyan}'
else
  PROMPT='%B%F{green}'
fi
export PROMPT="${PROMPT}%m %F{blue}# %f%b"
export RPROMPT='%B%F{red}$(git_branch)%f%b[%B%F{blue}%~%f%b]'

# more macOS/Bash-like word jumps
export WORDCHARS=""

# load shared shell configuration
source ~/.shrc

# History file
export HISTFILE=~/.zsh_history

# Don't show duplicate history entries
setopt hist_find_no_dups

# Remove unnecessary blanks from history
setopt hist_reduce_blanks

# Share history between instances
setopt share_history

# Don't hang up background jobs
setopt no_hup

# Allow comments in interactive commands
setopt interactivecomments

# autocorrect command spelling
setopt correct

# use emacs bindings even with vim as EDITOR
bindkey -e

# fix backspace on Debian
[ -n "$LINUX" ] && bindkey "^?" backward-delete-char

# fix delete key on macOS
[ -n "$MACOS" ] && bindkey '\e[3~' delete-char

# fix Alt-Left/Right in Windows Terminal under WSL
if [ -n "$WSL" ]; then
  bindkey '\e[1;3D' backward-word
  bindkey '\e[1;3C' forward-word
fi

# alternate mappings for Ctrl-U/V to search the history
bindkey "^u" history-beginning-search-backward
bindkey "^v" history-beginning-search-forward

# enable autosuggestions
ZSH_AUTOSUGGESTIONS="$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
[ -f "$ZSH_AUTOSUGGESTIONS" ] && source "$ZSH_AUTOSUGGESTIONS"

# More colours with grc
# shellcheck disable=SC1090
GRC_ZSH="$HOMEBREW_PREFIX/etc/grc.zsh"
[ -f "$GRC_ZSH" ] && source "$GRC_ZSH"

# zsh-specific aliases
alias zmv="noglob zmv -vW"
alias rake="noglob rake"
alias be="noglob bundle exec"

# setup direnv
quiet_which direnv && eval "$(direnv hook zsh)"

# to avoid non-zero exit code
true
