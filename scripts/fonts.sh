#!/usr/bin/env bash
#
# scripts/fonts.sh — ставит моноширинные Nerd Fonts в пользовательский каталог.
#
# Никакого sudo: шрифты распаковываются в ~/.local/share/fonts, затем
# обновляется кэш fontconfig. Архивы скачиваются с GitHub Releases и
# проверяются по SHA-256 из того же выпуска.
set -euo pipefail
umask 022

readonly FONT_ROOT="${XDG_DATA_HOME:-${HOME}/.local/share}/fonts"
readonly VERSION="${NERD_FONTS_VERSION:-v3.5.1}"
readonly BASE_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/${VERSION}"

# Семейство | архив Nerd Fonts | каталог установки | файл-маркер.
readonly FONT_FAMILIES=('CaskaydiaCove Nerd Font' 'JetBrainsMono Nerd Font')
readonly FONT_ARCHIVES=('CascadiaCode.zip' 'JetBrainsMono.zip')
readonly FONT_DIRS=('caskaydia-cove' 'jetbrains-mono')
readonly FONT_MARKERS=('CaskaydiaCoveNerdFont-Regular.ttf' 'JetBrainsMonoNerdFont-Regular.ttf')

FORCE=0
CHECK_ONLY=0
CHECKSUMS=''
DOWNLOADS=''

usage() {
   cat <<'EOF'
Использование: ./scripts/fonts.sh [--check | --force]

  --check  только показать, установлены ли шрифты; ничего не скачивать
  --force  переустановить шрифты, даже если семейство уже доступно

Без аргументов ставит отсутствующие шрифты в
${XDG_DATA_HOME:-~/.local/share}/fonts и обновляет кэш fontconfig.
Версию Nerd Fonts можно заменить: NERD_FONTS_VERSION=v3.5.1 make fonts.
Нужны curl, unzip, sha256sum и fc-cache; sudo не требуется.
EOF
}

die() {
   printf 'Ошибка: %s\n' "$*" >&2
   exit 1
}

say() {
   printf '%s\n' "$*"
}

font_installed() {
   local index=$1 families
   [[ -f ${FONT_ROOT}/${FONT_DIRS[$index]}/${FONT_MARKERS[$index]} ]] && return 0
   command -v fc-list >/dev/null 2>&1 || return 1
   # Отдельный вызов: grep -q закрывает канал и при pipefail ломает статус.
   families=$(fc-list : family 2>/dev/null) || return 1
   grep -Fq "${FONT_FAMILIES[$index]}" <<<"$families"
}

require_tools() {
   local tool
   for tool in curl unzip sha256sum; do
      command -v "$tool" >/dev/null 2>&1 ||
         die "не найдена $tool. Установите: sudo dnf install curl unzip coreutils"
   done
   command -v fc-cache >/dev/null 2>&1 ||
      die "не найдена fc-cache. Установите fontconfig: sudo dnf install fontconfig"
}

checksum_for() {
   local archive=$1 hash
   hash=$(awk -v name="$archive" '$2 == name { print $1; exit }' "$CHECKSUMS")
   [[ -n $hash ]] || die "в SHA-256.txt выпуска $VERSION нет файла $archive"
   printf '%s' "$hash"
}

install_font() {
   local index=$1
   local archive=${FONT_ARCHIVES[$index]}
   local dir="${FONT_ROOT}/${FONT_DIRS[$index]}"
   local marker=${FONT_MARKERS[$index]}
   local zip="${DOWNLOADS}/${archive}"
   local unpack="${DOWNLOADS}/${FONT_DIRS[$index]}"

   say "Скачивание ${archive} (${FONT_FAMILIES[$index]})…"
   curl -fL --retry 3 --connect-timeout 15 -o "$zip" "${BASE_URL}/${archive}" ||
      die "не удалось скачать $archive"

   local expected actual
   expected=$(checksum_for "$archive")
   actual=$(sha256sum "$zip" | awk '{print $1}')
   [[ $actual == "$expected" ]] ||
      die "контрольная сумма $archive не совпала: ожидалась $expected"

   mkdir -p "$unpack"
   unzip -q -o "$zip" -d "$unpack" || die "не удалось распаковать $archive"
   [[ -f ${unpack}/${marker} ]] || die "в $archive нет файла $marker"

   rm -rf -- "$dir"
   mkdir -p -- "$dir"
   find "$unpack" -maxdepth 1 -type f \( -name '*.ttf' -o -name '*.otf' \) \
      -exec cp -f -- {} "$dir/" \;
   [[ -f ${dir}/${marker} ]] || die "не удалось установить $marker в $dir"
   say "Установлено: $dir"
}

show_state() {
   local index result=0
   for index in "${!FONT_FAMILIES[@]}"; do
      if font_installed "$index"; then
         say "  установлен: ${FONT_FAMILIES[$index]}"
      else
         say "  отсутствует: ${FONT_FAMILIES[$index]}"
         result=1
      fi
   done
   return "$result"
}

main() {
   while (($# > 0)); do
      case $1 in
         --check) CHECK_ONLY=1 ;;
         --force) FORCE=1 ;;
         -h | --help | help)
            usage
            return 0
            ;;
         *)
            usage >&2
            return 2
            ;;
      esac
      shift
   done

   [[ -n ${HOME:-} ]] || die "не задан HOME"

   if ((CHECK_ONLY)); then
      show_state
      return
   fi

   local index install=0
   for index in "${!FONT_FAMILIES[@]}"; do
      if ((FORCE)) || ! font_installed "$index"; then
         install=1
         break
      fi
   done
   if ((install == 0)); then
      say "Шрифты уже установлены; изменений нет."
      return 0
   fi

   require_tools
   mkdir -p "$FONT_ROOT"

   DOWNLOADS=$(mktemp -d "${TMPDIR:-/tmp}/linux-settings-fonts.XXXXXX") ||
      die "не удалось создать временный каталог"
   trap 'rm -rf -- "$DOWNLOADS"' EXIT
   CHECKSUMS="${DOWNLOADS}/SHA-256.txt"

   say "Контрольные суммы Nerd Fonts ${VERSION}…"
   curl -fL --retry 3 --connect-timeout 15 -o "$CHECKSUMS" \
      "${BASE_URL}/SHA-256.txt" || die "не удалось скачать SHA-256.txt"

   for index in "${!FONT_FAMILIES[@]}"; do
      if ((FORCE)) || ! font_installed "$index"; then
         install_font "$index"
      else
         say "Уже установлен: ${FONT_FAMILIES[$index]}"
      fi
   done

   say "Обновление кэша fontconfig…"
   fc-cache -f "$FONT_ROOT" || die "fc-cache завершился с ошибкой"
   say "Готово. Выберите шрифт Nerd Font в настройках терминала."
}

main "$@"
