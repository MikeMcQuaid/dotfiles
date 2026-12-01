# 077 would be more secure, but 022 is more useful.
umask 022

# Save more history
export HISTSIZE="100000"
export SAVEHIST="100000"

# OS variables
UNAME_S="${UNAME_S:-$(uname -s)}"
[ "${UNAME_S}" = "Darwin" ] && export MACOS=1 && export UNIX=1
[ "${UNAME_S}" = "Linux" ] && export LINUX=1 && export UNIX=1
[[ "${UNAME_S}" == *_NT-* ]] && export WINDOWS=1
if [ -n "${LINUX}" ] && [ -r /proc/version ]; then
  PROC_VERSION="$(< /proc/version)"
  [[ "${PROC_VERSION}" == *Microsoft* || "${PROC_VERSION}" == *WSL* ]] && export WSL=1
fi

# Fix systems missing $USER
[ -z "$USER" ] && export USER="${LOGNAME:-$(id -un 2>/dev/null)}"
[ "${USER:0:9}" = "sandvault" ] && export SANDVAULT=1

# Count CPUs for Make jobs
if [ -n "${MACOS}" ]; then
  export CPUCOUNT="$(sysctl -n hw.ncpu 2>/dev/null)"
elif [ -n "${LINUX}" ]; then
  export CPUCOUNT="$(getconf _NPROCESSORS_ONLN)"
fi
if [ -z "$CPUCOUNT" ]; then
  export CPUCOUNT=1
fi

if [ "$CPUCOUNT" -gt 1 ]; then
  export MAKEFLAGS="-j$CPUCOUNT"
fi
NOW_EPOCH="${NOW_EPOCH:-$(date +%s)}"

SHELL_CACHE_DIR="${HOME}/.cache/shell"
HOMEBREW_SHELLENV_CACHE="${SHELL_CACHE_DIR}/homebrew-shellenv.sh"

ensure_shell_cache_dir() {
  [ -d "${SHELL_CACHE_DIR}" ] || mkdir -p -m 700 "${SHELL_CACHE_DIR}"
}

shell_cache_older_than_week() {
  local cache_mtime

  [ -s "${1}" ] || return 0
  if [ -n "${MACOS}" ]; then
    cache_mtime="$(stat -f %m "${1}" 2>/dev/null)" || return 0
  else
    cache_mtime="$(stat -c %Y "${1}" 2>/dev/null)" || return 0
  fi

  [ "$(( NOW_EPOCH - cache_mtime ))" -ge 604800 ]
}

setup_homebrew() {
  local brew_bin

  [ -n "${HOMEBREW_PREFIX}" ] && return

  [ -s "${HOMEBREW_SHELLENV_CACHE}" ] && source "${HOMEBREW_SHELLENV_CACHE}"
  if [ -n "${HOMEBREW_PREFIX}" ] &&
     [ -x "${HOMEBREW_PREFIX}/bin/brew" ] &&
     ! shell_cache_older_than_week "${HOMEBREW_SHELLENV_CACHE}"; then
    return
  fi

  if [ -n "${HOMEBREW_PREFIX}" ] && [ -x "${HOMEBREW_PREFIX}/bin/brew" ]; then
    brew_bin="${HOMEBREW_PREFIX}/bin/brew"
  else
    if [ -x /opt/homebrew/bin/brew ]; then
      export HOMEBREW_PREFIX="/opt/homebrew"
    elif [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
      export HOMEBREW_PREFIX="/home/linuxbrew/.linuxbrew"
    elif [ -x /usr/local/bin/brew ]; then
      export HOMEBREW_PREFIX="/usr/local"
    elif command -v brew >/dev/null; then
      brew_bin="$(command -v brew)"
      case "${brew_bin}" in
        */bin/brew)
          export HOMEBREW_PREFIX="${brew_bin%/bin/brew}"
          ;;
      esac
    fi
    [ -z "${brew_bin}" ] && [ -n "${HOMEBREW_PREFIX}" ] && brew_bin="${HOMEBREW_PREFIX}/bin/brew"
  fi

  [ -n "${brew_bin}" ] || return

  ensure_shell_cache_dir
  "${brew_bin}" shellenv bash >| "${HOMEBREW_SHELLENV_CACHE}" || return
  source "${HOMEBREW_SHELLENV_CACHE}"
}

setup_user_gems() {
  local ruby_bin gem_root cached_ruby cached_root cache_tmp
  local gem_cache="${SHELL_CACHE_DIR}/user-gems"

  [ -z "${GEM_HOME}" ] || return 0
  ruby_bin="$(command -v ruby)" || return 0
  gem_root="${XDG_DATA_HOME:-${HOME}/.local/share}/gem"
  [ -e "${HOME}/.gem" ] && gem_root="${HOME}/.gem"

  # Compare the cached symlink target without running realpath on a cache hit.
  if [ -s "${gem_cache}" ] && [ ! "${ruby_bin}" -nt "${gem_cache}" ]; then
    {
      read -r cached_ruby && read -r cached_root &&
        [ "${ruby_bin}" -ef "${cached_ruby}" ] && [ "${gem_root}" = "${cached_root}" ] &&
        read -r GEM_HOME
    } < "${gem_cache}" || GEM_HOME=
  fi

  if [ -z "${GEM_HOME}" ]; then
    cached_ruby="$(realpath "${ruby_bin}" 2>/dev/null)" || cached_ruby=
    GEM_HOME="$(ruby -rrubygems -e 'print Gem.user_dir')" || return
    if [ "${ruby_bin}" -ef "${cached_ruby}" ] && ensure_shell_cache_dir &&
       cache_tmp="$(mktemp "${gem_cache}.XXXXXX")"; then
      {
        printf '%s\n' "${cached_ruby}" "${gem_root}" "${GEM_HOME}" >| "${cache_tmp}" &&
          command mv -f "${cache_tmp}" "${gem_cache}"
      } || command rm -f "${cache_tmp}"
    fi
  fi
  export GEM_HOME

  # Bundler appends the engine and ABI version to its base path.
  if [ -z "${BUNDLE_PATH}${BUNDLE_PATH__SYSTEM}" ] &&
     [ "${GEM_HOME%/*/*}" != "${HOME}/.local/share/gem" ]; then
    export BUNDLE_PATH="${GEM_HOME%/*/*}"
  fi
}

# Detect LLM coding agents
if [ -n "${CODEX_CI}${CODEX_THREAD_ID}${CODEX_TUI_SESSION_LOG_PATH}" ] ||
   [ -n "${CLAUDECODE}${CLAUDE_CODE_ENTRYPOINT}${CLAUDE_CODE_SESSION_ID}" ]; then
  export CODING_AGENT_SHELL=1
fi

# Enable Terminal.app folder icons
[ "$TERM_PROGRAM" = "Apple_Terminal" ] && export TERMINALAPP=1
if [ -n "${TERMINALAPP}" ]; then
  set_terminal_app_pwd() {
    local terminal_app_pwd="file://$HOST$PWD"
    terminal_app_pwd="${terminal_app_pwd// /%20}"

    # Tell Terminal.app about each directory change.
    printf '\e]7;%s\a' "${terminal_app_pwd}"
  }
fi
[ -z "${CODING_AGENT_SHELL}" ] && [ -s ~/.lastpwd ] &&
  [ "$PWD" = "$HOME" ] &&
  [ "$(< ~/.lastpwd)" != "/" ] &&
  builtin cd "$(< ~/.lastpwd)" 2>/dev/null
[ -n "${TERMINALAPP}" ] && set_terminal_app_pwd

SHPROFILE_LOADED=1
