extends Node
## The end of the story, and not the end of the game. The guests close the kitchen for one evening and cook for the cook:
## their hands go the same ways over the board that the player's finger once went, see moves.gd. The cuts are as real as always.

const Counter := preload("res://game/counter.gd")
const Looks := preload("res://game/looks.gd")
const Moves := preload("res://game/moves.gd")
const Produce := preload("res://game/produce.gd")
const Story := preload("res://game/story.gd")
const Regulars := preload("res://game/regulars.gd")
const Progress := preload("res://game/progress.gd")
const Book := preload("res://game/book.gd")
const Sound := preload("res://game/sound.gd")

## Who cuts what, in the order of the recipe. `first`: the way the player cut it the very first time.
const COOKS := [
	{"who": "sofi", "first": true, "words": ["Линейку я убрала. Режу точно как вы в первый раз.", "Видите, вот тут рука дрогнула? Это лучшее место."]},
	{"who": "oscar", "words": ["Свёкла моя. Я ради неё через океан летал.", "Ваша рука идёт так… и так. Я полгода смотрел в зеркало заднего вида."]},
	{"who": "leo", "words": ["А у вас тут ритм! Раз, раз, пауза.", "Весь второй куплет стоит на вашей картошке. Не говорите басистке."]},
	{"who": "emma", "words": ["Лук режу я. Есть не буду, но режу лучше всех в отделении.", "Я не плачу. Это профессиональное."]},
	{"who": "nora", "words": ["«Доброй ночи, город. Сегодня в эфире капуста».", "Не дышите в микрофон. Тут самый хруст."]},
	{"who": "mei", "words": ["Помидор последним. Мама смотрит по видео и молчит. Значит, правильно!", "Повторила за вами каждое движение. Научный метод."]},
]
## Three rounds at the counter; the empty chair in the last one is for whoever comes next.
const ROUNDS := [["sofi", "leo", "mei"], ["emma", "nora", "oscar"], ["thomas", "", "aya"]]

## Where on the window there is room to see somebody between the two of them.
const BETWEEN := Vector2(0.56, -0.13)

## Set by night.gd.
var night: Node
## Only to be looked at, from a trial build. Nothing of it is kept.
var rehearsal := false


func play() -> void:
	var talk: Node = night.talk
	var cooking: Node3D = night.cooking
	var counter: Node3D = night.counter
	await talk.dark()
	night.scene = "hello"
	cooking.start_feast()
	cooking.sound.music("midnight", 0.7)
	cooking.hands.visible = false
	cooking.sound.rain(0.0)
	night._move(false)
	night.kitchen.dim(true)
	await talk.chapter("Праздничный ужин", "Суббота, 00:00. Снег. Вывеска не горит впервые за всё время.", 2.4)
	await talk.light(1.2)
	for line in opening():
		await talk.say(line[0], line[1])
	var asked: int = await talk.choose(["А кто готовит?", "Я только на минуту"])
	await talk.say("Софи", ["Мы. Все восемь. Рецепт простой: делаем как вы.", "Вы так говорите каждую ночь. Фартук вот сюда. Садитесь."][asked])
	night.kitchen.dim(false)

	night.scene = "cook"
	for i in COOKS.size():
		await _cut(i, cooking, talk)
	while cooking.phase != cooking.Phase.BOIL:
		await get_tree().process_frame
	await night._wait(0.8)
	var served := []
	cooking.plated.connect(func(all: Array) -> void: served.append_array(all), CONNECT_ONE_SHOT)
	await talk.say("Томас", "Огонь за мной. Я всю жизнь думал, что не умею готовить. Оказалось, я просто никогда не стоял рядом.")
	await talk.dark(0.8)
	for piece in cooking.in_pot:
		piece.cook(1.0 - piece.done)
	cooking.foam = 0.0
	await talk.chapter("Сорок минут спустя", "Пробовали все восемь. Каждый посолил.", 1.8)
	cooking.serve()
	await night._wait(1.4)
	await talk.light(1.0)
	await night._wait(1.6)
	var bowl: Vector3 = cooking.bowl.position + Vector3(0, cooking._serving_level(), 0)
	cooking._garnish(cooking.camera.unproject_position(bowl + Vector3(0.15, 0, -0.1)))
	await talk.say("Айя", "Сметану довезла лично. Она ехала пристёгнутой.")
	cooking._garnish(cooking.camera.unproject_position(bowl + Vector3(-0.3, 0, 0.3)))
	await night._wait(0.6)

	night.scene = "serve"
	await talk.dark()
	cooking.praise()
	night._move(true)
	counter.invite("thomas", false)
	counter.clear()
	counter.lay_feast(true)
	counter.seat(ROUNDS[0])
	counter.see(cooking.camera, "feast")
	cooking.sound.rain(0.10)
	cooking.sound.music("supper", 0.75)
	await talk.light(1.2)
	cooking.sound.play(Sound.PLATE, -5.0)
	counter.serve(served[0].node, 2)
	await night._wait(1.2)
	await _eat(cooking, talk, counter)
	await _open_again(cooking, talk, counter)


