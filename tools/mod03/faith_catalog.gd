extends SceneTree
## MOD-03 A1 清单：牌表里全部赐福 / 强化 / 质变牌，逐 ID 写类别、所属神、触发阶段、要不要操作、开关、硬依赖、尚未迁移项。
## 只读牌表（[LevelRules]），不建局、不碰账号与随机流。
##     godot --headless --path . --script res://tools/mod03/faith_catalog.gd -- <out.md>
## 类别：强化 = 有 upgrade_of（质变升级版）；质变 = qual；其余进普通选牌的 = 赐福；hidden 单列「不进池」

## 牌的 kind → 触发阶段（牌表里的分类；`when` 有值时以它为准）
const PHASE := {
	"god": "按牌效果（牌表只分到神这一级，未细分）", "weapon": "战斗中（武器数值，开战锁定）",
	"stat": "拿牌当时（属性）", "explore": "地图上（走、搜时自动）",
}


## 牌表里的旗子可能是布尔、数字或字串
static func _yes(v: Variant) -> bool:
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	return v is String and v != "" and v != "false"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://mod03_faith_catalog.md"
	var r := LevelRules.load_rules()
	var ids: Array = r.card_ids()
	ids.sort_custom(func(x, y) -> bool: return String(x) < String(y))
	var lines: Array[String] = []
	lines.append("| ID | 类别 | 神 | kind / 触发阶段 | 要不要操作 | 开关 | 硬依赖 | 尚未迁移 |")
	lines.append("|---|---|---|---|---|---|---|---|")
	var counts := {}
	var kinds := {}
	for cid in ids:
		var row: Dictionary = r.card(cid)
		var cat := "赐福"
		if _yes(row.get("hidden", false)):
			cat = "不进池"
		elif String(row.get("upgrade_of", "")) != "":
			cat = "强化"
		elif _yes(row.get("qual", false)):
			cat = "质变"
		counts[cat] = int(counts.get(cat, 0)) + 1
		var kind := String(row.get("kind", ""))
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		var when := String(row.get("when", ""))
		var phase := "%s · %s" % [kind, when if when != "" else String(PHASE.get(kind, "拿到即生效"))]
		var act := "否（选牌时选一次）"
		if _yes(row.get("oneshot", false)):
			act = "要（一次性，局内主动用）"
		elif row.has("forces_next") or row.has("removes"):
			act = "要（改下一次选牌）"
		var god := String(r.god_of(cid))
		var deps: Array[String] = []
		if god != "":
			deps.append("神定义 " + god)
		for k in ["requires", "after", "upgrade_of", "guaranteed_by"]:
			if row.has(k):
				deps.append("%s %s" % [k, str(row[k])])
		lines.append("| `%s` | %s | %s | %s | %s | %s | %s | %s |" % [cid, cat, god if god != "" else "通用", phase, act,
			"无（正式牌池，随奉神与选牌）", "、".join(deps) if not deps.is_empty() else "—", "是：未登记独立开关（本卡不动正式牌池）"])
	var head: Array[String] = ["# MOD-03 赐福 / 强化 / 质变全量清单", "",
		"牌表 %d 张：%s。kind 分布：%s。" % [ids.size(), str(counts), str(kinds)], "",
		"三神候选（实局试用、暂避、演练）不是牌，见本卡记录里的八项开关；这里列的牌都还没迁到独立开关，按所奉之神与选牌照常出现。", ""]
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(head + lines) + "\n")
		f.close()
	print("CATALOG ", ids.size(), " ", counts, " ", kinds, " -> ", out)
	quit(0)
