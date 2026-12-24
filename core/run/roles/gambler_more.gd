## GAMBLER-05 赌徒的六张普通牌，奉哪位神都能选（docs/plans/2026-12-24-arrows-and-gambler.md 第二节）。
##
## 【手气正好】【记着这笔】：上一手的输赢管下一场，只看最后一手；【见好就收】：头几次赌赢给经验。
## 这三张和无信者的牌用同一条线：押得太少的（[method GamblerCards.enough]）不算，免得押 1 金来换。
## 【口袋里的零钱】：开宝箱给钱；【翻口袋】：没钱的时候输了退一点，押定时就锁进这一手。
## 【看牌的眼睛】：每张图第一次猜大小时多扣一张底牌（少算、照实、多算 1 件，机会一样），说出不会开的那一张。
## 说的那张先定，底牌从剩下两张里抽，所以说的一定是真的，剩下两张也还是各一半。只改这一手怎么算，不改搜到的东西
extends RefCounted

const T := preload("res://core/run/roles/gambler_table.gd")
const Cards := preload("res://core/run/roles/gambler_cards.gd")
const LUCKY := "lucky"
const OWED := "owed"
const CHANGE := "change"
const QUIT := "quit"
const LINING := "lining"
const EYE := "eye"
const LUCKY_PCT := 8
const OWED_ARMOR := 24
const CHANGE_COIN := 6
const QUIT_XP := 5
const QUIT_WINS := 3
## 选一次、两次，输了退百分之几
const LINING_PCT: Array[int] = [0, 50, 75]
const LINING_BELOW := 60
## 三张底牌：件数改多少
const DECK: Array[int] = [-1, 0, 1]
const PLAIN: Array[int] = [0]
## 记在 [member LevelModule.god_state]：上一手的输赢（还没打过下一场）、见好就收用掉几次
const LAST := "gambler_last"
const QUIT_USED := "gambler_quit"
## 记在 [method GamblerTable.state]：这张图开过的宝箱给了几次钱（点 → 几金）、看牌的眼睛用过没有
const CHESTS := "chests"
const EYE_USED := "eye_used"


static func rank(run: RunState, key: String) -> int:
	return Cards.Roles.rank(run, key)


#region 手气正好、记着这笔、见好就收
## 一手结了。和局、作废、空押、押得太少都不算输赢
static func on_close(run: RunState, row: Dictionary) -> void:
	var status := String(row["status"])
	if status == T.LOST and row.has("lining"):
		row["refund"] = row["lining"]
	var lv := LevelModule.of(run)
	if lv == null or status not in [T.WON, T.LOST] or int(row["stake"]) <= 0 \
			or not Cards.enough(run, String(row.get("kind", T.COIN)), int(row["stake"]), row.get("items", [])):
		return
	if rank(run, LUCKY) + rank(run, OWED) > 0:
		lv.god_state[LAST] = status
	if status == T.WON and rank(run, QUIT) > 0 and quit_left(run) > 0:
		lv.god_state[QUIT_USED] = int(lv.god_state.get(QUIT_USED, 0)) + 1
		lv.gain(QUIT_XP * rank(run, QUIT), Cards.XP_SOURCE)


## 有没有哪张牌要看押得够不够多
static func counting(run: RunState) -> bool:
	return rank(run, LUCKY) + rank(run, OWED) > 0 or (rank(run, QUIT) > 0 and quit_left(run) > 0)


static func quit_left(run: RunState) -> int:
	var lv := LevelModule.of(run)
	return maxi(0, QUIT_WINS - int(lv.god_state.get(QUIT_USED, 0))) if lv != null else 0


static func _last(run: RunState) -> String:
	var lv := LevelModule.of(run)
	return String(lv.god_state.get(LAST, "")) if lv != null else ""


## 下一场武器加几成
static func lucky_pct(run: RunState) -> int:
	return LUCKY_PCT * rank(run, LUCKY) if _last(run) == T.WON else 0


static func owed_armor(run: RunState) -> int:
	return OWED_ARMOR * rank(run, OWED) if _last(run) == T.LOST else 0


static func compile(run: RunState, spec: CombatantSpec) -> void:
	var pct := lucky_pct(run)
	if pct > 0 and run.board != null:
		var weapons := {}
		for it: ItemInstance in run.board.items():
			if it.def.has_tag(&"weapon"):
				weapons[it.uid] = pct
		if not weapons.is_empty():
			spec.amps.append(DamageAmp.for_items(LUCKY, weapons))
	var armor := owed_armor(run)
	if armor > 0:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += armor * StatMath.ONE


