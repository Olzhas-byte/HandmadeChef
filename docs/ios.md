# Как игра попадёт на iPhone

Mac нет, всё делает GitHub Actions.

## Уже есть

- `.github/workflows/ios.yml`: экспорт из Godot в проект Xcode и сборка под iPhone без подписи. Запуск: `gh workflow run ios.yml`. Последняя удачная — 27 декабря 2026: 80 МБ, iOS SDK 26.5, от iOS 15, только горизонтально.

## Осталось сделать до TestFlight

1. Владелец создаёт запись приложения с bundle id `com.olzhasbyte.handmadechef` в App Store Connect в браузере.
2. В `Olzhas-byte/app-factory` научить `fastlane/Fastfile` собирать игру на Godot. Сейчас он рассчитан на XcodeGen. Там же лежат ключи подписи, сюда их не переносить.
3. В `export_presets.cfg` стоит заглушка `TEAMID0000`: настоящий Team ID подставляет сборка из секрета `APPLE_TEAM_ID`.
4. Проверить вес приложения и скорость на настоящем iPhone.
5. Убрать из готового `Info.plist` пустые строки `NSCameraUsageDescription`, `NSMicrophoneUsageDescription` и `NSPhotoLibraryUsageDescription`: их добавляет Godot, Xcode на них ругается, а игре ни камера, ни микрофон, ни фото не нужны. Делать это в сборке до подписи, `plutil -remove`.
6. Пройти список в [app-review.md](app-review.md).

Для пункта 2 нужен доступ к `app-factory`: это отдельная сессия с тем репозиторием.