## The first words stand on how much has been cooked by now.
static func opening() -> Array:
	var many := Book.dishes().size()
	var lines := [["", "На двери записка: «Закрыто на один вечер». Почерк не ваш."],
		["Софи", "Стоп. По плану дальше вы сидите."],
		["Мэй", "Я посчитала. %s, и ни разу за столом. Это аномалия." % suppers(many) if many > 1 else "Я посчитала. Вы ни разу не сидели за столом. Это аномалия."]]
	if Story.memory().get("sat", false):
		lines.append(["Томас", "Один раз сидели. Со мной. Я всем рассказал."])
	return lines


## One vegetable: these are the guest's hands, and the player's movements.
func _cut(i: int, cooking: Node3D, talk: Node) -> void:
	var one: Dictionary = COOKS[i]
	cooking.hands.dress(Looks.of(one.who))
	while cooking.phase != cooking.Phase.CUT or cooking.step != i:
		await get_tree().process_frame
	cooking.hands.visible = true
	await night._wait(1.2)
	var kind: String = cooking.recipe.order[i]
	var ends: Vector2 = cooking._reach(cooking.held)
	var strokes := Moves.of(kind, one.get("first", false), ends.x, ends.y)
	var done := [false]
	var work := func() -> void:
		await cooking.repeat(strokes)
		done[0] = true
	work.call()
	for line in one.words:
		await talk.say(Regulars.ALL[one.who].name, line)
	await night._until(done)
	await night._wait(0.5)
	cooking.send_to_pot()
	await night._wait(1.6)


## Spoon after spoon, and with every one somebody says what has been on their mind. What that is depends on what the player did.
func _eat(cooking: Node3D, talk: Node, counter: Node3D) -> void:
	night.scene = "eat"
	counter.bitten.connect(night._clink)
	await talk.say("", "Перед вами полная тарелка. И впервые она ваша.")
	var pieces: int = counter.plates[0].get_meta("pieces").size()
	var spoon := 0
	var spoons := 8
	for turn in ROUNDS.size():
		if turn > 0:
			await talk.say("Лео" if turn == 1 else "Оскар", "Меняемся! Стульев три, а нас восемь. Софи, это просчёт." if turn == 1 else "Подвиньтесь, такси приехало за Норой. Шучу. Но подвиньтесь.")
			if turn == 1:
				await talk.say("Софи", "Это не просчёт. Это чтобы каждый посидел напротив повара.")
			await talk.dark(0.6)
			counter.seat(ROUNDS[turn])
			await talk.light(0.8)
		for who: String in ROUNDS[turn]:
			if who == "":
				continue
			await talk.choose([["Попробовать", "Ещё ложку", "И ещё одну", "Ещё"][mini(spoon, 3)] if spoon < spoons - 1 else "Последняя ложка"])
			spoon += 1
			var left: int = counter.plates[0].get_meta("pieces").filter(func(node: Variant) -> bool: return is_instance_valid(node) and node.get_parent() == counter.plates[0]).size()
			await counter.taste(float(spoon) / spoons, mini(ceili(left / float(spoons - spoon + 1)), maxi(ceili(pieces / 8.0), 3)) if spoon < spoons else left)
			for line in says(who):
				counter.speak(who)
				await talk.say(Regulars.ALL[who].name, line)
	counter.bitten.disconnect(night._clink)


