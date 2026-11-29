#!/usr/bin/env bash
#
# tests/opencode.sh — проверяет ai/opencode/setup.sh в изолированном HOME.
# Сеть и бинарник opencode не нужны.
set -euo pipefail

SELF_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_DIR=$(cd -- "$SELF_DIR/.." && pwd)
readonly SELF_DIR REPO_DIR
readonly SETUP="$REPO_DIR/ai/opencode/setup.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/linux-settings-opencode.XXXXXX")
trap 'rm -rf -- "$TMP"' EXIT

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$HOME/.config"
readonly CFG="$XDG_CONFIG_HOME/opencode"
readonly SKILLS=(qt/qt-cmake-project qt/qt-cpp-review planning-with-files local/ru-text)

PASS=0

ok() {
   PASS=$((PASS + 1))
   printf 'ok %d: %s\n' "$PASS" "$*"
}

fail() {
   printf 'FAIL: %s\n' "$*" >&2
   exit 1
}

run_setup() {
   "$SETUP" "$@" >/dev/null 2>&1
}

assert_json() {
   python3 - "$@" <<'PY'
import json
import sys

path, plugin = sys.argv[1:3]
data = json.load(open(path, encoding="utf-8"))
servers = data["mcp"]["servers"]
docs = servers["qt-docs"]
assert docs["url"] == "https://qt-docs-mcp.qt.io/mcp", docs
assert docs["type"] == "remote", docs
assert docs["oauth"] is False, docs
assert plugin in data["plugins"], data.get("plugins")
lsp = data["lsp"]["clangd"]
assert lsp["command"] == ["clangd"], lsp
assert ".cpp" in lsp["extensions"], lsp
PY
}

mkdir -p "$CFG"

# cli.json и statusline не должны меняться.
printf '%s\n' '{"plugins":["./plugins/statusline"]}' >"$CFG/cli.json"
cli_sum=$(sha256sum "$CFG/cli.json" | awk '{print $1}')

run_setup || fail "чистая установка"

for rel in "${SKILLS[@]}"; do
   [[ -f "$CFG/skills/$rel/SKILL.md" ]] || fail "не установлен скилл $rel"
done
[[ -f "$CFG/superpowers/index.js" ]] || fail "не установлен Superpowers"
[[ -f "$CFG/superpowers/.opencode/plugins/superpowers.js" ]] || fail "в Superpowers нет OpenCode-плагина"
assert_json "$CFG/opencode.json" "$CFG/superpowers" || fail "неверный opencode.json"
ok "чистая установка: скиллы, Superpowers, qt-docs"

run_setup --check || fail "--check после установки"
ok "--check возвращает 0"

before=$(find "$CFG" -name '*.linux-settings-backup.*' | wc -l)
run_setup || fail "повторная установка"
after=$(find "$CFG" -name '*.linux-settings-backup.*' | wc -l)
[[ $before -eq $after ]] || fail "повторная установка создала бэкапы"
ok "повторная установка идемпотентна"

# Дрейф установленного файла: --check = 1, повторная установка чинит.
printf '\nDRIFT\n' >>"$CFG/skills/qt/qt-cpp-review/SKILL.md"
set +e
run_setup --check >/dev/null 2>&1
rc=$?
set -e
[[ $rc -eq 1 ]] || fail "--check после дрейфа вернул $rc, ожидался 1"
run_setup || fail "установка после дрейфа"
run_setup --check || fail "--check после починки дрейфа"
ok "дрейф обнаружен и починен"

# Пользовательские ключи и чужие plugins сохраняются.
python3 - "$CFG/opencode.json" <<'PY'
import json
import sys

path = sys.argv[1]
data = json.load(open(path, encoding="utf-8"))
data["model"] = "test/model"
data["plugins"].append("/tmp/user-plugin")
with open(path, "w", encoding="utf-8") as handle:
    json.dump(data, handle)
PY
run_setup || fail "установка поверх пользовательского конфига"
python3 - "$CFG/opencode.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["model"] == "test/model", data
assert "/tmp/user-plugin" in data["plugins"], data
PY
ok "чужие ключи opencode.json сохранены"

# Конфликт qt-docs без --force.
python3 - "$CFG/opencode.json" <<'PY'
import json
import sys

path = sys.argv[1]
data = json.load(open(path, encoding="utf-8"))
data["mcp"]["servers"]["qt-docs"]["url"] = "https://wrong.example/mcp"
with open(path, "w", encoding="utf-8") as handle:
    json.dump(data, handle)
