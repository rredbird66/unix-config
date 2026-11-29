#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
result=0

run_check() {
   local title=$1
   shift
   printf '\n%s\n' "$title"
   if ! "$@"; then
      result=1
   fi
}

opencode_check() {
   local rc
   if ./ai/opencode/setup.sh --check; then
      return 0
   else
      rc=$?
   fi
   # 3 — OpenCode-конфигурация ещё не установлена: это не ошибка.
   ((rc == 3)) && return 0
   return "$rc"
}

show_backups() {
   local path=$1 resolved
   local -a backups=("$path".linux-settings-backup.*)
   if [[ -L $path ]] && resolved=$(readlink -f -- "$path"); then
      backups+=("$resolved".linux-settings-backup.*)
   fi

   printf '%s:\n' "$path"
   if ((${#backups[@]})); then
      printf '  %s\n' "${backups[@]}"
   else
      printf '  резервных копий нет\n'
   fi
}

run_check 'Пакеты' ./scripts/packages.sh --check
run_check 'Bash и Starship' ./shell/setup.sh --check
run_check 'Vim' ./vim/setup.sh --check
run_check 'Шрифты' ./scripts/fonts.sh --check
run_check 'OpenCode' opencode_check
run_check 'GNOME' ./settings.sh status

printf '\nРезервные копии\n'
shopt -s nullglob
show_backups "$HOME/.bashrc"
show_backups "${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
show_backups "$HOME/.vimrc"
opencode_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
show_backups "$opencode_cfg/opencode.json"
for path in "$opencode_cfg"/skills/qt/* "$opencode_cfg"/skills/planning-with-files \
   "$opencode_cfg"/skills/local/* "$opencode_cfg"/superpowers; do
   [[ -e $path ]] && show_backups "$path"
done
exit "$result"
