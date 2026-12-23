extends SceneTree
## 글자 판 실행기. 한 번 부를 때마다 명령을 실행하고 상태를 export/cli/save_<이름>.json에 저장한 뒤 끝난다.
## 실행: 고도 --headless --path game -s tools/play_cli.gd -- --save 이름 --cmd "새 somi; 상태"
## 인자: --save 이름 | --cmd "명령1; 명령2" | --file 명령파일.txt | --interactive
##       --sim 전략 [--days 30] [--chars all|id,id] [--runs 1] [--seed N] [--trace] [--scenario after_expiry]

const CliEngine = preload("res://tools/cli_engine.gd")
const CliSim = preload("res://tools/cli_sim.gd")

var out_dir := ""


func _init() -> void:
	out_dir = ProjectSettings.globalize_path("res://").path_join("../export/cli").simplify_path()
	DirAccess.make_dir_recursive_absolute(out_dir)
	var o := _parse(OS.get_cmdline_user_args())
	var lines: Array[String] = []
	if o.has("sim"):
		lines = CliSim.run(o, out_dir)
	else:
		lines = _play(o)
	for ln: String in lines:
		print(ln)
	var f := FileAccess.open(out_dir.path_join("last_%s.txt" % str(o.get("save", "default"))), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
	quit(0)


static func _parse(argv: PackedStringArray) -> Dictionary:
	var o: Dictionary = {}
	var i := 0
	while i < argv.size():
		var a := argv[i]
		if a.begins_with("--"):
			var key := a.substr(2)
			if i + 1 < argv.size() and not argv[i + 1].begins_with("--"):
				o[key] = argv[i + 1]
				i += 1
			else:
				o[key] = true
		i += 1
	return o


func _play(o: Dictionary) -> Array[String]:
	var name := str(o.get("save", "default"))
	var path := out_dir.path_join("save_%s.json" % name)
	var e := CliEngine.from_file(path)
	var cmds: Array[String] = []
	if o.has("cmd"):
		for c: String in str(o["cmd"]).split(";", false):
			cmds.append(c)
	if o.has("file"):
		var f := FileAccess.open(str(o["file"]), FileAccess.READ)
		if f == null:
			return ["못 함: 명령 파일을 열 수 없어: " + str(o["file"])]
		for ln: String in f.get_as_text().split("\n", false):
			var t := ln.strip_edges()
			if t != "" and not t.begins_with("#"):
				cmds.append(t)
	var out: Array[String] = []
	for c: String in cmds:
		if cmds.size() > 1:
			out.append("> " + c.strip_edges())
		out.append_array(e.exec(c))
		if cmds.size() > 1:
			out.append("")
	if o.has("interactive"):
		out.append("대화형입니다. `도움말`, 끝내려면 `끝`.")
		for ln: String in out:
			print(ln)
		out.clear()
		while not e.quit_requested:
			var line := OS.read_string_from_stdin(4096)
			if line == "":
				break
			for r: String in e.exec(line):
				print(r)
			e.save_file(path)
	elif cmds.is_empty():
		out.append("명령이 없어. `--cmd \"도움말\"`을 써 봐.")
	e.save_file(path)
	return out
