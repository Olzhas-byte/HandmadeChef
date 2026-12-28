# Что откуда скачивается

Владельцу скачивать ничего не нужно. В облачной сессии `scripts/setup.sh` запускается сам при старте, на GitHub его запускает CI.

| Что | Зачем | Откуда | Размер | Кто ставит |
|---|---|---|---|---|
| Godot 4.8-stable, Linux | движок игры | [релиз на GitHub](https://github.com/godotengine/godot/releases/tag/4.8-stable), `Godot_v4.8-stable_linux.x86_64.zip` | 64 МБ | `scripts/setup.sh`, сверяет SHA-256 |
| xvfb, Mesa | рисовать картинки без видеокарты | пакеты Ubuntu | небольшие | `scripts/setup.sh` |
| Godot 4.8-stable, macOS, и шаблоны экспорта | превратить игру в проект Xcode | тот же релиз, `Godot_v4.8-stable_export_templates.tpz` | шаблоны 1,3 ГБ | `.github/workflows/ios.yml`, только на GitHub |
| Xcode | собрать приложение для iPhone | уже стоит на `macos-26` | — | GitHub |

По желанию, чтобы открыть игру на Windows: `Godot_v4.8-stable_win64.exe.zip` (67 МБ) из того же релиза. Установка не нужна: распаковать и открыть `project.godot`.

## Если в облаке Godot не поставился

1. Запустить `bash scripts/setup.sh` ещё раз и прочитать ошибку.
2. Автоматический запуск не работает, если в сессии несколько репозиториев или это поток внутри проекта Claude. Тогда запустить скрипт вручную.
3. Если сеть закрыта: в настройках окружения Network access должен быть **Limited** с галочкой **Allow package managers** или **Full**.
4. Если скачать не выходит совсем, работать через GitHub: каждый push запускает CI, он проверяет игру и сохраняет картинку кухни (артефакт `kitchen`).

## Поднять версию Godot

Поменять версию и SHA-256 в `scripts/setup.sh`, версию, обе SHA-256 и ключ кэша в `.github/workflows/ios.yml`, строку `engine` в `app.yaml` и таблицу выше. Суммы: `gh api repos/godotengine/godot/releases/tags/<версия>`, поле `digest`.
