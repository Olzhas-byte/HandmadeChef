extends RefCounted
## Who comes to eat and how they like it cut. The knife is the player's, so a wish is about the knife.

## Thomas is not here: he comes only at night, for his two plates of pasta, see story.gd.
const NAMES := ["Эмма", "Лео", "Оскар", "Мэй", "Даниэль", "Софи"]
## `slip` goes on the order, `missed` is what the guest says when the wish did not come true.
const WISHES := {
	"any": {"slip": "как хочешь", "met": "", "missed": ""},
	"small": {"slip": "помельче", "met": "Мелко-мелко, как и было в заказе!", "missed": "Вкусно! Но в заказе было «помельче»."},
	"big": {"slip": "покрупнее", "met": "Вот это куски! Как и было в заказе.", "missed": "Вкусно! Но в заказе было «покрупнее»."},
	"even": {"slip": "поровнее", "met": "Кусочек к кусочку! Как по линейке.", "missed": "Вкусно! А кусочки-то все разные."},
}
const TURN := ["any", "small", "big", "even"]


## The very first orders have no wishes; later every dish gets another guest and another wish.
static func order(made: int, place: int) -> Dictionary:
	var wish: String = "any" if made == 0 else TURN[(made + place * 3 + made / 4) % TURN.size()]
	return {"guest": NAMES[(made * 2 + place + made / 3) % NAMES.size()], "wish": wish}


static func pleased(wish: String, mean: float, even: float) -> bool:
	match wish:
		"small":
			return mean < 0.21
		"big":
			return mean > 0.32
		"even":
			return even > 0.78
	return true
