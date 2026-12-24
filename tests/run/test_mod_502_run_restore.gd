## MOD-502 · 局档里的地图坏了一处：不拿残缺的图续玩，改用完整的上一份；新的一份写好并核对过之前，上一份原样留着
extends RefCounted

const N := preload("res://tests/ui/test_node_screens.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod_502"


static func run(t: TestCase) -> void:
	_faults(t)
	_restore(t)
	_no_good_copy(t)


static func _begin() -> GameFlow:
	S.cleanup(PREFIX)
	var c := N._content()
	var f := S.flow(c, PREFIX)
	var r := f.begin(c.chapter, N._kit(c), 7)
	f.pick_spawn(r.map.entry_ids[0])
	return f


## 改过的一份存档文字；[param change] 收 (整份, 脚下那个点)
static func _text(good: String, change: Callable) -> String:
	var d: Dictionary = JSON.parse_string(good)
	var here := int(d["travel"]["current"])
	change.call(d, d["map"]["nodes"].filter(func(n: Dictionary) -> bool: return int(n["id"]) == here)[0])
	return JSON.stringify(d)


static func _reopen() -> GameFlow:
	return S.flow(N._content(), PREFIX, 10000, null, true)


static func _faults(t: TestCase) -> void:
	t.begin("MOD-502 · 认得出残缺的地图，正常的几种写法照样能读")
	var f := _begin()
	var good := RunSave.to_text(f.run)
	var fine := {
		"原样": func(_d: Dictionary, _n: Dictionary) -> void: pass,
		"没写产物": func(_d: Dictionary, n: Dictionary) -> void: n.erase("produce"),
		"产物是空的": func(_d: Dictionary, n: Dictionary) -> void: n["produce"] = {},
		"整数和小数": func(_d: Dictionary, n: Dictionary) -> void: n["produce"] = {"wood": 1, "plant": 1.25},
		"还没选出生点": func(d: Dictionary, _n: Dictionary) -> void:
			d["phase"] = RunState.Phase.PICK_SPAWN
			d["travel"]["current"] = -1,
	}
	for k: String in fine:
		t.eq(RunSave.map_fault(JSON.parse_string(_text(good, fine[k]))), "", k)
	var bad := {
		"脚下的点产物是 null": func(_d: Dictionary, n: Dictionary) -> void: n["produce"] = {"wood": null},
		"别的点产物是 null": func(d: Dictionary, n: Dictionary) -> void:
			for other: Dictionary in d["map"]["nodes"]:
				if other != n:
					other["produce"] = {"wood": null}
					break,
		"少了脚下的点": func(d: Dictionary, n: Dictionary) -> void: d["map"]["nodes"].erase(n),
		"人不在图上": func(d: Dictionary, _n: Dictionary) -> void: d["travel"]["current"] = 99999,
		"没写人在哪": func(d: Dictionary, _n: Dictionary) -> void: d["travel"].erase("current"),
		"路的一头没有点": func(d: Dictionary, _n: Dictionary) -> void: d["map"]["edges"][0]["to"] = 99999,
	}
	for k: String in bad:
		t.check(RunSave.map_fault(JSON.parse_string(_text(good, bad[k]))) != "", k)
	S.cleanup(PREFIX)


static func _restore(t: TestCase) -> void:
	t.begin("MOD-502 · 主档残缺：从上一份续玩，首存失败再试也不丢上一份")
	var f := _begin()
	var path := f.save_path
	var prev := AtomicFile.prev_path(path)
	var good := RunSave.to_text(f.run)
	var nodes := f.run.map.node_count()
	var here := f.run.travel.current_id
	AtomicFile.write(path, good)
	AtomicFile.write(path, _text(good, func(_d: Dictionary, n: Dictionary) -> void: n["produce"] = {"wood": null}))
	var kept := FileAccess.get_sha256(prev)
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(path))
	DirAccess.make_dir_absolute(tmp)     # 占住临时文件：这次写不进去
	var g := _reopen()
	t.check(g.continue_run(), "能接着玩")
	t.eq([g.run.map.node_count(), g.run.travel.current_id], [nodes, here], "点一个不少，人在原处")
	t.check(not g.save(), "写不进去：说没存成")
	t.eq(FileAccess.get_sha256(prev), kept, "上一份没动")
	DirAccess.remove_absolute(tmp)
	t.check(g.save(), "能写了：存成")
	t.eq(FileAccess.get_sha256(prev), kept, "头一回存成：残缺的主档没有顶掉上一份")
	t.eq(RunSave.map_fault(JSON.parse_string(FileAccess.get_file_as_string(path))), "", "新主档是完整的")
	g.run.travel.distance += 1     # 让下一份和原来那份不一样
	t.check(g.save() and g.save() and FileAccess.get_sha256(prev) != kept, "之后照常轮换")
	var h := _reopen()
	t.check(h.continue_run() and h.run.map.node_count() == nodes, "再开一次，照样完整")
	S.cleanup(PREFIX)


static func _no_good_copy(t: TestCase) -> void:
	t.begin("MOD-502 · 两份都残缺：不续玩，不打捞，内容原样留在盘上")
	var f := _begin()
	var path := f.save_path
	var broken := _text(RunSave.to_text(f.run), func(_d: Dictionary, n: Dictionary) -> void: n["produce"] = {"wood": null})
	AtomicFile.write(path, broken)
	AtomicFile.write(path, broken)
	var g := _reopen()
	var stock: Variant = g.meta.to_dict()["warehouse"] if g.meta != null else null
	t.check(not g.continue_run(), "不续玩")
	t.eq(FileAccess.get_file_as_string(path), broken, "原文件没动")
	t.eq(g.meta.to_dict()["warehouse"] if g.meta != null else null, stock, "没往仓库里打捞")
	S.cleanup(PREFIX)