## 真的开打了：这一场用掉
static func on_fight(run: RunState) -> void:
	var lv := LevelModule.of(run)
	if lv != null:
		lv.god_state.erase(LAST)


static func notes(run: RunState) -> Array[PassiveNote]:
	var out: Array[PassiveNote] = []
	if lucky_pct(run) > 0:
		out.append(Cards._note(run, LUCKY, rank(run, LUCKY), UiText.t("bet.note_streak") % lucky_pct(run)))
	if owed_armor(run) > 0:
		out.append(Cards._note(run, OWED, rank(run, OWED), UiText.t("bet.note_owed") % owed_armor(run)))
	return out


## 改信清掉的是神的累积，这两样是赌桌上的
static func kept(god_state: Dictionary) -> Dictionary:
	var out := {}
	for key: String in [LAST, QUIT_USED]:
		if god_state.has(key):
			out[key] = god_state[key]
	return out
#endregion


#region 口袋里的零钱、翻口袋
## 开了一个宝箱；夹层、读档重开的同一个箱子不再给
static func on_chest(run: RunState, session: SearchSession) -> void:
	if session.kind != SearchSession.KIND_CHEST or session.node == null or not T.active(run):
		return
	var seen: Dictionary = T.state(run).get(CHESTS, {})
	var key := str(session.node.id)
	if rank(run, CHANGE) == 0 or seen.has(key):
		return
	seen[key] = run.wallet.earn(CHANGE_COIN * rank(run, CHANGE), &"gambler_change")
	T.state(run)[CHESTS] = seen


## 这张图靠宝箱多得了几金（界面比前后两次）
static func chest_coins(run: RunState) -> int:
	var sum := 0
	if T.active(run):
		for n: Variant in (T.state(run).get(CHESTS, {}) as Dictionary).values():
			sum += int(n)
	return sum


## 现在押 [param stake] 金，输了退几金
static func refund_of(run: RunState, stake: int) -> int:
	if rank(run, LINING) == 0 or run.wallet.balance >= LINING_BELOW:
		return 0
	@warning_ignore("integer_division")
	return stake * LINING_PCT[mini(rank(run, LINING), 2)] / 100


## 押金扣下之前叫
static func lock_refund(run: RunState, h: Dictionary) -> void:
	var back := refund_of(run, int(h["stake"]))
	if back > 0:
		h["lining"] = back
#endregion


#region 看牌的眼睛
## 接下来（或者桌上）这一手猜大小，底牌里哪一张不会开：−1、0、1；没有底牌 = 空
static func eye(run: RunState) -> Dictionary:
	if not T.active(run):
		return {}
	var h := T.hand(run)
	if not h.is_empty():
		return h.get("eye", {})
	if rank(run, EYE) == 0 or bool(T.state(run).get(EYE_USED, false)):
		return {}
	return deal(hash([run.run_seed, run.chapter.id if run.chapter != null else &"", "gambler_eye"]))


## 先定不会开的那张，再从剩下两张里抽底牌
static func deal(p_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var deck := DECK.duplicate()
	var out: int = deck[rng.randi_range(0, 2)]
	deck.erase(out)
	return {"out": out, "card": deck[rng.randi_range(0, 1)]}


## 玩家眼里还可能开的几张
static func eye_cards(run: RunState) -> Array[int]:
	var e := eye(run)
	if e.is_empty():
		return PLAIN
	var out := DECK.duplicate()
	out.erase(int(e["out"]))
	return out


static func lock_eye(run: RunState, h: Dictionary) -> void:
	if String(h["game"]) != T.SEARCH:
		return
	var e := eye(run)
	if not e.is_empty():
		h["eye"] = e
		T.state(run)[EYE_USED] = true


## 底牌翻开：这一手的件数改多少
static func opened(h: Dictionary) -> int:
	return int((h.get("eye", {}) as Dictionary).get("card", 0))


static func card_name(card: int) -> String:
	return UiText.t(["bet.eye_less", "bet.eye_same", "bet.eye_more"][card + 1])
#endregion


#region 选牌页
static func useful(run: RunState, id: StringName) -> bool:
	return id != Cards.card_id(QUIT) or quit_left(run) > 0


## 牌面后面接一句现在怎么样；没有可写的 = 空
static func now_line(run: RunState, id: StringName) -> String:
	match String(id).trim_prefix("card_gambler_"):
		LUCKY, OWED:
			return UiText.t("bet.now_least") % Cards.least_coin(run)
		QUIT:
			return UiText.t("bet.now_quit") % quit_left(run)
	return ""
#endregion
