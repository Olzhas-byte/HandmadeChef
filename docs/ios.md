# Как игра попадёт на iPhone

Mac нет, всё делает GitHub Actions.

## Уже есть

- `scripts/ios_project.sh`: из игры в проект Xcode. Сам качает Godot, убирает пустые строки про камеру, микрофон и фото и отвечает Apple, что шифрования в игре нет.
- `.github/workflows/ios.yml`: сборка под iPhone без подписи, проверка, что игра собирается. Запускать через `gh api` на рабочей ветке.
- Выгрузка в TestFlight живёт в `Olzhas-byte/app-factory`: `testflight.yml` и `fastlane/Fastfile`, там же ключи подписи, сюда их не переносить. По `engine: godot` в `app.yaml` она берёт `scripts/ios_project.sh`, сама регистрирует код `com.olzhasbyte.handmadechef` и ставит номер сборки.

## TestFlight

Сборка 1 (версия 0.1.0) загружена 28 декабря 2026, владелец добавлен в проверяющие. Новая сборка: `testflight.yml` в `app-factory` с `app=HandmadeChef` и `ref=<ветка игры>`; номер ставится сам, проверяющих заново добавлять не нужно. С `task=testers` тот же файл показывает состояние сборок.

Свободного Mac у GitHub иногда нет: через 15 минут задание снимается, его надо запустить ещё раз.

## Осталось

1. Проверить скорость, вибрацию и звук на настоящем iPhone.
2. Пройти список в [app-review.md](app-review.md): он нужен для App Store, для своей команды в TestFlight ревью Apple не требуется.
