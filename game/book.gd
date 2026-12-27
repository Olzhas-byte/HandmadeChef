extends RefCounted
## The cook's own dishes: a list and pictures, kept only on this device.

const FOLDER := "user://dishes"
const LIST := "user://dishes/list.json"
## Old pictures between the first and the latest ones are dropped, so the album never eats the phone.
const MOST := 60


static func dishes() -> Array:
	if not FileAccess.file_exists(LIST):
		return []
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	return read if read is Array else []


## Remembers a dish and returns its number.
static func add(photo: Image, stars: int) -> int:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var list := dishes()
	var name := "%s/%d_%d.jpg" % [FOLDER, int(Time.get_unix_time_from_system()), list.size()]
	if photo:
		photo.save_jpg(name, 0.88)
	list.append({"photo": name, "stars": stars})
	if list.size() > MOST:
		var old: String = list[MOST / 2].photo
		if FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)
		list[MOST / 2].photo = ""
	var file := FileAccess.open(LIST, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(list))
	return list.size()


static func photo(dish: Dictionary) -> Image:
	if dish.photo == "" or not FileAccess.file_exists(dish.photo):
		return null
	return Image.load_from_file(dish.photo)
