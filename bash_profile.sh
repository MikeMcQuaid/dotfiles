# load shared shell configuration
source ~/.shprofile

# check if this is a login and/or interactive shell
[ "$0" = "-bash" ] && export LOGIN_BASH=1
[[ "$-" == *i* ]] && export INTERACTIVE_BASH=1

# Setup Homebrew and RubyGems
setup_homebrew
setup_user_gems

# run bashrc if this is a login, interactive shell
if [ -n "$LOGIN_BASH" ] && [ -n "$INTERACTIVE_BASH" ]; then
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

# Remove broken bash completion
[ -e "${HOMEBREW_PREFIX}/etc/bash_completion.d/ctest" ] &&
  /bin/rm -f "${HOMEBREW_PREFIX}/etc/bash_completion.d/ctest"

# Bash completion
[ -n "$INTERACTIVE_BASH" ] && [ -f /etc/profile.d/bash-completion ] &&
  source /etc/profile.d/bash-completion
if [ -n "$INTERACTIVE_BASH" ] && command -v brew >/dev/null; then
  if [[ -f "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh" ]]; then
    source "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh"
  else
    for COMPLETION in "${HOMEBREW_PREFIX}/etc/bash_completion.d"/*; do
      [[ -f $COMPLETION ]] && source "$COMPLETION"
    done
  fi
fi

# Colorful prompt
if [ "$USER" = "root" ]; then
  PS1='\[\033[01;35m\]\h\[\033[01;34m\] \W #\[\033[00m\] '
elif [ -n "${SANDVAULT}" ]; then
  PS1='\[\033[01;33m\]\h\[\033[01;34m\] \W #\[\033[00m\] '
elif [ -n "${SSH_CONNECTION}" ]; then
  PS1='\[\033[01;36m\]\h\[\033[01;34m\] \W #\[\033[00m\] '
else
  PS1='\[\033[01;32m\]\h\[\033[01;34m\] \W #\[\033[00m\] '
fi

# only set key bindings on interactive shell
if [ -n "$INTERACTIVE_BASH" ]; then
  # fix delete key on macOS
  [ "$MACOS" ] && bind '"\e[3~" delete-char'

  # alternate mappings for Ctrl-U/V to search the history
  bind '"^u" history-search-backward'
  bind '"^v" history-search-forward'
fi
