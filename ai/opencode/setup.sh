#!/usr/bin/env bash
#
# ai/opencode/setup.sh — разворачивает скиллы, плагин Superpowers и MCP qt-docs
# для OpenCode. Ничего не удаляет вне управляемых каталогов и не трогает
# ~/.claude/skills, cli.json и service.json.
set -euo pipefail
umask 022

SELF_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
readonly SELF_DIR
readonly SKILLS_SRC="$SELF_DIR/skills"
readonly SUPERPOWERS_SRC="$SELF_DIR/vendor/superpowers"
readonly FRAGMENT="$SELF_DIR/opencode.json.managed"

readonly CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
readonly DST_SKILLS="$CFG_DIR/skills"
readonly DST_SUPERPOWERS="$CFG_DIR/superpowers"
readonly CONFIG="$CFG_DIR/opencode.json"
readonly CONFIG_JSONC="$CFG_DIR/opencode.jsonc"
readonly MARKER='.linux-settings-managed'
readonly STAMP=$(date +%Y%m%d-%H%M%S)

readonly MANAGED_SKILLS=(
   'qt/qt-cmake-project'
   'qt/qt-cpp-review'
   'planning-with-files'
   'local/ru-text'
)

FORCE=0
CHECK_ONLY=0
REMOVE=0

usage() {
   cat <<'EOF'
Использование: ./ai/opencode/setup.sh [--check | --force | --remove]

  (без флагов)  поставить или обновить скиллы, Superpowers, MCP qt-docs и LSP clangd
  --check       только сверить состояние: 0 — всё ok, 1 — расхождения,
                3 — ничего не установлено
  --force       заменить отличающиеся неуправляемые каталоги/ключи (с бэкапом)
  --remove      убрать только управляемые скиллы, Superpowers, qt-docs и clangd

Скрипт не трогает cli.json, plugins/statusline, service.json и ~/.claude/skills.
Сеть для установки не нужна; qt-docs MCP требует сеть только при работе.
EOF
}

die() {
   printf 'Ошибка: %s\n' "$*" >&2
   exit 1
}

say() {
   printf '%s\n' "$*"
}

warn() {
   printf 'Внимание: %s\n' "$*" >&2
}

dirs_equal() {
   local src=$1 dst=$2
   diff -rq --exclude="$MARKER" -- "$src" "$dst" >/dev/null 2>&1
}

backup_dir() {
   local path=$1 target n=1
   target="${path}.linux-settings-backup.${STAMP}"
   while [[ -e $target || -L $target ]]; do
      target="${path}.linux-settings-backup.${STAMP}.${n}"
      n=$((n + 1))
   done
   mv -- "$path" "$target"
   printf '%s' "$target"
}

install_tree() {
   local src=$1 dst=$2 label=$3 backup
   [[ -d $src ]] || die "не найден каталог-источник $src"

   if [[ -d $dst ]] && dirs_equal "$src" "$dst"; then
      [[ -f $dst/$MARKER ]] || touch "$dst/$MARKER"
      say "  уже установлено: $label"
      return 0
   fi

   if [[ -e $dst || -L $dst ]]; then
      if [[ ! -f $dst/$MARKER ]] && ((FORCE == 0)); then
         die "$dst уже существует и не управляется linux-settings. Запустите с --force"
      fi
      backup=$(backup_dir "$dst")
      say "  бэкап: $backup"
   fi

   mkdir -p -- "$(dirname -- "$dst")"
   cp -a -- "$src" "$dst"
   touch "$dst/$MARKER"
   say "  установлено: $label"
}

remove_tree() {
   local dst=$1 label=$2
   if [[ ! -e $dst && ! -L $dst ]]; then
      say "  отсутствует: $label"
      return 0
   fi
   if [[ ! -f $dst/$MARKER ]]; then
      warn "$dst не управляется linux-settings; оставлен"
      return 0
   fi
   rm -rf -- "$dst"
   rmdir -p --ignore-fail-on-non-empty -- "$(dirname -- "$dst")" 2>/dev/null || true
   say "  удалено: $label"
}

check_personal_skills() {
   local id base
   for id in qt-cmake-project qt-cpp-review planning-with-files; do
      for base in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
         [[ -e "$base/$id" ]] || continue
         if ((FORCE)); then
            warn "личный скилл $base/$id будет перекрыт managed-копией"
         else
            die "скилл $id уже есть в $base. OpenCode отдаст приоритет ~/.config; переименуйте личный скилл или запустите с --force"
         fi
      done
   done
}

check_json_target() {
   if [[ ! -f $CONFIG && -f $CONFIG_JSONC ]]; then
      die "есть $CONFIG_JSONC; перенесите настройки в opencode.json вручную (комментарии при слиянии не сохранятся)"
   fi
}

