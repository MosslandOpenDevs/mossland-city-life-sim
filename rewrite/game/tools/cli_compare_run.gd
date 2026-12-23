extends SceneTree
## 한 인생 전략 비교 실행기.
## 실행: 고도 --headless --path game -s res://tools/cli_compare_run.gd -- [--chars all|id,id] [--strats life,work,...]
## 결과: export/cli/sim_life_compare.md (전략 하나에 몇 분 넘게 걸리면 --chars로 줄인다)

const Cmp = preload("res://tools/cli_compare.gd")
const Tbl = preload("res://tools/cli_compare_table.gd")


func _init() -> void:
	var out_dir := ProjectSettings.globalize_path("res://").path_join("../export/cli").simplify_path()
	DirAccess.make_dir_recursive_absolute(out_dir)
	var o: Dictionary = {}
	var argv := OS.get_cmdline_user_args()
	for i in argv.size():
		if argv[i].begins_with("--") and i + 1 < argv.size():
			o[argv[i].substr(2)] = argv[i + 1]
	var chars: Array = []
	var want := str(o.get("chars", "all"))
	for c: Dictionary in Db.characters():
		if want == "all" or want.split(",").has(str(c["id"])):
			chars.append(str(c["id"]))
	var strats: Array = []
	var ws := str(o.get("strats", ",".join(Cmp.NAMES)))
	for n: String in Cmp.NAMES:
		if ws.split(",").has(n):
			strats.append(n)
	var results: Dictionary = {}
	var secs: Dictionary = {}
	for st: String in strats:
		var t0 := Time.get_ticks_msec()
		var rows: Array = []
		for id: String in chars:
			rows.append(Cmp.run_one(st, id))
		results[st] = rows
		secs[st] = (Time.get_ticks_msec() - t0) / 1000.0
		print("전략 %s: %d명 %.1f초" % [st, chars.size(), float(secs[st])])
	var lines := Tbl.build(chars, results, secs)
	var f := FileAccess.open(out_dir.path_join("sim_life_compare.md"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
	print("쓴 파일: sim_life_compare.md (%d줄)" % lines.size())
	quit(0)
