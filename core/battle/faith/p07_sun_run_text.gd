## P07-L1-05：日神「借明」战记的字（线索那条、借明那条）。在战斗层，战记（[BattleNarrator]）和局内都用它；
## 只认载荷里的字符串（effect / act / why），不认识一局的类（规则在 core/run/faith 的 P07SunCarry，本局在 core/run/p07 的 P07SunRun）。
class_name P07SunRunText
extends RefCounted

## 线索那条战记的 effect（core/run/p07 的线索规则写）
const CLUE_KEY := "p07_sun_clue"
## 借明那条战记的 effect（二线 L2-02 P07SunCarry.KEY）
const CARRY_KEY := "p07_sun_carry"

const TEXT := {
	"clue_log": {"zh": "白昼里%s打中，紧接着的黑夜里%s也打中了。", "en": "%s hit in the day, and %s hit in the night right after."},
	"preview": {"zh": "（预览）", "en": " (preview)"},
	"l_open": {"zh": "借明：白昼让出基础增伤 %s%%，等%s在夜里打中。", "en": "Borrowed Light: the day gives up %s%% basic damage until %s hits in the night."},
	"l_closed": {"zh": "借明没有开始：%s", "en": "Borrowed Light did not start: %s"},
	"l_give": {"zh": "%s让出 %s，等%s在夜里打中。", "en": "%s gives up %s, waiting for %s to hit in the night."},
	"l_skip": {"zh": "%s这一下不能让出：%s", "en": "%s can't give up this hit: %s"},
	"l_pass": {"zh": "%s在夜里出手，不取回。", "en": "%s strikes in the night and does not take it back."},
	"l_cash": {"zh": "%s在夜里取回 %s。", "en": "%s takes back %s in the night."},
	"l_lapse_day": {"zh": "又到白昼，让出的 %s 没有取回，作废。", "en": "Day again. The %s given up was not taken back and is lost."},
	"l_lapse_end": {"zh": "战斗结束，让出的 %s 没有取回。", "en": "The fight ended. The %s given up was not taken back."},
	"l_idle": {"zh": "夜里%s一直停手。换一把夜里会出手的武器。", "en": " %s never struck in that night. Try a weapon that strikes at night."},
	"l_undo": {"zh": "这一下被挡下，撤回。", "en": "That hit was stopped. Taken back."},
	"l_more": {"zh": "目标因此多损失 %s。", "en": "The target lost %s more."},
	"l_less": {"zh": "目标因此少损失 %s。", "en": "The target lost %s less."},
	"l_same": {"zh": "目标的损失没有变化。", "en": "No change to the target's loss."},
	"l_unsure": {"zh": "（这一下的结果算不准）", "en": " (not certain)"},
	# 为什么不行
	"w_no_sun": {"zh": "这一场没有昼夜。", "en": "No day and night in this fight."},
	"w_always_day": {"zh": "这一场黑夜不会来。", "en": "The night never comes in this fight."},
	"w_always_night": {"zh": "这一场白昼不会来。", "en": "The day never comes in this fight."},
	"w_overlap": {"zh": "这一场有时同时算白昼和黑夜。", "en": "Some moments count as day and night at once."},
	"w_clock_stop": {"zh": "日落后武器停手。", "en": "Weapons stop at sunset."},
	"w_no_basic": {"zh": "没有基础白昼增伤可让。", "en": "There is no basic day damage to give."},
	"w_no_receiver": {"zh": "没有选接收的武器。", "en": "No weapon picked."},
	"w_receiver_gone": {"zh": "选的不是这一战自己出手的武器。", "en": "The pick does not strike on its own here."},
	"w_stopped": {"zh": "被对手挡住或免疫。", "en": "Stopped or immune."},
	"w_unsure": {"zh": "这一下的伤害有额外部分，算不准。", "en": "This hit has extra parts and can't be worked out."},
	"w_no_share": {"zh": "这一下没有白昼增伤。", "en": "No day damage on this hit."},
	"w_other": {"zh": "这一下不算。", "en": "This hit does not count."},
	"where": {"zh": "%s（%d 行 %d 列）", "en": "%s (row %d, col %d)"},     # QA-Sun-Run 同名辨认（裁定 2026-12-16）
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## QA-Sun-Run（裁定 2026-12-16）：[param board] 上和别的件同名的那些：uid → 左上格（整块背包从左上按 0 起算）。
## 只有一件的名字不在里面。选件键、战前键和战记都按这一条认
static func twins(board: GridInventory) -> Dictionary:
	var out := {}
	if board == null:
		return out
	var by_name := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst == null or inst.def == null:
			continue
		var shown := Names.of_item(inst)
		if not by_name.has(shown):
			by_name[shown] = []
		(by_name[shown] as Array).append(inst)
	for shown in by_name:
		var group: Array = by_name[shown]
		if group.size() > 1:
			for inst in group:
				out[(inst as ItemInstance).uid] = (inst as ItemInstance).origin
	return out


## 名字带上位置：「名字（r 行 c 列）」，从 1 起算，先行后列
static func where(shown: String, at: Vector2i) -> String:
	return tx("where") % [shown, at.y + 1, at.x + 1]


## 是不是借明 / 线索的战记
static func handles(p: Dictionary) -> bool:
	var e := String(p.get("effect", ""))
	return e == CLUE_KEY or e == CARRY_KEY


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(StatMath.to_float(v))


## 为什么不行（P07SunCarry 的拒绝 / 不算的原因）
static func why_text(why: String) -> String:
	match why:
		"no_sun", "always_day", "always_night", "overlap", "clock_stop", "no_basic", "no_receiver", "receiver_gone", "stopped", "unsure", "no_share":
			return tx("w_" + why)
	return tx("w_other")


## 战记的一句：线索那条或借明那条（[param name_of] uid → 道具名）。不是这两种返回空串
static func log_text(p: Dictionary, name_of: Callable) -> String:
	if String(p.get("effect", "")) == CLUE_KEY:
		return tx("clue_log") % [name_of.call(int(p.get("day_uid", 0))), name_of.call(int(p.get("night_uid", 0)))]
	if String(p.get("effect", "")) != CARRY_KEY:
		return ""
	var dry := tx("preview") if bool(p.get("dry", false)) else ""
	match String(p.get("act", "")):
		"open":
			return tx("l_open") % [TextTemplate.num(float(p.get("basic", 0.0))), name_of.call(int(p.get("recv", 0)))] + dry
		"closed":
			return tx("l_closed") % why_text(String(p.get("why", "")))
		"give":
			return tx("l_give") % [name_of.call(int(p.get("uid", 0))), num(int(p.get("diff", 0))), name_of.call(int(p.get("recv", 0)))] + dry
		"skip":
			return tx("l_skip") % [name_of.call(int(p.get("uid", 0))), why_text(String(p.get("why", "")))]
		"pass":
			return tx("l_pass") % name_of.call(int(p.get("uid", 0)))
		"cash":
			return tx("l_cash") % [name_of.call(int(p.get("uid", 0))), num(int(p.get("diff", 0)))] + dry
		"lapse":
			var day := String(p.get("why", "")) == "day_again"
			var body := tx("l_lapse_day" if day else "l_lapse_end") % num(int(p.get("diff", 0)))
			if int(p.get("seen", 0)) == 0 and day:
				body += tx("l_idle") % name_of.call(int(p.get("recv", 0)))
			return body
		"undo":
			return tx("l_undo")
		"landed":
			var ch := int(p.get("change", 0))
			var said := tx("l_more") % num(ch) if ch > 0 else (tx("l_less") % num(-ch) if ch < 0 else tx("l_same"))
			return said + ("" if bool(p.get("sure", false)) else tx("l_unsure")) + dry
	return ""
