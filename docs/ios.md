# Как игра попадёт на iPhone

Mac нет, всё делает GitHub Actions.

## Уже есть

- `scripts/ios_project.sh`: из игры в проект Xcode. Сам качает Godot, убирает пустые строки про камеру, микрофон и фото и отвечает Apple, что шифрования в игре нет.
- `.github/workflows/ios.yml`: сборка под iPhone без подписи, проверка, что игра собирается. Запускать через `gh api` на рабочей ветке.
- Выгрузка в TestFlight живёт в `Olzhas-byte/app-factory`: `testflight.yml` и `fastlane/Fastfile`, там же ключи подписи, сюда их не переносить. По `engine: godot` в `app.yaml` она берёт `scripts/ios_project.sh`, сама регистрирует код `com.olzhasbyte.handmadechef` и ставит номер сборки.

## Осталось сделать до TestFlight

1. Владелец создаёт запись приложения с кодом `com.olzhasbyte.handmadechef` в App Store Connect в браузере. Через ключ это не делается.
2. Запустить `testflight.yml` в `app-factory` с `app=HandmadeChef` и `ref=<ветка игры>`.
3. Проверить вес приложения и скорость на настоящем iPhone.
4. Пройти список в [app-review.md](app-review.md): он нужен для App Store, для своей команды в TestFlight ревью Apple не требуется.