static func says(who: String) -> Array:
	var all := Story.memory()
	match who:
		"sofi":
			return ["Ну как? Стол, плита, люди. Больше на чертеже ничего не нужно.", "Я проверяла. Всё лишнее стёрла."]
		"leo":
			return ["Я дописал песню. Последнее слово там «спасибо».", "Рифмы к нему нет. Я искал. Пусть стоит одно."]
		"mei":
			return ["По формуле тарелка остынет через двадцать минут.", "Но нас тут восемь человек, и мы греем. Поправка на гостей!"]
		"emma":
			return ["Вы тогда дали мне поспать. Сорок минут. Я каждую помню.", "Сегодня смена у нас. А вы отдыхайте. Это назначение врача."] if all.get("let_sleep", false) else ["Вы тогда меня разбудили, и правильно: меня ждали.", "Сегодня ждут вас. Но торопиться не надо. Это назначение врача."]
		"nora":
			return ["«Повторяю для тех, кто только включил: повар ест».", "Нам уже звонят. Спрашивают, вкусно ли. Кивните погромче."]
		"oscar":
			return ["Молчите? Сестра тоже молчала. Значит, получилось.", "Тот пассажир нарезал хлеб. Сам попросил нож. Я чуть не заглох."]
		"thomas":
			var salt := "Клара солила. Если пересолено, это любя." if int(Regulars.record("thomas").chapter) >= 3 else "Соль я положил сам. Немного. Анна сказала бы: ещё."
			return [salt, "Вы тогда сели рядом. Теперь моя очередь." if all.get("sat", false) else "Рядом со мной долго было пусто. А сегодня я сам занял место."]
		"aya":
			return ["Это мой главный адрес за всё время. Довезла, не расплескала.", "Вы сами-то ели? …Теперь да!"]
	return []


## The plate is empty, the dishes are washed by the others, and somebody stands before the door.
func _open_again(cooking: Node3D, talk: Node, counter: Node3D) -> void:
	night.scene = "bye"
	counter.see(cooking.camera, "bowl", 1.6)
	await night._wait(1.7)
	counter.cool(3.0)
	await talk.say("", "Пусто. До последнего кусочка.")
	counter.see(cooking.camera, "feast", 1.6)
	await night._wait(1.6)
	await night._take_photo()
	var asked: int = await talk.choose(["Спасибо", "А добавка есть?"])
	counter.speak("thomas")
	await talk.say("Томас", ["Это вам. И сидите, посуду мы тоже моем сами.", "Вот. Теперь вы настоящий гость."][asked])
	counter.stand_outside(BETWEEN)
	await night._wait(2.3)
	await talk.say("", "За стеклом кто-то остановился. Снег на плечах. Читает записку на двери.")
	counter.speak("aya")
	await talk.say("Айя", "Один стул как раз свободен. Ну что, повар?")
	await talk.choose(["Открыто!"])
	cooking.sound.play(Sound.BELL, -4.0)
	counter.nod()
	await night._wait(1.2)
	var many := Book.dishes().size() + 1
	if not rehearsal:
		Book.add(night._photo, 3, "Праздничный ужин")
		Story.remember({"feast": true})
	await talk.dark(1.4)
	await talk.chapter("Полуночная кухня", "%s. %s. Свет горит." % [suppers(many), "Восемь гостей и один новый"], 3.4)
	counter.lay_feast(false)
	night._move(false)
	counter.clear()
	cooking.sound.rain(0.0)
	cooking.restart()


static func suppers(many: int) -> String:
	if many % 10 == 1 and many % 100 != 11:
		return "%d ужин" % many
	if many % 10 in [2, 3, 4] and not many % 100 in [12, 13, 14]:
		return "%d ужина" % many
	return "%d ужинов" % many
