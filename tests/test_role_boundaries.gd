## 角色的规则写在角色自己的文件里（报告 478 第 4 步）：**共用的代码不问「现在是谁」。**
##
## 多写一句 `if run.character_id == …` 不会报错，测试也不会红，只会让下一个角色又得改一遍公共文件。所以在这里按源码查：
##
## - `core/battle` 的公共文件里不许出现角色的编号和类名，一处都不许。
## - `core/` 其余的公共文件里不许拿 [member RunState.character_id] 去比，也不许写死角色编号。
## - `ui/` 里还有一批按角色画按钮的旧地方，按文件记着上限，**只减不增**。
##
## 红了怎么办：给 [RoleRun] 或 [RoleBattle] 加一个时刻，默认什么都不做，把那段搬进角色的文件。写法见 docs/reports/478-role-modules.md
extends RefCounted

## 角色自己的目录
const HOME := ["core/run/roles/", "core/battle/roles/"]

## 不在上面两个目录里、但整份文件只属于一个角色（键 = 文件，值 = 哪个角色）。文件名里带角色编号的不用写
const OWNED := {
	"core/battle/gear_train.gd": "mechanist",
	"core/battle/gear_material_effect.gd": "mechanist",
	"core/run/guide_route.gd": "astrologer",
	"core/run/guide_rewards.gd": "astrologer",
	"core/run/star_visits.gd": "astrologer",
	"core/run/modules/garden_module.gd": "gardener",
}

## P07 的候选玩法自成一套，不归这里管
const APART := ["core/run/p07/", "core/run/faith/", "core/run/calibration/", "ui/game/p07_"]

## 不是在问「是谁」，例外写在这里（键 = 文件，值 = [几处, 原因]）
const CORE_OK := {
	"core/run/modules/level_module.gd": [1, "牌表里写着这张牌归谁，逐张对编号，和具体哪个角色无关"],
	"core/run/run_state.gd": [2, "存档里园丁那一格的键名，改了旧存档读不回来"],
	"core/run/linked_trip.gd": [1, "同上，换图时整份搬的存档键名"],
	"core/run/run_result.gd": [1, "结算单里收藏家分成的键名"],
}

## 界面里按角色分岔的旧地方，每个文件现在有几处。搬走一处就把数改小
const UI_LEFT := {
	"ui/game/map_screen.gd": 10,
	"ui/game/level_pick_panel.gd": 4,
	"ui/game/inventory_panel.gd": 4,
	"ui/game/prebattle_screen.gd": 2,
	"ui/game/event_screen.gd": 1,
	"ui/game/rest_camp_screen.gd": 1,
}


## 要找的角色编号。「merchant」不找：店主也叫这个名字，查不准
static func _ids() -> Array[String]:
	var out: Array[String] = []
	for id: StringName in RoleRun.ALL:
		if id != &"merchant":
			out.append(String(id))
	return out


static func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for name in DirAccess.get_files_at("res://" + dir):
		if name.ends_with(".gd"):
			out.append(dir + "/" + name)
	for sub in DirAccess.get_directories_at("res://" + dir):
		out.append_array(_scripts(dir + "/" + sub))
	return out


static func _shared(path: String, ids: Array[String]) -> bool:
	if OWNED.has(path):
		return false
	for prefix: String in HOME + APART:
		if path.begins_with(prefix):
			return false
	for id in ids:
		if path.get_file().contains(id):
			return false
	return true


## 去掉注释，返回有几行命中
static func _hits(code: String, re: RegEx) -> Array[int]:
	var out: Array[int] = []
	var lines := code.split("\n")
	for i in lines.size():
		var at := lines[i].find("#")
		if re.search(lines[i].left(at) if at >= 0 else lines[i]) != null:
			out.append(i + 1)
	return out