json_tool() {
   local mode=$1
   python3 - "$mode" "$CONFIG" "$FRAGMENT" "$DST_SUPERPOWERS" "$FORCE" "$STAMP" <<'PY'
import json
import os
import shutil
import sys

mode, config, fragment, plugin, force_arg, stamp = sys.argv[1:7]
force = force_arg == "1"


def fail(message):
    print(message, file=sys.stderr)
    sys.exit(2)


def load(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    except FileNotFoundError:
        return None
    except json.JSONDecodeError as error:
        fail(f"не удалось разобрать {path}: {error}")


def backup(path):
    target = f"{path}.linux-settings-backup.{stamp}"
    number = 1
    while os.path.exists(target):
        target = f"{path}.linux-settings-backup.{stamp}.{number}"
        number += 1
    shutil.copy2(path, target)
    return target


def write(path, data):
    tmp = f"{path}.linux-settings.{os.getpid()}.tmp"
    with open(tmp, "w", encoding="utf-8") as handle:
        json.dump(data, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    os.replace(tmp, path)


managed = load(fragment)
if managed is None:
    fail(f"не найден {fragment}")
qt_docs = managed["mcp"]["servers"]["qt-docs"]
clangd = managed["lsp"]["clangd"]
jsonc = config[:-5] + ".jsonc"
data = load(config)

if mode == "install":
    if data is None and os.path.exists(jsonc):
        fail(
            f"есть {jsonc}; перенесите настройки в opencode.json вручную "
            "(комментарии при слиянии не сохранятся)"
        )
    if data is None:
        data = {"$schema": "https://opencode.ai/config.json"}
    if not isinstance(data, dict):
        fail(f"{config}: ожидался объект JSON")

    changed = False
    if "$schema" not in data:
        data["$schema"] = "https://opencode.ai/config.json"
        changed = True

    mcp = data.setdefault("mcp", {})
    if not isinstance(mcp, dict):
        if not force:
            fail("opencode.json: mcp должен быть объектом; запустите с --force")
        mcp = {}
        data["mcp"] = mcp
        changed = True
    servers = mcp.setdefault("servers", {})
    if not isinstance(servers, dict):
        if not force:
            fail("opencode.json: mcp.servers должен быть объектом; запустите с --force")
        servers = {}
        mcp["servers"] = servers
        changed = True

    current = servers.get("qt-docs")
    if current is None:
        servers["qt-docs"] = qt_docs
        changed = True
    elif current != qt_docs:
        if not force:
            fail(
                "конфликт mcp.servers.qt-docs:\n"
                f"  сейчас:  {json.dumps(current, ensure_ascii=False)}\n"
                f"  managed: {json.dumps(qt_docs, ensure_ascii=False)}\n"
                "Запустите с --force, чтобы заменить."
            )
        servers["qt-docs"] = qt_docs
        changed = True

    lsp = data.setdefault("lsp", {})
    if not isinstance(lsp, dict):
        if not force:
            fail("opencode.json: lsp должен быть объектом; запустите с --force")
        lsp = {}
        data["lsp"] = lsp
        changed = True

    current = lsp.get("clangd")
    if current is None:
        lsp["clangd"] = clangd
        changed = True
    elif current != clangd:
        if not force:
            fail(
                "конфликт lsp.clangd:\n"
                f"  сейчас:  {json.dumps(current, ensure_ascii=False)}\n"
                f"  managed: {json.dumps(clangd, ensure_ascii=False)}\n"
                "Запустите с --force, чтобы заменить."
            )
        lsp["clangd"] = clangd
        changed = True

    plugins = data.setdefault("plugins", [])
    if not isinstance(plugins, list):
        if not force:
            fail("opencode.json: plugins должен быть массивом; запустите с --force")
        plugins = []
        data["plugins"] = plugins
        changed = True
    if plugin not in plugins:
        plugins.append(plugin)
        changed = True

    if changed:
        if os.path.exists(config):
            print(f"  бэкап: {backup(config)}")
        write(config, data)
        print("  opencode.json обновлён")
    else:
        print("  opencode.json уже актуален")

elif mode == "check":
    if data is None:
        print("  отсутствует: opencode.json")
        sys.exit(3)
    mcp = data.get("mcp")
    servers = mcp.get("servers", {}) if isinstance(mcp, dict) else {}
    lsp = data.get("lsp")
    plugins = data.get("plugins", [])
    has_docs = isinstance(servers, dict) and "qt-docs" in servers
    has_lsp = isinstance(lsp, dict) and "clangd" in lsp
    has_plugin = isinstance(plugins, list) and plugin in plugins
    if not has_docs and not has_lsp and not has_plugin:
        print("  отсутствуют: qt-docs, clangd и Superpowers в opencode.json")
        sys.exit(3)
    ok = True
    if not isinstance(servers, dict) or servers.get("qt-docs") != qt_docs:
        print("  отличается: mcp.servers.qt-docs")
        ok = False
    if not isinstance(lsp, dict) or lsp.get("clangd") != clangd:
        print("  отличается: lsp.clangd")
        ok = False
    if not has_plugin:
        print("  отличается: plugins (нет записи Superpowers)")
        ok = False
    if ok:
        print("  ok: opencode.json (qt-docs, clangd, Superpowers)")
        sys.exit(0)
    sys.exit(1)

elif mode == "remove":
    if data is None:
        sys.exit(0)
    if not isinstance(data, dict):
        fail(f"{config}: ожидался объект JSON")
    changed = False

    mcp = data.get("mcp")
    servers = mcp.get("servers") if isinstance(mcp, dict) else None
    if isinstance(servers, dict):
        if servers.get("qt-docs") == qt_docs:
            del servers["qt-docs"]
            changed = True
            if not servers:
                mcp.pop("servers", None)
            if not mcp:
                data.pop("mcp", None)
        elif "qt-docs" in servers:
            print("  mcp.servers.qt-docs отличается от managed; оставлен", file=sys.stderr)

    lsp = data.get("lsp")
    if isinstance(lsp, dict):
        if lsp.get("clangd") == clangd:
            del lsp["clangd"]
            changed = True
            if not lsp:
                data.pop("lsp", None)
        elif "clangd" in lsp:
            print("  lsp.clangd отличается от managed; оставлен", file=sys.stderr)

    plugins = data.get("plugins")
    if isinstance(plugins, list) and plugin in plugins:
        data["plugins"] = [entry for entry in plugins if entry != plugin]
        changed = True

    if changed:
        print(f"  бэкап: {backup(config)}")
        write(config, data)
        print("  opencode.json обновлён")
PY
}

check_all() {
   local rel src dst present=0 missing=0 drift=0 rc

   for rel in "${MANAGED_SKILLS[@]}"; do
      src="$SKILLS_SRC/$rel"
      dst="$DST_SKILLS/$rel"
      if [[ -d $dst ]]; then
         present=1
         if dirs_equal "$src" "$dst"; then
            say "  ok: $rel"
         else
            say "  отличается: $rel"
            drift=1
         fi
      else
         say "  отсутствует: $rel"
         missing=1
      fi
   done

   if [[ -d $DST_SUPERPOWERS ]]; then
      present=1
      if dirs_equal "$SUPERPOWERS_SRC" "$DST_SUPERPOWERS"; then
         say "  ok: superpowers"
      else
         say "  отличается: superpowers"
         drift=1
      fi
   else
      say "  отсутствует: superpowers"
      missing=1
   fi

   if json_tool check; then
      :
   else
      rc=$?
      case $rc in
         3) missing=1 ;;
         *) drift=1 ;;
      esac
   fi

   ((drift)) && return 1
   ((present == 0)) && return 3
   ((missing)) && return 1
   return 0
}

