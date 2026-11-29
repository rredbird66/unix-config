# linux-settings

Локальные настройки для **Fedora Workstation 45**, **GNOME Wayland** и терминала
**Ptyxis**. Репозиторий объединяет прежнюю историю `unix-config` (Bash, Vim,
SSH-пример, Oh My Posh) с настройками GNOME. Всё разворачивается обычным
пользователем; `sudo` нужен только для установки RPM и настройки Docker.

Удалённый репозиторий: [`rredbird66/unix-config`](https://github.com/rredbird66/unix-config).

## Состав

| Путь | Назначение |
|---|---|
| `settings.sh` | GNOME: переключение раскладки `Alt+Shift` и ярлык `Alt+T` для Ptyxis |
| `shell/` | Starship и интеграция `fzf` и `zoxide` с интерактивным Bash |
| `shell/bashrc.example` | исторический `.bashrc` из `unix-config` (для поиска старых строк Oh My Posh) |
| `shell/legacy/` | старая тема Oh My Posh, сохранена для восстановления prompt |
| `vim/` | конфигурация Vim и её установка в `~/.vimrc` |
| `ai/opencode/` | скиллы Qt, Superpowers, planning-with-files и ru-text, MCP qt-docs и TUI-плагин statusline |
| `ssh/config.example` | безопасный пример `~/.ssh/config`, автоматически не устанавливается |
| `Makefile` | команды `make help/setup/packages/shell/vim/...` |
| `scripts/` | меню `make setup`, установка пакетов и шрифтов, диагностика и отчёт о состоянии батареи |
| `tests/gnome.sh` | проверки `settings.sh` в изолированном профиле |
| `tests/opencode.sh` | проверки `ai/opencode/setup.sh` в изолированном профиле |
| `manuals/` | шпаргалки по Bash, Git, SSH, утилитам, Vim, архивам, системе и контейнерам |

## Шпаргалки

- [Bash: файлы, процессы и сеть](manuals/linux.md)
- [Git: ежедневная работа](manuals/git.md)
- [SSH и scp: вход и копирование](manuals/ssh.md)
- [Терминальные утилиты: поиск, навигация и мониторы](manuals/utilities.md)
- [Vim: основные команды и управление](manuals/vim.md)
- [Архивы: tar, ZIP и ar](manuals/archives.md)
- [Системное администрирование: пакеты, диски, службы и безопасность](manuals/system.md)
- [Контейнеры: Podman и Docker](manuals/containers.md)

## Зависимости

Обязательные RPM: `vim-enhanced`, `mc`, `htop`. Их проверяет и при необходимости
ставит `make packages`.

Для работы скриптов нужны обычные утилиты Fedora: `bash`, `coreutils`, `curl`,
`tar`, `flock` (`util-linux`), `gsettings` (`glib2`) и `ptyxis`. Для проверки
SSH-примера нужен пакет `openssh-clients`. Для `make fonts` дополнительно нужны
`unzip` и `fontconfig` (`fc-cache`, `fc-list`); оба обычно уже стоят в Fedora
Workstation.

Для интерактивного `make setup` дополнительно нужен `dialog` — штатный RPM
Fedora. Он не входит в базовый или дополнительный набор и **не ставится
автоматически**:

```bash
sudo dnf install dialog
```

Без `dialog` или без настоящего терминала `make setup` ничего не меняет и
предлагает отдельные цели: `make packages`, `make extras`, `make shell`,
`make vim`, `make apply`.

`make extras` устанавливает только недостающие пакеты из дополнительного набора:

| Пакет | Для чего |
|---|---|
| `ripgrep` | поиск по содержимому файлов (`rg`) |
| `fd-find` | поиск файлов по имени (`fd`) |
| `fzf` | интерактивный поиск, в том числе по истории Bash |
| `zoxide` | переход в часто посещаемые каталоги командой `z` |
| `btop` | монитор процессов, дисков и сети |
| `tmux` | терминальные сессии, к которым можно вернуться после разрыва SSH |
| `clang-tools-extra` | `clangd` для LSP в OpenCode |
| `docker-ce` | Docker Engine из официального репозитория Docker |

Дополнительный набор ставится отдельно от `make packages`. Если нужен один
пакет, его можно установить обычным `dnf install`. Для Docker используйте
`make setup`, `make extras` или [ручную установку](manuals/containers.md#docker).

Yazi не требует COPR: скачайте официальный архив из GitHub Releases
<https://github.com/sxyazi/yazi/releases>, распакуйте и положите `yazi`/`ya` в
`~/.local/bin` или другой каталог из `PATH`. Сторонний репозиторий подключается
только для Docker.

## Быстрый старт

```bash
# Из корня клона репозитория:
make                 # справка; цель по умолчанию — help
make setup           # интерактивное меню по категориям (нужен dialog и TTY)
make packages        # проверить/поставить vim-enhanced, mc, htop
make extras          # дополнительно: поиск, навигация, btop, tmux, clangd и Docker
make shell           # Starship + блок в ~/.bashrc, без sudo
make vim             # установить ~/.vimrc, если его ещё нет
make fonts           # Nerd Fonts Caskaydia Cove и JetBrains Mono в ~/.local/share/fonts
make opencode        # скиллы Qt/Superpowers/planning/ru-text и MCP qt-docs для OpenCode
make status          # ./settings.sh status, только чтение
make apply           # GNOME: Alt+Shift и Alt+T, без sudo
make undo            # откатить только изменения settings.sh
make battery         # показать текущие данные батареи
make doctor          # проверить пакеты, конфиги и состояние GNOME
make test            # прогнать тесты GNOME в изолированном профиле
```

`make shell`, `make vim`, `make fonts`, `make opencode`, `make apply` и
`make undo` меняют файлы в `$HOME` или настройки GNOME. `make setup` тоже может
их изменить, но только после итогового подтверждения и только для отмеченных
пунктов. `make status`, `make help`, `make battery`, `make doctor`,
`make shell-check`, `make vim-check`, `make fonts-check`, `make opencode-check`
и `make check` не меняют пользовательские настройки.
`make test` пишет только во временный профиль.

## RPM-пакеты

`make packages` и `make extras` вызывают `scripts/packages.sh` со своим набором:

1. проверяет каждый пакет через `rpm -q`;
2. уже установленные пакеты не трогает;
3. если всё есть, завершает работу без `sudo` и без вопросов;
4. для обычных RPM запускает **один** `sudo dnf install <только отсутствующие>`.
   DNF показывает транзакцию и запрашивает подтверждение;
5. Docker ставит отдельно: при необходимости подключает официальный
   репозиторий, устанавливает пакеты Engine и включает службу `docker`.
   Файл уже настроенного репозитория не перезаписывается.

`scripts/packages.sh` также отдаёт машиночитаемый список пакетов для меню
(`--list-rpm`) и принимает явно выбранный набор (`--install-selected`). Поэтому
список разрешённых RPM и код установки существуют в одном месте; меню не
дублирует установку.

Другие команды репозитория `sudo` не используют.

## Интерактивное меню: make setup

`make setup` запускается в настоящем терминале и показывает главное меню с
четырьмя категориями:

- **Базовые пакеты** — `vim-enhanced`, `mc`, `htop`;
- **Дополнительные утилиты** — `ripgrep`, `fd-find`, `fzf`, `zoxide`, `btop`,
  `tmux`, Docker Engine;
- **Настройки** — Starship и Bash, конфиг Vim, Nerd Fonts, GNOME
  `Alt+Shift`/`Alt+T`;
- **AI: OpenCode** — скиллы Qt, Superpowers, planning-with-files, ru-text и
  MCP qt-docs.

В категории пробел отмечает пункт, Enter сохраняет выбор и возвращается в
главное меню. «Назад» или Esc отменяет только правки текущего захода: прежние
отметки категории сохраняются. Выбор живёт только до выхода из `make setup`;
при повторном входе в категорию отмеченные пункты снова видны. Выход или Esc в
главном меню ничего не применяет.

По умолчанию отмечены только **отсутствующие базовые RPM**. Уже установленные
пакеты подписаны в описании и повторно не ставятся. Дополнительные утилиты,
действия с конфигами и GNOME по умолчанию не отмечены. Пункт `vim-enhanced`
означает только установку пакета и не меняет `~/.vimrc`: конфиг Vim выбирается
отдельным пунктом. Если у пользователя уже есть другой `~/.vimrc`, меню это
показывает и не передаёт `--replace`; явная замена остаётся отдельной командой
`./vim/setup.sh --replace`.

Пункт **«Применить выбранное (N)»** сначала показывает короткую сводку только
отмеченных пунктов, сгруппированную по категориям. По умолчанию выделена
кнопка «Вернуться»; чтобы продолжить, выберите «Применить». До подтверждения
не выполняется ни установка, ни изменение конфигов; проверки статуса только
читают данные.

После подтверждения:

1. обычные RPM устанавливаются одной транзакцией, только если их не хватает.
   Если выбран Docker Engine, он устанавливается отдельно из репозитория
   Docker. DNF показывает транзакции и спрашивает подтверждение;
2. при отмене или ошибке DNF меню останавливается и не запускает действия с
   конфигами;
3. затем только выбранные действия выполняются обычным пользователем через
   `shell/setup.sh`, `vim/setup.sh` и `settings.sh apply`, без `sudo`.

Статусы Starship/Bash и Vim меню получает через существующие `--check`; статус
GNOME намеренно не разбирается из человекочитаемого вывода. Выбор пакета не
включает автоматически соответствующее действие с конфигом.

`dialog` нужно установить вручную (см. «Зависимости»); меню не устанавливает
его как системное изменение. Коды выхода `scripts/setup.sh`: `0` — выбранное
применено или пользователь штатно отменил меню, `1` — ошибка (нет
`dialog`/TTY, сбой DNF, настройки или `dialog`), `2` — неизвестный аргумент.
Сам `make` при ошибке рецепта сообщает свой код `2`, поэтому при проверке
надёжнее смотреть на сообщение и код скрипта.

## Диагностика

`make doctor` показывает наличие базовых и дополнительных RPM, проверяет
установку Starship, конфиг Vim, шрифты и конфигурацию OpenCode, выводит
состояние `Alt+Shift` и `Alt+T` и пути к резервным копиям `.bashrc`,
`starship.toml`, `.vimrc` и `opencode.json`. При проблеме он
продолжает остальные проверки и возвращает ненулевой код, если отсутствует
базовый пакет или одна из проверок завершилась ошибкой. Отсутствующие
дополнительные пакеты и неустановленный OpenCode указаны для справки.

## Shell: Starship вместо Oh My Posh

`make shell` (или `./shell/setup.sh`):

- ставит **Starship 1.27.0** из официального GitHub Release в `~/.local/bin`,
  без `sudo`;
- для x86_64 использует `starship-x86_64-unknown-linux-gnu.tar.gz` с SHA-256
  `3b94758850901717eb36aa1b53f8492c1322506ec6d41273bc6151e79ed8e4a1`;
- для aarch64 использует `starship-aarch64-unknown-linux-musl.tar.gz` с SHA-256
  `341f5cbf24699fa0b27ec88965ad25f862ea09e15d35a543fd6ffdff1d2aa00d`;
- для других архитектур выдаёт понятную ошибку;
- скачивает архив только если рабочего бинарника нужной версии нет; проверенный
  архив кешируется в `${XDG_CACHE_HOME:-~/.cache}/linux-settings/`;
- **проверяет SHA-256 до распаковки** и устанавливает бинарник атомарно. При
  ошибке скачивания, хеша или распаковки существующий рабочий бинарник не
  затрагивается;
- записывает конфиг в `${XDG_CONFIG_HOME:-~/.config}/starship.toml`, если файла
  нет или он совпадает. Чужой отличающийся TOML не перезаписывается молча:
  скрипт останавливается до установки бинарника и правки `.bashrc`. Явная замена:
  `./shell/setup.sh --force-config` (с резервной копией);
- добавляет в `~/.bashrc` управляемый блок между
  `# >>> linux-settings starship >>>` и `# <<< linux-settings starship <<<`.
  Блок срабатывает только в интерактивном Bash при наличии бинарника и доступного
  конфига. Он добавляет `~/.local/bin` в `PATH`, если его там ещё нет, и запускает
  установленный бинарник. Явно заданный `STARSHIP_CONFIG` сохраняется;
- сохраняет остальные строки и локальные правки `.bashrc`, перед записью делает
  копию `~/.bashrc.linux-settings-backup.<дата-время>`;
- удаляет только **точные** строки инициализации Oh My Posh из исторического
  `shell/bashrc.example`. Похожие, но изменённые строки не удаляются — скрипт
  предупреждает о них;
- повторный запуск ничего не меняет; `--check` проверяет бинарник, конфиг и блок
  без записи.

После `make extras` и `make shell` в новом интерактивном Bash:

- `Ctrl+R` ищет по истории через `fzf`. Уже загруженная интеграция `fzf`
  сохраняется. Дополнительные сочетания `Ctrl+T` и `Alt+C` по умолчанию
  не включаются, если для них не заданы команды;
- `z <часть имени>` переходит в посещённый каталог через `zoxide`, а `zi`
  открывает интерактивный выбор. Если `z` или `zi` уже используются,
  пользовательские команды сохраняются.

При отсутствии `fzf` или `zoxide` Bash пропускает соответствующую интеграцию.

### Конфиг Starship

`shell/starship.toml` задаёт подсказку в две строки: каталог, ветка Git, активное
Python venv и индикатор ошибки. Используются обычные символы (`>`, `!`), Nerd Font
не требуется. Цвет ошибки — красный `!`, успешный ввод — зелёный `>`.

### Проверка и восстановление старого prompt

```bash
make shell
make shell-check
exec bash -l          # или открыть новый терминал
starship --version    # starship 1.27.0
```

Проверьте: строка с каталогом и ветвью Git, затем вторая строка с `>`; после
неудачной команды (`false`) символ становится красным `!`; в активированном venv
появляется `venv:...`.

Старые `~/.oh_my_posh/oh-my-posh` и `~/.poshthemes/` скрипт **не удаляет**. Чтобы
вернуть старый prompt:

1. восстановите `.bashrc` из резервной копии или удалите управляемый блок Starship;
2. если после этого строка Oh My Posh отсутствует, верните её из `shell/bashrc.example`:
   `eval "$(~/.oh_my_posh/oh-my-posh --init --shell bash --config ~/.poshthemes/paradox.omp.json)"`;
3. при необходимости снова положите тему из `shell/legacy/paradox.omp.json` в
   `~/.poshthemes/`.

## Vim

`make vim` (или `./vim/setup.sh`):

- записывает `vim/vimrc` в `~/.vimrc`, если пользовательского файла ещё нет;
- если файл уже совпадает, ничего не меняет и не создаёт лишних копий;
- для замены другого `~/.vimrc` требуется `./vim/setup.sh --replace`. Перед
  заменой создаётся резервная копия, путь к ней скрипт выводит в терминале;
- сохраняет симлинк `~/.vimrc`, записывая в его цель;
- при первом запуске Vim сам скачивает менеджер `vim-plug` и плагины
  `NERDTree`, `nerdtree-git-plugin`, `lightline`, `awesome-vim-colorschemes`
  и `vim-devicons` (нужен интернет; без сети конфигурация работает на
  встроенной теме);
- иконки `vim-devicons` и git-статусы в дереве требуют Nerd Font — его ставит
  `make fonts`, в терминале нужно выбрать `Caskaydia Cove Nerd Font` или
  `JetBrainsMono Nerd Font`;
- тема `solarized8` из набора, запасные — `habamax` и `default`;
- `<leader>n` открывает дерево файлов, `<leader>N` показывает в дереве текущий
  файл (leader по умолчанию — `\`);
- включает нумерацию строк, отступы четырьмя пробелами и тёмный фон;
- необязательный встроенный пакет `matchit` подключается через `packadd`, если
  он есть в поставке Vim; без него конфигурация тоже запускается.

Плагины ставятся в `~/.vim/plugged`, обновляются командой `:PlugUpdate`;
`vim-plug` лежит в `~/.vim/autoload/plug.vim`.

Проверка:

```bash
make vim
make vim-check
vim -Nu ~/.vimrc -n +q
```

Откат: восстановить `~/.vimrc` из резервной копии.

## Шрифты

`make fonts` (или `./scripts/fonts.sh`) ставит моноширинные Nerd Fonts без
`sudo`:

- **Caskaydia Cove Nerd Font** — из архива `CascadiaCode.zip`;
- **JetBrainsMono Nerd Font** — из архива `JetBrainsMono.zip`.

Скрипт скачивает выпуск `ryanoasis/nerd-fonts` (по умолчанию `v3.5.1`), сверяет
SHA-256 с `SHA-256.txt` из того же выпуска и распаковывает `.ttf` в
`~/.local/share/fonts/caskaydia-cove` и `~/.local/share/fonts/jetbrains-mono`,
затем обновляет кэш `fc-cache`. Архивы большие (около 55 и 130 МБ). Уже
доступное семейство повторно не скачивается; `./scripts/fonts.sh --force`
переустанавливает, `make fonts-check` только проверяет.

Другая версия Nerd Fonts:

```bash
NERD_FONTS_VERSION=v3.4.0 make fonts
```

Выбрать шрифт в Ptyxis (`11` — размер):

```bash
gsettings set org.gnome.Ptyxis use-system-font false
gsettings set org.gnome.Ptyxis font-name 'Caskaydia Cove Nerd Font 11'
```

Проверка:

```bash
make fonts-check
fc-list | grep -i 'Caskaydia\|JetBrains'
```

## AI: OpenCode

`make opencode` (или `./ai/opencode/setup.sh`) ставит управляемую конфигурацию
OpenCode без `sudo`:

- скиллы `qt-cmake-project` и `qt-cpp-review` из официального репозитория Qt;
- скилл `planning-with-files` (skill-only, без нативных hooks);
- скилл `ru-text` из локальной копии пользователя;
- плагин Superpowers v7.0.2 с 15 скиллами;
- MCP-сервер `qt-docs` (`https://qt-docs-mcp.qt.io/mcp`, без OAuth);
- LSP `clangd` для C/C++ (нужен пакет `clang-tools-extra`).

Скиллы копируются в `~/.config/opencode/skills/<vendor>/`, Superpowers — в
`~/.config/opencode/superpowers`, настройки MCP, LSP и плагина аккуратно
добавляются в `~/.config/opencode/opencode.json`. Существующие ключи JSON
сохраняются. `cli.json`, плагин statusline, `service.json` и `~/.claude/skills`
не изменяются. `ru-text` намеренно перекрывает одноимённый личный скилл из
`~/.claude`.

Установка работает без сети: скиллы и Superpowers лежат в репозитории. Сеть
нужна только самому MCP `qt-docs` во время работы; локальную документацию Qt
этот вариант не использует. Для `qt-cpp-review` нужен `python3`. Для LSP
`clangd` нужен сам `clangd`: `make extras` ставит `clang-tools-extra`; без него
остальные функции OpenCode работают, а LSP не запускается.

Проверка и откат:

```bash
make opencode-check           # 0 — всё совпадает, 1 — расхождения, 3 — не установлено
./ai/opencode/setup.sh --remove
```

`--force` заменяет отличающиеся неуправляемые каталоги или ключи с резервной
копией. Версии и лицензии вендоренных материалов — в
[`ai/opencode/NOTICE.md`](ai/opencode/NOTICE.md). Скиллы `qt-qml`,
`qt-qml-review` и `desktop-qt` отложены до выбора GUI-стека.

## SSH-пример

`ssh/config.example` — только пример. Он не копируется в `~/.ssh/config`
автоматически. В нём нет глобального `User root`; используются демонстрационные
адреса из документационных диапазонов и пользователь `demo`.

```bash
ssh -G -F ssh/config.example targaryen | grep -E '^(user|hostname|port) '
```

## GNOME: раскладка и Ptyxis

`./settings.sh status|apply|undo` запускается без `sudo` из графической сессии.

| Команда | Поведение |
|---|---|
| `status` | только читает настройки и файл состояния; ничего не создаёт |
| `apply` | добавляет `grp:alt_shift_toggle` в `xkb-options`, если его нет, и создаёт/находит ярлык `Alt+T` → `ptyxis --new-window --maximize` |
| `undo` | убирает только то, что добавил скрипт |

Свойства:

- чужие XKB-опции и пользовательские ярлыки сохраняются;
- `custom0` не считается свободным;
- если `Alt+T` занят другим ярлыком, `apply` ничего не меняет и объясняет
  конфликт;
- если ярлык или XKB-токен уже настроены вручную, `undo` их не трогает;
- если созданный скриптом ярлык позже изменили вручную, `undo` оставляет его как
  есть;
- состояние хранится в
  `${XDG_STATE_HOME:-$HOME/.local/state}/linux-settings/state.sh` (формат v1);
- состояние читается как данные: разбираются только `KEY=value`, значения
  проверяются, никаких `source`/`eval`;
- `apply`/`undo` используют `flock` на каталоге состояния, поэтому одновременные
  запуски ждут друг друга. Изменения, внесённые через GNOME, учитываются по
  фактическим значениям;
- перед записью изменений сохраняется состояние. Если `apply` прервался,
  можно повторить его или выполнить `undo`. Повторный `undo` продолжит
  очистку, даже если предыдущий запуск прервался после удаления пути ярлыка.

Ручная проверка:

1. `./settings.sh status`.
2. `./settings.sh apply`.
3. Переключить `us`/`ru` через `Alt+Shift` (если оба языка добавлены).
4. Нажать `Alt+T` — должно открыться новое развёрнутое окно Ptyxis.
5. `./settings.sh undo`; убедиться, что остальные XKB-опции и чужие ярлыки целы.
6. Повторный `undo` безопасен.

## Проверки без изменения реальных настроек

Синтаксис всех скриптов и регрессионные тесты GNOME:

```bash
make check  # только синтаксис
make test   # синтаксис и тесты
```

Тесты проверяют повторные `apply`/`undo`, конфликт `Alt+T` и восстановление
после имитации сбоя при записи или очистке ярлыка. Они используют настоящий
`gsettings` со схемами GNOME, но пишут в отдельный `keyfile` и не запускают
Ptyxis. Графическая сессия для тестов не нужна.

GNOME на изолированном профиле (нужен `ptyxis` в `PATH`; можно создать заглушку):

```bash
tmp=$(mktemp -d)
mkdir -p "$tmp/bin"
printf '#!/bin/sh\nexit 0\n' >"$tmp/bin/ptyxis"
chmod +x "$tmp/bin/ptyxis"
HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" \
GSETTINGS_BACKEND=keyfile PATH="$tmp/bin:$PATH" ./settings.sh apply
```

Shell и Vim можно проверить с отдельным `HOME`:

```bash
tmp=$(mktemp -d)
HOME="$tmp" XDG_CACHE_HOME="$tmp/cache" ./shell/setup.sh
HOME="$tmp" ./vim/setup.sh
HOME="$tmp" ./shell/setup.sh --check
HOME="$tmp" ./vim/setup.sh --check
```

## Ограничения

- Настройки GNOME рассчитаны на Fedora/GNOME с `gsettings` и
  `gnome-settings-daemon`; другие окружения не поддерживаются.
- `make shell` требует сеть при первом запуске, если нужного Starship нет в
  кеше. Поддерживаются проверенные x86_64 GNU и aarch64 musl; для остальных
  архитектур будет ошибка.
- `make vim` не устанавливает плагины и не запускает `:PluginInstall`.
- SSH-пример не устанавливается и не меняет `~/.ssh/config`.
- `sudo` используется только в `scripts/packages.sh` для установки RPM и настройки Docker.
- Скрипт не публикует изменения и не настраивает git remote.

## Батарея

`make battery` показывает текущие данные системных батарей через `upower`
(пакет `upower`): модель, состояние, заряд, расход, полную и проектную ёмкости,
число циклов и остаточную ёмкость в процентах. Для отсутствующих показателей
выводится `N/A`. Команда работает без `sudo` и игнорирует батареи периферии.

Исходный замер батареи этой машины для сравнения:

```text
model:                R15B06W
state:                discharging
energy-full:          60.231 Wh
energy-full-design:   72.012 Wh
energy-rate:          8.716 W
charge-cycles:        N/A
percentage:           78%
capacity:             83.6402%
```
