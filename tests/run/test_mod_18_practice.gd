## MOD-18：万神院两项马库斯演练分别停用。A1 目录可见行（真实目录行）：未配置同原版；四种开关组合；坏值只停本项；开发覆盖只能关；
## 显式开不补资格（马库斯不在 / 目录没开）；其余行原顺序、双语、标签不动；两项都关不留空位；改信不影响。
## A2 路由（可计数的窗口替身）：选到打开间现读资格、按 ID 调一次；旧按钮、角色移除、缺服务、重复事件不错开另一项；
## 已进窗后关开关仍能退出；返回优先原 ID、再同组之后、再之前、再回上级；恢复开关不自动重开；连续两轮进出；只读核对
extends RefCounted

const K := preload("res://core/run/mod_18/mod18_practice_keys.gd")
const R := preload("res://core/run/mod_18/mod18_practice_rules.gd")
const H := preload("res://core/run/mod_18/mod18_practice_host.gd")
const M := preload("res://core/run/p07/p07_pantheon_marcus.gd")
const G := preload("res://core/run/p07/p07_pantheon_groups.gd")

const GK := K.GUARD_KEY
const HK := K.HONOR_KEY


static func _flow() -> GameFlow:
	var f := GameFlow.new()
	f.faith_defs = FaithDef.load_all()
	f.characters = GameFlow.load_characters()
	f.items = ItemDatabase.new()
	f.items.load_dir()
	f.meta = MetaState.new()
	f.settings = GameSettings.new()
	f.settings.earth_trial = true
	return f


static func _ids(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> StringName: return StringName(String(r["id"])))


static func _without(a: Array, drop: Array) -> Array:
	return a.filter(func(x: Variant) -> bool: return not drop.has(x))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-18 A1 · 开关解析：未配置 = 沿原版；真假照用；坏值只停本项；开发覆盖只能关，坏覆盖忽略")
	var r0 := K.resolve({})
	t.eq([K.on(r0, GK), K.on(r0, HK)], [true, true], "未配置：两项都沿原版")
	var bad := K.resolve({GK: "on", HK: true})
	t.eq([K.on(bad, GK), K.why(bad, GK), K.on(bad, HK)], [false, K.WHY_BAD, true], "协防坏值：只停协防")
	var dev := K.resolve({GK: true, HK: false}, {GK: false, HK: true})
	t.eq([K.why(dev, GK), K.why(dev, HK)], [K.WHY_DEV_OFF, K.WHY_CFG_OFF], "开发覆盖关得了，开不了")
	t.eq((K.resolve({}, {GK: 1})["keys"][GK]["notes"] as Array), [K.NOTE_DEV_BAD], "覆盖值不是真假：忽略")
	t.eq([K.key_of(M.GUARD), K.key_of(M.HONOR), K.key_of(&"earth")], [GK, HK, ""], "键 ↔ 原 ID")


static func run_rows(t: TestCase) -> void:
	t.begin("MOD-18 A1 · 可见行：未配置与原版一字不差；四种组合只按 ID 拿掉对应项；其余行原顺序、名字、说明、标签不动；两项都关角色组不留空位")
	var f := _flow()
	var orig := G.all_rows(f)
	t.eq(R.all_rows(f, K.resolve({})), orig, "未配置：同原版（含名字、说明、标签）")
	var want := {
		"on_on": [], "on_off": [M.HONOR], "off_on": [M.GUARD], "off_off": [M.GUARD, M.HONOR]}
	for combo in want:
		var parts := String(combo).split("_")
		var res := K.resolve({GK: parts[0] == "on", HK: parts[1] == "on"})
		var rows := R.all_rows(f, res)
		t.eq(_ids(rows), _without(_ids(orig), want[combo]), "%s：拿掉 %s" % [combo, str(want[combo])])
		var others := orig.filter(func(r: Dictionary) -> bool: return not (want[combo] as Array).has(StringName(String(r["id"]))))
		t.eq(rows, others, "%s：其余行原样" % combo)
		t.eq(R.groups(f, res), G.groups(f), "%s：两组都在（角色组还有原四项）" % combo)
	var off2 := K.resolve({GK: false, HK: false})
	t.eq(_ids(R.rows(f, off2, G.ROLES)), [P07PantheonPlay.FAITHLESS, P07PantheonPlay.OPENER, G.STAR, G.SCAVENGER], "两项都关：角色组照原四项，不留空位")
	for lang in ["zh", "en"]:
		var keep := UiText.lang
		UiText.lang = lang
		t.eq(R.all_rows(f, K.resolve({GK: true})), G.all_rows(f), "%s：开着时双语同原版" % lang)
		UiText.lang = keep


