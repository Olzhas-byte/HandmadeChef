# Откуда что взято

| Что | Откуда | Лицензия |
|---|---|---|
| Шрифт Nunito ExtraBold, `game/fonts` | [Google Fonts](https://fonts.google.com/specimen/Nunito), авторы The Nunito Project, пакет npm `@expo-google-fonts/nunito` | SIL Open Font License 1.1, текст в `game/fonts/OFL.txt` |
| Форма рук, `game/models`: тело, кости и веса | [MakeHuman](https://github.com/makehumancommunity/makehuman), файлы `makehuman/data`, снимок репозитория `a8bc2d5` | CC0 1.0, `LICENSE.ASSETS.md` там же. Программа MakeHuman под AGPL в игру не входит |
| Инструменты, которыми сыграна музыка, `game/music` | Набор звуков [FluidR3 GM](https://packages.debian.org/stable/fluid-soundfont-gm), © 2000–2002, 2008 Frank Wen, © 2008 Toby Smithe. Сам набор в игру не входит, только запись | MIT, текст показан в настройках игры |
| Движок Godot 4.8 | [godotengine.org](https://godotengine.org) | MIT, текст показан в настройках игры |

Всё остальное сделано кодом в этом репозитории:

- модели и материалы — `game/*.gd`, `game/shaders`;
- поза рук повара, Томаса и Эммы, цвет кожи, складки и ногти — `tools/pose_hands.py`, `tools/save_hands.gd`;
- картинки блюд на карточках сняты в самой игре — `tools/shot.gd`, слово `icon`;
- фон кухни — `tools/paint_room.py`, ночная улица за стойкой — `tools/paint_street.py`;
- звуки — `tools/make_sounds.py`;
- музыка сочинена для игры, ноты записаны в `tools/make_music.py`;
- иконка — `tools/icon.gd`.

Картинки, которые владелец прислал как пример, служили только ориентиром. В игре их нет.
