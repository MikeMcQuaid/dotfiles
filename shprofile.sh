# 077 would be more secure, but 022 is more useful.
umask 022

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
if [ -z "$CPUCOUNT" ]; then
  if [ -n "${MACOS}" ]; then
    CPUCOUNT="$(sysctl -n hw.ncpu 2>/dev/null)"
  elif [ -n "${LINUX}" ]; then
    CPUCOUNT="$(getconf _NPROCESSORS_ONLN)"
  fi
  export CPUCOUNT="${CPUCOUNT:-1}"
fi

if [ "$CPUCOUNT" -gt 1 ]; then
  export MAKEFLAGS="-j$CPUCOUNT"
fi

SHELL_CACHE_DIR="${HOME}/.cache/shell"

ensure_shell_cache_dir() {
  [ -d "${SHELL_CACHE_DIR}" ] || (umask 077 && command mkdir -p "${SHELL_CACHE_DIR}")
}

setup_homebrew() {
  local brew_bin prefix cached_prefix cache_tmp
  local cache="${SHELL_CACHE_DIR}/homebrew-shellenv.sh"

  [ -z "${HOMEBREW_PREFIX}" ] || return 0

  if [ -s "${cache}" ]; then
    # Refresh weekly without adding the old paths to the environment twice.
    if [ -n "$(command find "${cache}" -mmin -10080 -print)" ]; then
      source "${cache}"
      [ -n "${HOMEBREW_PREFIX}" ] && [ -x "${HOMEBREW_PREFIX}/bin/brew" ] && return
    else
      cached_prefix="$(source "${cache}" && echo "${HOMEBREW_PREFIX}")"
    fi
  fi

  for prefix in "${cached_prefix}" /opt/homebrew /home/linuxbrew/.linuxbrew /usr/local; do
    if [ -n "${prefix}" ] && [ -x "${prefix}/bin/brew" ]; then
      brew_bin="${prefix}/bin/brew"
      break
    fi
  done
  [ -n "${brew_bin}" ] || brew_bin="$(command -v brew)" || return 0
  if [[ "${brew_bin}" == */bin/brew ]]; then
    export HOMEBREW_PREFIX="${brew_bin%/bin/brew}"
  fi

  ensure_shell_cache_dir && cache_tmp="$(mktemp "${cache}.XXXXXX")" || return
  if ! "${brew_bin}" shellenv bash >| "${cache_tmp}"; then
    command rm -f "${cache_tmp}"
    [ ! -s "${cache}" ] || source "${cache}"
    return 1
  fi
  if [ -s "${cache_tmp}" ]; then
    command mv -f "${cache_tmp}" "${cache}" && source "${cache}"
  else
    # brew shellenv prints nothing when the Homebrew paths are already first.
    command rm -f "${cache_tmp}"
  fi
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
if [ -z "${CODING_AGENT_SHELL}" ] && [ "$PWD" = "$HOME" ] && [ -s ~/.lastpwd ]; then
  LASTPWD="$(< ~/.lastpwd)"
  [ "${LASTPWD}" = "/" ] || builtin cd "${LASTPWD}" 2>/dev/null || true
  unset LASTPWD
fi
if [ -n "${TERMINALAPP}" ]; then
  set_terminal_app_pwd
fi