PY
if run_setup; then
   fail "конфликт qt-docs принят без --force"
fi
grep -q 'wrong.example' "$CFG/opencode.json" || fail "конфликтующий qt-docs изменён"
ok "конфликт qt-docs отклонён"

run_setup --force || fail "--force не заменил qt-docs"
assert_json "$CFG/opencode.json" "$CFG/superpowers" || fail "--force не вернул managed qt-docs"
ok "--force заменяет qt-docs"

# Конфликт lsp.clangd без --force.
python3 - "$CFG/opencode.json" <<'PY'
import json
import sys

path = sys.argv[1]
data = json.load(open(path, encoding="utf-8"))
data["lsp"]["clangd"]["command"] = ["clangd", "--wrong"]
with open(path, "w", encoding="utf-8") as handle:
    json.dump(data, handle)
PY
if run_setup; then
   fail "конфликт lsp.clangd принят без --force"
fi
python3 - "$CFG/opencode.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["lsp"]["clangd"]["command"] == ["clangd", "--wrong"], data
PY
run_setup --force || fail "--force не заменил lsp.clangd"
assert_json "$CFG/opencode.json" "$CFG/superpowers" || fail "--force не вернул managed lsp.clangd"
ok "--force заменяет lsp.clangd"

# Удаление управляемой части.
run_setup --remove || fail "--remove"
for rel in "${SKILLS[@]}"; do
   [[ ! -e "$CFG/skills/$rel" ]] || fail "после --remove остался $rel"
done
[[ ! -e "$CFG/superpowers" ]] || fail "после --remove остался Superpowers"
python3 - "$CFG/opencode.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
assert "qt-docs" not in data.get("mcp", {}).get("servers", {}), data
assert "clangd" not in data.get("lsp", {}), data
assert not any(str(item).endswith("/superpowers") for item in data.get("plugins", [])), data
assert data["model"] == "test/model", data
assert "/tmp/user-plugin" in data["plugins"], data
PY
[[ "$(sha256sum "$CFG/cli.json" | awk '{print $1}')" == "$cli_sum" ]] ||
   fail "cli.json изменён"
ok "--remove удаляет только managed"

set +e
run_setup --check >/dev/null 2>&1
rc=$?
set -e
[[ $rc -eq 3 ]] || fail "--check без managed-компонентов вернул $rc, ожидался 3"
ok "--check без managed-компонентов возвращает 3"

# Чужой каталог с тем же путём не перезаписывается без --force.
ALT="$TMP/foreign-home"
mkdir -p "$ALT/.config/opencode/skills/qt/qt-cpp-review"
printf '%s\n' '---' 'name: foreign' 'description: foreign' '---' >"$ALT/.config/opencode/skills/qt/qt-cpp-review/SKILL.md"
if HOME="$ALT" XDG_CONFIG_HOME="$ALT/.config" "$SETUP" >/dev/null 2>&1; then
   fail "установка перезаписала чужой каталог без --force"
fi
[[ ! -e "$ALT/.config/opencode/skills/qt/qt-cpp-review/.linux-settings-managed" ]] ||
   fail "чужой каталог помечен как managed"
ok "чужой каталог защищён от перезаписи"

# Только opencode.jsonc: отказ до копирования, без частичной установки.
JSONC="$TMP/jsonc-home"
mkdir -p "$JSONC/.config/opencode"
printf '%s\n' '{}' >"$JSONC/.config/opencode/opencode.jsonc"
if HOME="$JSONC" XDG_CONFIG_HOME="$JSONC/.config" "$SETUP" >/dev/null 2>&1; then
   fail "установка не отказалась при наличии только opencode.jsonc"
fi
[[ ! -e "$JSONC/.config/opencode/skills" ]] ||
   fail "при отказе из-за jsonc осталась частичная установка"
ok "jsonc-only отклоняется до частичной установки"

# Личный скилл с тем же ID не должен молча перекрываться.
mkdir -p "$HOME/.claude/skills/qt-cpp-review"
printf '%s\n' '---' 'name: personal' 'description: personal' '---' >"$HOME/.claude/skills/qt-cpp-review/SKILL.md"
if run_setup; then
   fail "установка перекрыла личный скилл без --force"
fi
rm -rf "$HOME/.claude/skills/qt-cpp-review"
run_setup || fail "установка после устранения конфликта"
run_setup --check || fail "--check после повторной установки"
ok "личные скиллы защищены"

printf '\nВсе проверки OpenCode пройдены (%d).\n' "$PASS"