remove_all() {
   local rel
   say "Удаление управляемой конфигурации OpenCode…"
   for rel in "${MANAGED_SKILLS[@]}"; do
      remove_tree "$DST_SKILLS/$rel" "$rel"
   done
   remove_tree "$DST_SUPERPOWERS" "superpowers"
   if [[ -f $CONFIG ]]; then
      json_tool remove
   else
      say "  отсутствует: opencode.json"
   fi
   say "Готово."
}

main() {
   while (($# > 0)); do
      case $1 in
         --check) CHECK_ONLY=1 ;;
         --force) FORCE=1 ;;
         --remove) REMOVE=1 ;;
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
   [[ -d $SKILLS_SRC ]] || die "не найден каталог скиллов $SKILLS_SRC"
   [[ -d $SUPERPOWERS_SRC ]] || die "не найден вендор Superpowers $SUPERPOWERS_SRC"
   [[ -f $FRAGMENT ]] || die "не найден $FRAGMENT"
   command -v python3 >/dev/null 2>&1 ||
      die "не найден python3. Установите: sudo dnf install python3"

   if command -v opencode >/dev/null 2>&1; then
      local version
      version=$(opencode --version 2>/dev/null | head -1 || true)
      version=${version#opencode }
      case $version in
         v2.* | 2.*) ;;
         '') warn "не удалось определить версию OpenCode" ;;
         *) warn "проверялась версия OpenCode 2.x, найдена: $version" ;;
      esac
   else
      warn "opencode не найден в PATH; конфигурация будет записана без проверки"
   fi

   if ! command -v clangd >/dev/null 2>&1; then
      warn "clangd не найден; LSP clangd не запустится. Установите: make extras (clang-tools-extra) или sudo dnf install clang-tools-extra"
   fi

   if [[ -f $CONFIG && -f $CONFIG_JSONC ]]; then
      warn "есть и opencode.json, и opencode.jsonc; OpenCode читает оба файла, ключи из jsonc могут перекрывать managed-настройки"
   fi

   if ((REMOVE)); then
      remove_all
      return 0
   fi

   if ((CHECK_ONLY)); then
      say "Проверка конфигурации OpenCode…"
      check_all
      return
   fi

   check_personal_skills
   check_json_target

   say "Установка скиллов, MCP и LSP OpenCode…"
   for rel in "${MANAGED_SKILLS[@]}"; do
      install_tree "$SKILLS_SRC/$rel" "$DST_SKILLS/$rel" "$rel"
   done
   install_tree "$SUPERPOWERS_SRC" "$DST_SUPERPOWERS" "superpowers"

   mkdir -p -- "$CFG_DIR"
   json_tool install

   say "Готово. Проверка: ./ai/opencode/setup.sh --check; MCP: opencode mcp list; LSP: clangd --version"
}

main "$@"
