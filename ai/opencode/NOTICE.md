# Сторонние скиллы и плагины

Развёртывание `ai/opencode/setup.sh` копирует перечисленные материалы
в `~/.config/opencode`. Обновление — только осознанным коммитом в этот
репозиторий; при вендоринге фиксируются тег и полный SHA коммита.

| Каталог | Источник | Версия | Лицензия |
|---|---|---|---|
| `skills/qt/qt-cmake-project` | https://github.com/TheQtCompanyRnD/agent-skills | `main` @ `dce029506599e3a01bd628d106b005b37c17f525` | BSD-3-Clause OR Qt Commercial, см. `skills/LICENSE-qt.md` |
| `skills/qt/qt-cpp-review` | https://github.com/TheQtCompanyRnD/agent-skills | `main` @ `dce029506599e3a01bd628d106b005b37c17f525` | BSD-3-Clause OR Qt Commercial, см. `skills/LICENSE-qt.md` |
| `skills/planning-with-files` | https://github.com/OthmanAdi/planning-with-files, вариант `.opencode/skills/planning-with-files` | `v3.29.3` @ `fcd8e8c6657043b540e92665af2dff56237aa221` | MIT, см. `skills/LICENSE-planning-with-files.md` |
| `skills/local/ru-text` | локальный скилл пользователя, `~/.claude/skills/ru-text` | без версии | лицензия в локальной копии не указана |
| `vendor/superpowers` | https://github.com/obra/superpowers | `v7.0.2` @ `22f0b463e7a5e579904dd6211a520321035526f7` | MIT, см. `vendor/superpowers/LICENSE` |

## Локальные изменения

Локальных правок в вендоренных файлах нет. `ru-text` скопирован как есть
из домашнего каталога пользователя. Для planning-with-files взят именно
skill-only вариант `.opencode/skills/planning-with-files`, а не корневой
`skills/planning-with-files` из того же тега.

## Обновление

1. Склонировать апстрим во временный каталог и сверить diff с текущей
   версией, особенно `SKILL.md`, скрипты и hooks.
2. Скопировать нужные каталоги в `ai/opencode/`.
3. Обновить таблицу выше: тег, SHA, дату, лицензию.
4. Выполнить `make opencode-check` и `make test`.
