## MOD-282：随机地图和预设地图的开局选择（真章节资产：自由模式环形图、发条沙漏、序章预设；隔离 user:// 临时预设）。
extends RefCounted

const Q := preload("res://core/run/mod_282/mod282_map_choice.gd")
## 和 test_map_source 同名：负向用例造的错已登记在 tools/expected_errors.txt
const TMP := "user://test_map_preset.json"
const MISSING := "user://definitely_not_here.json"


static func chapter(id: String) -> ChapterDef:
	return load("res://data/chapters/%s.tres" % id) as ChapterDef


## 章节地图来源的样子（判断有没有被改）
static func asset_sig(src: MapSource) -> String:
	var cfg := src.generator_config
	var parts := [src.mode, String(src.generator_id), src.preset_path, src.reroll_content_seeds, src.last_error]
	if cfg != null:
		for k in ["rings", "half_rows", "width", "entry_count", "zone_count"]:
			if k in cfg:
				var v = cfg.get(k)
				parts.append(v.size() if v is Array else v)
		if cfg.has_method("ring_count"):
			parts.append(cfg.call("ring_count"))
	return JSON.stringify(parts)


static func run_scales(t: TestCase) -> void:
	t.begin("MOD-282 · 同章连续切规模（自由模式 小 → 大 → 小、发条沙漏）：实际规模、环数照规模；再切回来一样；章节资产不变")
	for cid in ["free_mode", "clockwork_hourglass"]:
		var src := chapter(cid).map_source
		var before := asset_sig(src)
		var opts := Q.options(src)
		var ids: Array = (opts["scales"] as Array).map(func(o): return o["id"])
		t.check(ids.size() >= 2, "%s：能挑 %d 档规模 %s" % [cid, ids.size(), ids])
		if ids.size() < 2:
			continue
		var first: StringName = ids[0]
		var last: StringName = ids.back()
		var a := Q.plan(src, 7, first)
		var b := Q.plan(src, 7, last)
		var a2 := Q.plan(src, 7, first)
		t.eq([a["ok"], b["ok"], a2["ok"]], [true, true, true], "%s：三次都出图" % cid)
		t.eq([a["scale_used"], b["scale_used"], a["scale_known"]], [first, last, true], "%s：实际规模 = 请求的" % cid)
		t.ne(a["topology"], b["topology"], "%s：两档地形不同（%d 点 / %d 点）" % [cid, a["nodes"], b["nodes"]])
		t.eq([a2["topology"], a2["content"]], [a["topology"], a["content"]], "%s：切回来逐字一样" % cid)
		t.eq(asset_sig(src), before, "%s：章节资产（配置、last_error）没动" % cid)
	var src2 := chapter("free_mode").map_source
	var base := Q.plan(src2, 7)
	var odd := Q.plan(src2, 7, &"no_such_scale")
	t.eq([odd["ok"], odd["scale_known"], odd["scale_used"]], [true, false, base["scale_used"]], "不认识的规模：原入口不报错、照现成的生成；这里标出来")
	t.eq(odd["content"], base["content"], "和不给规模出的图一样")


static func run_generator(t: TestCase) -> void:
	t.begin("MOD-282 · 无效生成器：失败码 + 原文原因；来源资源的 last_error 不被写；随后换回有效的出图、不残留错误")
	var src := chapter("free_mode").map_source.duplicate(false) as MapSource
	src.generator_id = &"no_such_generator"
	var p := Q.plan(src, 5)
	t.eq([p["ok"], p["code"]], [false, Q.NO_GENERATOR], "没登记的生成器")
	t.check(String(p["error"]).contains("no_such_generator"), "原文原因：%s" % p["error"])
	t.eq(src.last_error, "", "这份来源自己的 last_error 没被写")
	var direct := src.resolve(5)
	t.check(direct == null and src.last_error != "", "对照：原入口直接调会写在资源上")
	src.generator_id = &"ring"
	var ok := Q.plan(src, 5)
	t.eq([ok["ok"], ok["error"], ok["code"]], [true, "", "ok"], "换回有效生成器：出图，没残留")


static func run_preset(t: TestCase) -> void:
	t.begin("MOD-282 · 预设：序章预设同图重掷 / 固定内容种子，地形不变；缺文件、不连通各自的失败码；修好后再成功不残留")
	var src := chapter("prologue").map_source
	var before := asset_sig(src)
	var re := src.duplicate(false) as MapSource
	re.reroll_content_seeds = true
	var fixed := src.duplicate(false) as MapSource
	fixed.reroll_content_seeds = false
	var r1 := Q.plan(re, 1)
	var r2 := Q.plan(re, 2)
	var f1 := Q.plan(fixed, 1)
	var f2 := Q.plan(fixed, 2)
	t.eq([r1["ok"], r1["mode"], r1["seeds"], f1["seeds"]], [true, Q.PRESET, Q.SEEDS_REROLL, Q.SEEDS_FIXED], "两种内容种子策略")
	t.eq([r2["topology"], f1["topology"], f2["topology"]], [r1["topology"], r1["topology"], r1["topology"]], "四次地形一样")
	t.ne(r1["content"], r2["content"], "重掷：换种子内容种子变")
	t.eq(f1["content"], f2["content"], "固定：换种子内容不变")
	t.eq(Q.plan(re, 1)["content"], r1["content"], "同种子重掷：一样")
	var file := MapPreset.load_graph(src.preset_path)
	t.eq(f1["content"], JSON.stringify(file.to_dict()).md5_text(), "固定 = 文件原样")
	t.eq(asset_sig(src), before, "章节资产没动")
	var miss := src.duplicate(false) as MapSource
	miss.preset_path = MISSING
	var m := Q.plan(miss, 1)
	t.eq([m["ok"], m["code"]], [false, Q.PRESET_MISSING], "缺文件")
	var broken := MapGraph.from_dict(file.to_dict())
	for e in broken.edges_of(broken.entry_ids[0]):
		broken.remove_edge(e)
	MapPreset.save(broken, TMP)
	var bad := src.duplicate(false) as MapSource
	bad.preset_path = TMP
	var b := Q.plan(bad, 1)
	t.eq([b["ok"], b["code"]], [false, Q.PRESET_INVALID], "出生点被孤立：没过通用校验")
	t.check(String(b["error"]).contains("校验"), "原文原因指向校验")
	MapPreset.save(file, TMP)
	var good := Q.plan(bad, 1)
	t.eq([good["ok"], good["error"]], [true, ""], "同一路径修好后再出：成功、不残留")
	t.eq(good["topology"], r1["topology"], "修好的就是序章那张")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	t.check(not FileAccess.file_exists(TMP), "临时预设删掉了")


static func run_same_as_original(t: TestCase) -> void:
	t.begin("MOD-282 · 出的图 = 原入口同种子同规模出的图（在另一份副本上调原入口对照）")
	for c in [["free_mode", &"small"], ["free_mode", &""], ["clockwork_hourglass", &""], ["prologue", &""]]:
		var src := chapter(c[0]).map_source
		var p := Q.plan(src, 11, c[1])
		var other := src.duplicate(false) as MapSource
		var g := other.resolve(11, c[1])
		t.eq(p["content"], JSON.stringify(g.to_dict()).md5_text() if g != null else "", "%s %s：同一张图" % c)