static func _asks_who(ids: Array[String]) -> RegEx:
	return RegEx.create_from_string("character_id\\s*(==|!=)(?!\\s*&?\"\")|character_id\\s+in\\b|match\\s+[\\w.]*character_id|\"(%s)\"" % "|".join(ids))


static func _names_role(ids: Array[String]) -> RegEx:
	var classes: Array[String] = []
	for id in ids:
		classes.append(id.capitalize())
	return RegEx.create_from_string("\"[^\"]*(%s)[^\"]*\"|\\b(%s)[A-Z]\\w*|character_id" % ["|".join(ids), "|".join(classes)])


static func run_battle_does_not_name_roles(t: TestCase) -> void:
	t.begin("角色边界 · 战斗的公共代码里没有角色的名字（报告 478）")
	var ids := _ids()
	var re := _names_role(ids)
	var seen := 0
	var bad: Array[String] = []
	for path in _scripts("core/battle"):
		if not _shared(path, ids):
			continue
		seen += 1
		for line in _hits(FileAccess.get_file_as_string("res://" + path), re):
			bad.append("%s:%d" % [path, line])
	t.check(seen >= 50, "扫到了 %d 个公共脚本" % seen)
	t.check(bad.is_empty(), "一处都没有%s" % ("" if bad.is_empty() else "，但是：%s。搬进 core/battle/roles/，写法见报告 478" % str(bad)))


static func run_core_does_not_ask_who(t: TestCase) -> void:
	t.begin("角色边界 · 一局的公共代码不问现在是谁（报告 478）")
	_count(t, "core", CORE_OK.keys(), func(path: String) -> int: return int(CORE_OK[path][0]) if CORE_OK.has(path) else 0)
	for path: String in OWNED:
		t.check(FileAccess.file_exists("res://" + path) and RoleRun.ALL.has(StringName(String(OWNED[path]))), "%s 还在，归 %s" % [path, OWNED[path]])


static func run_ui_only_shrinks(t: TestCase) -> void:
	t.begin("角色边界 · 界面里按角色分岔的地方只减不增（报告 478）")
	_count(t, "ui", UI_LEFT.keys(), func(path: String) -> int: return int(UI_LEFT.get(path, 0)))


static func _count(t: TestCase, dir: String, listed: Array, limit: Callable) -> void:
	var ids := _ids()
	var re := _asks_who(ids)
	var files := _scripts(dir)
	t.check(files.size() >= 100, "扫到了 %s/ 的 %d 个脚本" % [dir, files.size()])
	for path: String in listed:
		t.check(files.has(path), "%s 还在（删了就从表里去掉）" % path)
	for path in files:
		if not _shared(path, ids):
			continue
		var at := _hits(FileAccess.get_file_as_string("res://" + path), re)
		var cap: int = limit.call(path)
		if at.size() > cap:
			t.check(false, "%s 有 %d 处按角色分岔，上限 %d（第 %s 行）。搬进角色的文件，写法见报告 478" % [path, at.size(), cap, str(at)])
		elif cap > 0:
			t.eq(at.size(), cap, "%s 还剩 %d 处；少了就把表里的数改小" % [path, at.size()])


static func run_the_net_catches(t: TestCase) -> void:
	t.begin("角色边界 · 这张网抓得到东西")
	var ids := _ids()
	var who := _asks_who(ids)
	t.eq(_hits("if run.character_id == &\"brutus\":\nx = 1\nmatch run.character_id:\nif run.character_id in LIST:\nif run.character_id == Cards.CHARACTER:", who).size(), 4, "比编号、match、in、比常量都算")
	t.eq(_hits("if run.character_id != &\"\":\n# if run.character_id == &\"brutus\":\nx = \"brutus_toss\"", who).size(), 0, "问有没有角色、写在注释里、事件名都不算")
	var named := _names_role(ids)
	t.eq(_hits("if packet.origin == \"brutus_toss\":\nGardenerBattle.message(e)\n## [GardenerBattle]", named).size(), 2, "战斗里连事件名和类名也不许出现")