static func run_eligibility(t: TestCase) -> void:
	t.begin("MOD-18 A1 · 显式开不补资格：马库斯不在、目录没开都不列；改信（神的定义变了）不影响马库斯两项；不读实战协防与换位预测")
	var f := _flow()
	var on := K.resolve({GK: true, HK: true})
	var keep_chars := f.characters
	f.characters = keep_chars.filter(func(c: CharacterDef) -> bool: return c.id != M.CHAR) as Array[CharacterDef]
	t.eq([R.allowed(f, on, M.GUARD)["why"], _ids(R.all_rows(f, on)).has(M.HONOR)], [R.WHY_NOT_READY, false], "马库斯不在：开也不列")
	f.characters = keep_chars
	f.settings.earth_trial = false
	t.eq([R.open(f, on), R.visible_ids(f, on)], [false, [] as Array[StringName]], "目录没开：开也不给")
	f.settings.earth_trial = true
	var keep_faiths := f.faith_defs
	f.faith_defs = {}
	var marcus_rows := _ids(R.all_rows(f, on)).filter(func(x: StringName) -> bool: return K.key_of(x) != "")
	t.eq(marcus_rows, [M.GUARD, M.HONOR], "神的定义全没了：马库斯两项照列")
	f.faith_defs = keep_faiths
	t.eq(R.allowed(f, on, P07PantheonPlay.EARTH)["why"], R.WHY_NOT_OURS, "别的项本卡不管")
	for path in ["res://core/run/mod_18/mod18_practice_keys.gd", "res://core/run/mod_18/mod18_practice_rules.gd", "res://core/run/mod_18/mod18_practice_host.gd"]:
		var src := FileAccess.get_file_as_string(path)
		t.check(not src.contains("marcus_guard_run") and not src.contains("honor_run") and not src.contains("faith_defs") and not src.contains("settings.save"),
			"%s 不读实战协防、换位预测、信仰，不写设置" % path.get_file())


## 可计数的窗口替身：按 ID 记次数，给一扇空窗
class Opener:
	var calls: Array = []
	var made: Array = []

	func open(_host: Node, id: StringName) -> Window:
		calls.append(id)
		var w := Window.new()
		made.append(w)
		return w

	func free_all() -> void:
		for w in made:
			if is_instance_valid(w):
				(w as Window).free()


static func run_route(t: TestCase) -> void:
	t.begin("MOD-18 A2 · 进入：现读资格、按 ID 调一次（协防 / 军功牌各开各的）；开着时再按拒绝；旧按钮、关掉的项、马库斯被移除、缺服务都不开、不错开另一项")
	var f := _flow()
	var op := Opener.new()
	var h := H.new(f, {}, {}, op.open)
	var shown := R.visible_ids(f, h.res())
	var a := h.open(null, M.GUARD, shown)
	t.eq([a["ok"], op.calls], [true, [M.GUARD]], "协防：调一次")
	t.eq(h.open(null, M.HONOR, shown)["why"], H.WHY_BUSY, "开着一扇时再按：拒绝")
	t.eq(h.open(null, M.GUARD, shown)["why"], H.WHY_BUSY, "重复事件：拒绝")
	t.eq(h.close(), M.GUARD, "关窗：回协防那一行")
	t.eq(h.open(null, M.HONOR, shown)["ok"], true, "军功牌：调一次")
	h.close()
	t.eq(op.calls, [M.GUARD, M.HONOR], "两项各开各的，次数各一")
	h.cfg = {GK: false}
	t.eq(h.open(null, M.GUARD, shown)["why"], "mod18:" + K.WHY_CFG_OFF, "协防关后按旧按钮：拒绝")
	t.eq(h.open(null, M.GUARD, R.visible_ids(f, h.res()))["why"], H.WHY_STALE, "按的不是这一刻的行：拒绝")
	t.eq(op.calls.size(), 2, "没有错开军功牌")
	h.cfg = {}
	var keep_chars := f.characters
	f.characters = keep_chars.filter(func(c: CharacterDef) -> bool: return c.id != M.CHAR) as Array[CharacterDef]
	t.eq(h.open(null, M.HONOR, shown)["why"], "mod18:" + R.WHY_NOT_READY, "马库斯被移除：拒绝")
	f.characters = keep_chars
	var none := H.new(f, {}, {}, Callable())
	t.eq(none.open(null, M.GUARD)["why"], H.WHY_NO_SERVICE, "缺打开服务：拒绝")
	var nil_open := H.new(f, {}, {}, func(_h: Node, _id: StringName) -> Window: return null)
	t.eq([nil_open.open(null, M.HONOR)["why"], nil_open.open_id], [H.WHY_NO_WINDOW, &""], "服务没给窗：拒绝，不算开着")
	t.eq(op.calls.size(), 2, "以上都没调打开服务")
	op.free_all()


