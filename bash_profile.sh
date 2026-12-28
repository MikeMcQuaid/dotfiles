# load shared shell configuration
source ~/.shprofile

# Setup Homebrew and RubyGems
setup_homebrew
setup_user_gems

# run bashrc if this is a login, interactive shell
if shopt -q login_shell && [[ $- == *i* ]]; then
  source ~/.bashrc
fi

# Set HOST for ZSH compatibility
export HOST="$HOSTNAME"

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# Enable history appending instead of overwriting.
shopt -s histappend

# Save multiline commands
shopt -s cmdhist

# Allow comments in interactive commands
shopt -s interactive_comments

# Correct minor directory changing spelling mistakes
shopt -s cdspell

[[ $- == *i* ]] || return 0

# Remove broken bash completion
[ -e "${HOMEBREW_PREFIX}/etc/bash_completion.d/ctest" ] &&
  /bin/rm -f "${HOMEBREW_PREFIX}/etc/bash_completion.d/ctest"

# Bash completion
[[ -f /etc/profile.d/bash-completion ]] && source /etc/profile.d/bash-completion
if command -v brew >/dev/null; then
  if [[ -f "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh" ]]; then
    source "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh"
  else
    for COMPLETION in "${HOMEBREW_PREFIX}/etc/bash_completion.d"/*; do
      [[ -f $COMPLETION ]] && source "$COMPLETION"
    done
  fi
fi

# Colourful prompt
if [ "$USER" = "root" ]; then
  PS1='\[\033[01;35m\]'
elif [ -n "${SANDVAULT}" ]; then
  PS1='\[\033[01;33m\]'
elif [ -n "${SSH_CONNECTION}" ]; then
  PS1='\[\033[01;36m\]'
else
  PS1='\[\033[01;32m\]'
fi
PS1+='\h\[\033[01;34m\] \W #\[\033[00m\] '

# fix delete key on macOS
[ "$MACOS" ] && bind '"\e[3~" delete-char'

# alternate mappings for Ctrl-U/V to search the history
bind '"^u" history-search-backward'
bind '"^v" history-search-forward'
