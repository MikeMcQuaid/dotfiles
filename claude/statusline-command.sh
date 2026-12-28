#!/bin/sh

append_part() {
  parts="${parts:+$parts · }$1"
}

jq -r '
  def remaining: if . == null then "" else 100 - tonumber end;
  (.workspace.current_dir // .cwd // "."),
  (.model.id // ""),
  (.effort.level // ""),
  (.rate_limits.five_hour.used_percentage | remaining),
  (.rate_limits.seven_day.used_percentage | remaining),
  (.approval_mode // .permission_mode // .permissionMode // ""),
  (.version // .claude_version // "")
' | {
  read -r cwd
  read -r model
  read -r effort
  read -r five_pct
  read -r week_pct
  read -r approval_mode
  read -r version

  # Count changed paths and read the branch in one Git invocation.
  read -r changes branch <<GIT
$(git -C "${cwd:-.}" status --porcelain=v2 --branch --no-ahead-behind 2>/dev/null |
  awk '/^# branch.head / && $3 != "(detached)" { branch = $3 }
       !/^#/ { changes++ }
       END { print changes + 0, branch }')
GIT

  yellow=$(printf '\033[33m')
  green=$(printf '\033[32m')
  blue=$(printf '\033[34m')
  reset=$(printf '\033[0m')

  parts=""
  [ -n "$model" ] && append_part "${yellow}${model}${effort:+ $effort}${reset}"
  [ "$changes" -gt 0 ] && append_part "${blue}±${changes}${reset}"
  [ -n "$five_pct" ] && append_part "${yellow}5h $(printf '%.0f' "$five_pct")%${reset}"
  [ -n "$week_pct" ] && append_part "${yellow}weekly $(printf '%.0f' "$week_pct")%${reset}"
  [ -n "$branch" ] && append_part "${green}${branch}${reset}"
  [ -n "$approval_mode" ] && append_part "$approval_mode"
  [ -n "$version" ] && append_part "$version"
  printf '%s\n' "$parts"
}