static func run_back(t: TestCase) -> void:
	t.begin("MOD-18 A2 · 返回：已进窗后关开关仍可退出；回焦优先原 ID，原项没了给同组之后最近、再之前；整组没了回上级；恢复开关不自动重开；两轮进出")
	var f := _flow()
	var op := Opener.new()
	var h := H.new(f, {}, {}, op.open)
	h.open(null, M.GUARD)
	h.cfg = {GK: false}
	t.eq(h.close(), M.HONOR, "进协防后关掉协防：正常退出，回焦给之后的军功牌")
	h.cfg = {}
	t.eq([op.calls.size(), h.open_id], [1, &""], "恢复开关：不自动重开")
	h.open(null, M.HONOR)
	h.cfg = {HK: false}
	t.eq(h.close(), M.GUARD, "进军功牌后关掉它：之后没有，往前给协防")
	h.cfg = {}
	h.open(null, M.HONOR)
	h.cfg = {GK: false, HK: false}
	t.eq(h.close(), G.SCAVENGER, "两项都关：往前给拾荒者（同组原位置之前最近）")
	h.cfg = {}
	h.open(null, M.GUARD)
	var keep := f.settings.earth_trial
	f.settings.earth_trial = false
	t.eq(h.close(), &"", "目录整个关了：回上级")
	f.settings.earth_trial = keep
	var rounds: Array = []
	for i in 2:
		for id in [M.GUARD, M.HONOR]:
			var o := h.open(null, id, R.visible_ids(f, h.res()))
			rounds.append([id, bool(o["ok"]), h.close()])
	t.eq(rounds, [[M.GUARD, true, M.GUARD], [M.HONOR, true, M.HONOR], [M.GUARD, true, M.GUARD], [M.HONOR, true, M.HONOR]], "连续两轮进出：各回各的行")
	t.eq([int(h.opens[M.GUARD]), int(h.opens[M.HONOR])], [4, 4], "打开次数：协防 4、军功牌 4")
	op.free_all()


static func run_untouched(t: TestCase) -> void:
	t.begin("MOD-18 · 只读：目录与路由不动账号、设置、随机流、物品编号")
	var f := _flow()
	var meta0 := JSON.stringify(f.meta.to_dict())
	var set0 := JSON.stringify(f.settings.to_dict()) if f.settings.has_method("to_dict") else ""
	var uid0 := ItemInstance._next_uid
	seed(1818)
	var want := randi()
	seed(1818)
	var op := Opener.new()
	var h := H.new(f, {GK: false}, {HK: false}, op.open)
	for combo in [{}, {GK: false}, {HK: false}, {GK: false, HK: false}]:
		h.cfg = combo
		R.all_rows(f, h.res())
		R.groups(f, h.res())
	h.cfg = {}
	h.dev = {}
	h.open(null, M.GUARD)
	h.close()
	t.eq([JSON.stringify(f.meta.to_dict()), JSON.stringify(f.settings.to_dict()) if f.settings.has_method("to_dict") else ""], [meta0, set0], "账号、设置不动")
	t.eq([ItemInstance._next_uid, randi()], [uid0, want], "物品编号、随机流不动")
	op.free_all()
