# OpenCode: скиллы, MCP и statusline

Управляемая конфигурация [OpenCode](https://opencode.ai): скиллы Qt,
Superpowers, planning-with-files и ru-text, MCP-сервер `qt-docs`, а также
TUI-плагин строки состояния с лимитами OpenAI, Kimi и OpenCode Go.

## Состав

| Путь | Назначение |
|---|---|
| `setup.sh` | установщик скиллов, Superpowers, MCP и LSP в `~/.config/opencode` |
| `opencode.json.managed` | managed-фрагмент: MCP `qt-docs` и LSP `clangd`; путь к Superpowers добавляет `setup.sh` |
| `skills/qt/qt-cmake-project` | официальный Qt-скилл для CMake-проектов |
| `skills/qt/qt-cpp-review` | официальный Qt-скилл ревью C++ |
| `skills/planning-with-files` | планирование через файлы, skill-only |
| `skills/local/ru-text` | локальный скилл качества русского текста |
| `vendor/superpowers` | Superpowers v7.0.2, полный OpenCode-плагин |
| `NOTICE.md` | версии, SHA и лицензии вендоренных материалов |
| `cli.json` | подключает TUI-плагин `./plugins/statusline` |
| `plugins/statusline/tui.tsx` | statusline: лимиты, отрисовка, `/limits` |

`service.json` и другие файлы с учётными данными в репозиторий не входят.

## Установка скиллов и MCP

```bash
make opencode
```

Скрипт `ai/opencode/setup.sh`:

- копирует скиллы в `~/.config/opencode/skills/<vendor>/`;
- копирует Superpowers в `~/.config/opencode/superpowers`;
- добавляет в `~/.config/opencode/opencode.json` сервер `qt-docs`, LSP
  `clangd` и абсолютный путь к плагину Superpowers, сохраняя остальные ключи;
- не трогает `cli.json`, `plugins/statusline`, `service.json` и
  `~/.claude/skills`.

Установка не требует сети: скиллы и Superpowers лежат в репозитории. Сеть нужна
только MCP `qt-docs` во время работы. `qt-docs` — публичный endpoint
`https://qt-docs-mcp.qt.io/mcp`; в конфиге стоит `"oauth": false`, потому что
сервер отвечает без авторизации. В логах при подключении возможны
предупреждения `Failed to open SSE stream: Conflict (HTTP 409)`: OpenCode
пробует SSE, затем переходит на streamable HTTP; соединение и оба инструмента
при этом работают.

`ru-text` намеренно ставится в `~/.config/opencode/skills/local/ru-text` и
перекрывает одноимённый личный скилл из `~/.claude/skills` (содержимое на
момент вендоринга совпадает).

`planning-with-files` установлен без нативного плагина: работают инструкции
скилла и его скрипты, но нет hooks, per-turn injection и gated mode.

## LSP clangd

В `opencode.json` включается встроенный LSP-сервер `clangd`:

```json
"lsp": {
  "clangd": {
    "command": ["clangd"],
    "extensions": [".c", ".cc", ".cpp", ".cxx", ".c++", ".h", ".hh", ".hpp", ".hxx", ".h++"]
  }
}
```

Нужен бинарник `clangd` из пакета `clang-tools-extra`: его ставит `make extras`
или `sudo dnf install clang-tools-extra`. Без `clangd` LSP не запускается,
остальная конфигурация работает. Для точной диагностики CMake-проект лучше
конфигурировать с `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`.

## Проверка и откат

```bash
make opencode-check
opencode mcp list
```

Коды `--check`: `0` — всё совпадает, `1` — есть расхождения, `3` — ничего не
установлено. `make doctor` показывает состояние OpenCode, но код `3` не считает
ошибкой.

```bash
./ai/opencode/setup.sh --force    # заменить конфликтующие каталоги/ключи
./ai/opencode/setup.sh --remove   # убрать только managed-часть
```

Перед заменой существующих файлов создаются копии
`*.linux-settings-backup.<дата>`. Пользовательские ключи `opencode.json` и
личные скиллы не удаляются.

## Statusline

Плагин statusline ставится отдельно, вручную; `setup.sh` его не изменяет.

1. Скопировать плагин:

   ```bash
   mkdir -p ~/.config/opencode/plugins
   cp -r ai/opencode/plugins/statusline ~/.config/opencode/plugins/
   ```

2. Подключить его в `~/.config/opencode/cli.json`. Если файла нет, можно
   скопировать пример:

   ```bash
   cp ai/opencode/cli.json ~/.config/opencode/cli.json
   ```

   Если `cli.json` уже существует, добавьте путь в массив `plugins`:

   ```json
   {
     "$schema": "https://opencode.ai/v2/cli.json",
     "plugins": ["./plugins/statusline"]
   }
   ```

3. Перезапустить OpenCode.

### Что показывает

- **OPENAI** — окна лимитов из `chatgpt.com/backend-api/wham/usage`
  (план и процент использования).
- **KIMI** — лимиты `kimi-code-plan` из `/usages` (5 часов и 30 дней).
- **GO** — лимиты OpenCode Go: 5 часов, 7 дней, 30 дней.

Используется активная учётная запись из локального сервера OpenCode.
Данные кэшируются на 60 секунд и обновляются раз в 30 секунд и после
успешного выполнения команды. Ширина строки подбирается под терминал:
сначала показываются все провайдеры с барами и временем сброса, затем
детали постепенно сокращаются. Для 30-дневных окон Kimi и OpenCode Go на
широком терминале в скобках выводится дата сброса (например, «29 дек.»).

Команда `/limits` (или палитра команд → «Usage limits») открывает подробную
таблицу по всем окнам с оставшимся временем до сброса.

## Обновление вендоров

Процедура описана в [`NOTICE.md`](NOTICE.md): склонировать апстрим, сверить
diff, скопировать нужные каталоги, обновить тег/SHA/лицензию, выполнить
`make opencode-check && make test`.

## Отложено

- `qt-qml` и `qt-qml-review` — после выбора Qt Quick/QML;
- `j4flmao/desktop-qt` — как дополнение для Qt Widgets.
