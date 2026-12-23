extends Node
## 위 상태 둘째 줄 게이지 사진(2026-12-16 다시 만듦). 두 경우(체력 100/배고픔 30/스트레스 20, 체력 14/배고픔 80/스트레스 75)를 장소 그림 위에 찍어
## test-output/game/first-version-screens/240_게이지.png(원래 크기 두 줄)와 240_게이지_확대.png(위 상태 부분 2배)로 남긴다.

const CASES := [[100.0, 30, 20], [14.0, 80, 75]]
const STRIP_H := 160
const BG := "place_signal_tower.webp"


func _ready() -> void:
	var out := ProjectSettings.globalize_path("res://").path_join("../test-output/game/first-version-screens/")
	get_window().size = Vector2i(720, 1280)
	SaveStore.path = "user://shot_gauge_save.json"
	SaveStore.remove()
	Sfx.muted = true
	ScriptDB.load_all()
	Game.city = CityState.from_default()
	Game.new_game("시험", 25)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/places/%s" % BG) as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(720, 1280)
	add_child(bg)
	var top := TopBar.new()
	add_child(top)
	top.size = Vector2(720, float(UiStyle.num("hud_top_h")))
	var shots: Array[Image] = []
	for c in CASES:
		Game.state["energy"] = c[0]
		Game.state["hunger"] = c[1]
		Game.state["stress"] = c[2]
		Game.state["energy_at"] = Clock.now()
		top.refresh()
		for i in 4:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		shots.append(img.get_region(Rect2i(0, 0, 720, STRIP_H)))
	var both := Image.create(720, STRIP_H * 2 + 8, false, shots[0].get_format())
	both.fill(Color.WHITE)
	both.blit_rect(shots[0], Rect2i(0, 0, 720, STRIP_H), Vector2i(0, 0))
	both.blit_rect(shots[1], Rect2i(0, 0, 720, STRIP_H), Vector2i(0, STRIP_H + 8))
	DirAccess.make_dir_recursive_absolute(out)
	both.save_png(out + "240_게이지.png")
	var zoom := Image.create(1440, (STRIP_H - 70) * 4 + 16, false, shots[0].get_format())
	zoom.fill(Color.WHITE)
	for i in 2:
		var part := shots[i].get_region(Rect2i(0, 70, 720, STRIP_H - 70))
		part.resize(1440, (STRIP_H - 70) * 2, Image.INTERPOLATE_NEAREST)
		zoom.blit_rect(part, Rect2i(0, 0, 1440, (STRIP_H - 70) * 2), Vector2i(0, i * ((STRIP_H - 70) * 2 + 16)))
	zoom.save_png(out + "240_게이지_확대.png")
	print("사진 저장: 240_게이지.png, 240_게이지_확대.png")
	SaveStore.remove()
	get_tree().quit()
