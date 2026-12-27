# Как игра попадёт на iPhone

Mac нет, всё делает GitHub Actions.

## Уже есть

- `.github/workflows/ios.yml`: экспорт из Godot в проект Xcode и сборка под iPhone без подписи. Запуск: `gh workflow run ios.yml`. Проверено 28 декабря 2026: собирается, приложение весит 75 МБ до сжатия, минимальная система iOS 15.
- Если запуск упал с «job was not acquired by Runner», у GitHub не было свободного Mac. Запустить ещё раз.

## Осталось сделать до TestFlight

1. Владелец создаёт запись приложения с bundle id `com.olzhasbyte.handmadechef` в App Store Connect в браузере.
2. В `Olzhas-byte/app-factory` научить `fastlane/Fastfile` собирать игру на Godot. Сейчас он рассчитан на XcodeGen. Там же лежат ключи подписи, сюда их не переносить.
3. В `export_presets.cfg` стоит заглушка `TEAMID0000`: настоящий Team ID подставляет сборка из секрета `APPLE_TEAM_ID`.
4. Проверить скорость на настоящем iPhone.
5. Убрать пустые пояснения про камеру, микрофон и фото (`NSCameraUsageDescription` и другие): Godot добавляет их сам, Xcode предупреждает, что они пустые. Игре эти доступы не нужны.
6. Заменить `ios/icon-1024.png`: сейчас это общая заготовка фабрики.

Для пункта 2 нужен доступ к `app-factory`: это отдельная сессия с тем репозиторием.
