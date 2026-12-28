# load shared shell configuration
source ~/.shprofile

# Setup Homebrew and RubyGems
setup_homebrew
setup_user_gems

# Initialise completions in zshrc, after the system startup files.
skip_global_compinit=1

# Case insensitive globbing
setopt no_case_glob
