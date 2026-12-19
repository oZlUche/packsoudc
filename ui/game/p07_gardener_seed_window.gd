## P07-L2-11 the gardener's "eat it or keep it" practice window. Marked "practice only".
## Two halves (chips at the top):
## Pouch (A1 and A2). Left: the cards held at the five qual slots, this chapter's points (search a natural or an
## ordinary point, buy one good at the shop), the pieces in hand (press: select), what to do with the selected piece
## (eat, cook, sell, entrust, put down, soup), the ground here (press: pick up), the card uses the open event allows
## (borrowed soil on the deal, a graft on the harvest), confirm or cancel a previewed use, fight, end the chapter (hand
## the selected piece on), undo, save and read back, the sample routes. Right: chapter, place, gold, experience, the
## pouch if a fight began now, the preview (what lapses, what is gained or lost), the kinds counted and why, every
## piece's source, place and reason, the chapter's histories, the last fight, the record.
## Fight (A1). Left: the scene (a constructed gardener with a real shortsword and salve against a constructed foe), the
## cards held, the counted kinds, the soup. Right: the result, the plan, the same fight with no card, the hits, the
## heals, the eight ids with no card / held but unused / used.
## Keys: [Start over], [Back]. Nothing is saved outside the window. Opened by tools/p07/p07_gardener_seed.gd and tests.
class_name P07GardenerSeedWindow
extends Window

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const K := preload("res://core/run/faith/p07_gardener_seed_cards.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")
const C := preload("res://core/run/faith/p07_gardener_seed_check.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const MAX_HELD := 5
const LOG_SHOWN := 14
const HITS_SHOWN := 8

const POUCH := "pouch"
const FIGHT := "fight"
const HALVES: Array[String] = [POUCH, FIGHT]

const TEXT := {
	"title": {"zh": "花匠 · 采集与留籽（演练）", "en": "Gardener · gather and keep the seed (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 点位、收获、价格、对手与标了构造的数值只供演练", "en": "Practice only, no real run · points, finds, prices, foe and constructed numbers are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"mode_pouch": {"zh": "采与留（A1 · A2）", "en": "Gather and keep (A1 · A2)"},
	"mode_fight": {"zh": "战斗对照（A1）", "en": "Fights (A1)"},
	"g_held": {"zh": "持牌（明确无信，五个质变位，每位一张）", "en": "Cards held (explicitly faithless, five qual slots, one each)"},
	"slot": {"zh": "%d 级 %s", "en": "Lv %d %s"},
	"generic": {"zh": "通用", "en": "Generic"},
	"m_full": {"zh": "五个质变位都满了，先放下一张", "en": "All five slots are taken; drop a card first"},
	"g_points": {"zh": "第 %d 章的点（自然点、普通点点一下搜；商店点一件买下）", "en": "Chapter %d's points (press a natural or ordinary point to search; a shop good to buy it)"},
	"point": {"zh": "%s %s", "en": "%s %s"},
	"point_done": {"zh": "%s %s（已搜）", "en": "%s %s (searched)"},
	"buy": {"zh": "%s 买%s %d 金", "en": "%s buy %s %d gold"},
	"g_hand": {"zh": "在手（点一下选中）", "en": "In hand (press to select)"},
	"hand_none": {"zh": "手里没有东西", "en": "Nothing in hand"},
	"piece": {"zh": "%d %s", "en": "%d %s"},
	"g_do": {"zh": "对选中的 %d %s", "en": "With the selected %d %s"},
	"pick_one": {"zh": "先选一件", "en": "Select a piece first"},
	"k_eat": {"zh": "生吃", "en": "Eat raw"},
	"k_cook": {"zh": "下锅（样本）", "en": "Cook (sample)"},
	"k_sell": {"zh": "卖 %d 金", "en": "Sell %d gold"},
	"k_entrust": {"zh": "托付", "en": "Entrust"},
	"k_drop": {"zh": "放在脚下", "en": "Put down here"},
	"k_soup": {"zh": "%s放这件", "en": "%s: this one"},
	"g_ground": {"zh": "脚下（%s，点一下捡起）", "en": "On the ground (%s, press to pick up)"},
	"g_event": {"zh": "这次事件可用的牌", "en": "Cards this event allows"},
	"ev_deal": {"zh": "刚在 %s 成交：%s", "en": "Just bought at %s: %s"},
	"ev_harvest": {"zh": "刚在 %s 收获：%s", "en": "Just harvested at %s: %s"},
	"ev_used": {"zh": "（这次已用过牌）", "en": " (a card was used on it)"},
	"k_soil": {"zh": "%s：%d %s", "en": "%s: %d %s"},
	"graft_head": {"zh": "%s：留 %d %s，放弃下面一件刚收获的", "en": "%s: keep %d %s, give up one just harvested below"},
	"graft_hint": {"zh": "%s：先选一件已带的异种可种物", "en": "%s: select a carried plantable of another kind first"},
	"g_confirm": {"zh": "确认前可取消", "en": "Cancel any time before confirming"},
	"k_yes": {"zh": "确认", "en": "Confirm"},
	"k_no": {"zh": "取消", "en": "Cancel"},
	"k_fight": {"zh": "开战", "en": "Fight"},
	"k_fight_soup": {"zh": "熬汤后开战", "en": "Soup, then fight"},
	"k_end": {"zh": "本章结束", "en": "End the chapter"},
	"k_hand": {"zh": "%s：章末交 %d %s", "en": "%s: hand on %d %s"},
	"k_undo": {"zh": "撤回一步", "en": "Undo"},
	"k_save": {"zh": "存档", "en": "Save"},
	"k_load": {"zh": "读回", "en": "Read back"},
	"g_routes": {"zh": "样本路线（持牌使用）", "en": "Sample routes (cards held and used)"},
	"status": {"zh": "第 %d 章 · 在 %s · 金 %d · 尝鲜经验 %d", "en": "Chapter %d · at %s · gold %d · first-taste experience %d"},
	"start_at": {"zh": "起点", "en": "the start"},
	"shield_now": {"zh": "若此刻开战：百草囊 %d 种 · 临时盾 %d%s", "en": "If a fight began now: pouch %d kinds · temporary shield %d%s"},
	"mix_now": {"zh": " · %s第一次有效治疗再回 %d", "en": " · %s: the first effective heal +%d"},
	"g_preview": {"zh": "预览（还没生效）", "en": "Preview (not done yet)"},
	"pv_shield": {"zh": "下战护盾 %d → %d · 种类 %d → %d", "en": "Next fight's shield %d → %d · kinds %d → %d"},
	"pv_gain": {"zh": "会计入：%s", "en": "Would count: %s"},
	"pv_lose": {"zh": "会不再计入：%s", "en": "Would stop counting: %s"},
	"pv_lapse": {"zh": "会失效的旧目标：%d %s", "en": "The old target that would lapse: %d %s"},
	"pv_none": {"zh": "没有会失效的旧目标", "en": "No old target lapses"},
	"pv_soup": {"zh": "%s放：%s · 开战时先扣这两件", "en": "%s: %s · both are used up when the fight starts"},
	"pv_hand": {"zh": "下一章若还带着：百草囊 %d 种 · 临时盾 %d", "en": "Next chapter, if still carried: pouch %d kinds · shield %d"},
	"pv_no": {"zh": "不行：%s", "en": "Cannot: %s"},
	"g_pouch": {"zh": "百草囊计入的种类（开战时快照，四种封顶）", "en": "Kinds the pouch counts (taken at the fight's start, four at most)"},
	"pouch_row": {"zh": "%s · %s%s", "en": "%s · %s%s"},
	"pouch_uids": {"zh": " · 编号 %s", "en": " · pieces %s"},
	"pouch_none": {"zh": "一种也没有", "en": "None"},
	"over_row": {"zh": "超过四种：%s", "en": "Past four kinds: %s"},
	"g_pieces": {"zh": "每件来源与计入", "en": "Each piece: where it came from, does it count"},
	"piece_row": {"zh": "%d %s · %s %s · 第 %d 章 · %s · %s", "en": "%d %s · %s %s · chapter %d · %s · %s"},
	"in_hand": {"zh": "在手", "en": "in hand"},
	"counts": {"zh": "计入（%s）", "en": "counts (%s)"},
	"no_count": {"zh": "不计（%s）", "en": "does not count (%s)"},
	"kind_by": {"zh": "，同种已计入", "en": "; its kind counts"},
	"g_history": {"zh": "本章记录", "en": "This chapter's history"},
	"h_p2": {"zh": "%s：%s", "en": "%s: %s"},
	"h_target": {"zh": "%s：%d %s（第 %d 章）", "en": "%s: %d %s (chapter %d)"},
	"h_none": {"zh": "还没有", "en": "none yet"},
	"g_last": {"zh": "最近一战", "en": "The last fight"},
	"last_row": {"zh": "第 %d 战：%d 种 · 临时盾 %d · 混种 +%s · 熬汤 +%s · 结束生命 %s / %s", "en": "Fight %d: %d kinds · shield %d · mix +%s · soup +%s · Health at the end %s / %s"},
	"last_kept": {"zh": "汤里的两种由%s保留：%s", "en": "%s keeps the soup's two kinds: %s"},
	"g_log": {"zh": "记录", "en": "Record"},
	"l_open": {"zh": "开始：手里 %d 件", "en": "Start: %d pieces in hand"},
	"l_take": {"zh": "%d 级拿了%s", "en": "Lv %d: took %s"},
	"l_search": {"zh": "搜 %s：%s · 下战护盾 %d", "en": "Searched %s: %s · next fight's shield %d"},
	"l_go": {"zh": "到 %s", "en": "To %s"},
	"l_buy": {"zh": "在 %s 买 %s，花 %d 金，剩 %d", "en": "At %s bought %s for %d gold, %d left"},
	"l_leave": {"zh": "%s %d %s · 下战护盾 %d → %d%s", "en": "%s %d %s · next fight's shield %d → %d%s"},
	"l_kept": {"zh": " · %s保留这种", "en": " · %s keeps the kind"},
	"l_xp": {"zh": " · %s +%d", "en": " · %s +%d"},
	"l_pick": {"zh": "捡起 %d %s · 下战护盾 %d → %d", "en": "Picked up %d %s · next fight's shield %d → %d"},
	"l_use": {"zh": "%s：%d %s · 下战护盾 %d → %d%s", "en": "%s: %d %s · next fight's shield %d → %d%s"},
	"l_lapse": {"zh": " · %d 失效", "en": " · %d lapses"},
	"l_fight": {"zh": "第 %d 战：%d 种 · 临时盾 %d · 结束生命 %s / %s", "en": "Fight %d: %d kinds · shield %d · Health at the end %s / %s"},
	"l_end": {"zh": "进入第 %d 章%s · 地上留下 %d 件 · 下战护盾 %d", "en": "Chapter %d%s · %d left on the ground · next fight's shield %d"},
	"l_hand": {"zh": "，%s交 %d", "en": ", %s hands on %d"},
	"m_saved": {"zh": "已存档：第 %d 章，%d 件在手，下战护盾 %d", "en": "Saved: chapter %d, %d in hand, next fight's shield %d"},
	"m_loaded": {"zh": "读回：章、在手的件、地上的件、记录与护盾都和存档时一样", "en": "Read back: chapter, pieces in hand and on the ground, record and shield as they were saved"},
	"m_load_bad": {"zh": "读回与存档时不一致", "en": "The read-back copy differs from the save"},
	"m_no_save": {"zh": "还没有存档", "en": "Nothing saved yet"},
	"m_nothing": {"zh": "没有可撤回的一步", "en": "Nothing to undo"},
	"m_cancel": {"zh": "已取消，什么都没变", "en": "Cancelled, nothing changed"},
	"m_done": {"zh": "已确认", "en": "Confirmed"},
	"g_scene": {"zh": "场景（构造角色：220 生命，真短剑、真伤药；对手为构造）", "en": "Scene (a constructed fighter: 220 Health, a real shortsword and salve; a constructed foe)"},
	"g_kinds": {"zh": "开战时计入的种类", "en": "Kinds counted at the start"},
	"kinds": {"zh": "%d 种", "en": "%d kinds"},
	"k_with_soup": {"zh": "战前用%s", "en": "Use %s before it"},
	"status_fight": {"zh": "%s · %s · 生命 %s / %s · %s 秒结束", "en": "%s · %s · Health %s / %s · ended at %s s"},
	"won": {"zh": "胜", "en": "won"},
	"lost": {"zh": "败", "en": "lost"},
	"timeout": {"zh": "时间到，双方都在", "en": "time up, both standing"},
	"g_plan": {"zh": "开战前", "en": "Before the fight"},
	"plan_row": {"zh": "百草囊 %d 种 · 临时盾 %d · %s +%d · %s %s", "en": "Pouch %d kinds · shield %d · %s +%d · %s %s"},
	"soup_on": {"zh": "回 24", "en": "heals 24"},
	"soup_off": {"zh": "不用", "en": "not used"},
	"g_with": {"zh": "同一场不持牌", "en": "The same fight with no card"},
	"with_row": {"zh": "结束生命 %s（持牌 %s）· 治疗合计 %s（持牌 %s）", "en": "Health at the end %s (with the cards %s) · healed %s (with the cards %s)"},
	"g_hits": {"zh": "挨的打", "en": "Hits taken"},
	"hit": {"zh": "%s 秒：原伤 %s · 临时盾 %s · 扣生命 %s", "en": "%s s: raw %s · shield %s · Health lost %s"},
	"hits_more": {"zh": "……另有 %d 下", "en": "... %d more"},
	"g_heals": {"zh": "治疗", "en": "Heals"},
	"heal": {"zh": "%s 秒：%s %s", "en": "%s s: %s %s"},
	"heal_none": {"zh": "没有回到生命", "en": "No Health came back"},
	"by_item": {"zh": "伤药", "en": "salve"},
	"by_mix": {"zh": "混种额外", "en": "mix extra"},
	"by_soup": {"zh": "熬汤", "en": "soup"},
	"fired_full": {"zh": "%s 秒：构造伤药在满血时触发，没有回到生命（不算有效治疗）", "en": "%s s: the constructed salve went off at full Health and healed nothing (not an effective heal)"},
	"soup_dead": {"zh": "%s 秒：一击从半血以上打到 0，熬汤作废", "en": "%s s: one hit from above half to 0, the soup does nothing"},
	"g_eight": {"zh": "八个 ID：无牌 / 持牌未用 / 使用", "en": "The eight ids: no card / held, unused / used"},
	"eight_row": {"zh": "%s %s：未用场景 %s / %s · 使用场景 %s / %s", "en": "%s %s: where it cannot act %s / %s · where it does %s / %s"},
	"eight_diff": {"zh": "实测 %d 张 · 差集：%s", "en": "%d tested · diff: %s"},
	"metric_hp": {"zh": "剩余生命", "en": "Health left"},
	"metric_shield": {"zh": "下战护盾", "en": "next fight's shield"},
	"metric_xp": {"zh": "尝鲜经验", "en": "first-taste experience"},
	"none": {"zh": "无", "en": "none"},
}

const CARD_TEXT := {
	"06P1": [{"zh": "混种", "en": "Mixed crops"}, {"zh": "携带至少 2 / 3 / 4 种合格作物时，每战第一次有效治疗额外回 4 / 8 / 12，只取最高", "en": "Carrying 2 / 3 / 4 kinds or more: the first effective heal of each fight heals 4 / 8 / 12 more, the highest only"}],
	"06P2": [{"zh": "留籽", "en": "Keep the seed"}, {"zh": "每章前两种实际吃掉或下锅的合格作物，吃掉最后一件本章仍各计 1 种；四种封顶", "en": "The first two counted kinds eaten or cooked each chapter still count this chapter after the last piece; four kinds at most"}],
	"06P3": [{"zh": "移苗", "en": "Transplant"}, {"zh": "每章前 2 种从普通搜索点亲手搜到的可种物，也按携带计入", "en": "The first 2 plantable kinds you find at ordinary search points each chapter count while carried"}],
	"06P4": [{"zh": "尝鲜", "en": "First taste"}, {"zh": "每章每种亲采合格作物第一次实吃得 3 基础经验，最多 4 种，不追补", "en": "Each chapter, eating each counted crop you gathered for the first time gives 3 base experience, 4 kinds at most, never back-filled"}],
	"06S1": [{"zh": "熬汤", "en": "Soup"}, {"zh": "战前：消耗两种不同合格实物各 1 件，本战第一次仍活着且低于半血时回 24", "en": "Before a fight: one piece each of two different counted crops is used up; the first time this fight you are alive and below half Health, heal 24"}],
	"06S2": [{"zh": "收种", "en": "Hand on"}, {"zh": "章末：本章采得且仍携带的 1 件，下章仍携带时计该种；不能连续移交同一件", "en": "At a chapter's end: one piece gathered this chapter and still carried counts next chapter while carried; never the same piece twice in a row"}],
	"06S3": [{"zh": "借地", "en": "Borrowed soil"}, {"zh": "普通商店成交后：本单 1 件可种物本章仍携带时计该种；只认最后一件", "en": "After an ordinary shop deal: one plantable of the deal counts this chapter while carried; only the last one"}],
	"06S4": [{"zh": "接枝", "en": "Graft"}, {"zh": "自然点收获时：放弃 1 件刚搜到的可种物，让 1 件已携带的异种可种物本章计入；最多 1 件", "en": "At a natural harvest: give up one plantable just found so that one carried plantable of another kind counts this chapter; one at a time"}],
}

const SCENE_TEXT := {
	"a1_none": {"zh": "无牌 0 种", "en": "No card, 0 kinds"},
	"a1_one": {"zh": "三份同种", "en": "Three of one kind"},
	"a1_four": {"zh": "四种", "en": "Four kinds"},
	"a1_mix": {"zh": "混种四种", "en": "Mix, four kinds"},
	"a1_mix_two": {"zh": "混种两种", "en": "Mix, two kinds"},
	"a1_mix_one": {"zh": "混种一种", "en": "Mix, one kind"},
	"a1_mix_full": {"zh": "先遇满血治疗", "en": "A heal at full Health first"},
	"a1_soup": {"zh": "熬汤低于半血", "en": "Soup, below half"},
	"a1_soup_half": {"zh": "熬汤恰好半血", "en": "Soup, exactly half"},
	"a1_soup_full": {"zh": "熬汤满血", "en": "Soup, full Health"},
	"a1_soup_lethal": {"zh": "熬汤致死", "en": "Soup, lethal"},
	"a1_soup_mix": {"zh": "熬汤加混种", "en": "Soup and mix"},
}

const ROUTE_TEXT := {
	"eat_last": {"zh": "吃掉唯一的蜜瓜", "en": "Eat the only honeydew"},
	"eat_own": {"zh": "吃自带的蜜柚", "en": "Eat the pomelo brought along"},
	"plain": {"zh": "普通点搜大头菜", "en": "A turnip from an ordinary point"},
	"natural": {"zh": "只搜自然点", "en": "Natural points only"},
	"hand_on": {"zh": "章末交蜜瓜", "en": "Hand the honeydew on"},
	"soil": {"zh": "买黑豆借地", "en": "Buy a bean, borrowed soil"},
	"graft": {"zh": "放弃一份黑豆换山梨", "en": "A bean given up for the pear"},
}
const ROUTE_CARD := {"eat_last": ["06P2", "06P4"], "eat_own": ["06P2", "06P4"], "plain": ["06P3"], "natural": ["06P3"],
	"hand_on": ["06S2"], "soil": ["06S3"], "graft": ["06S4"]}

const SRC_TEXT := {
	"natural": {"zh": "自然点", "en": "natural point"}, "plain": {"zh": "普通点", "en": "ordinary point"},
	"own": {"zh": "自带", "en": "brought along"}, "gift": {"zh": "赠送", "en": "gift"}, "shop": {"zh": "购买", "en": "bought"},
	"made": {"zh": "变形产物", "en": "made"},
}
const KIND_TEXT := {"natural": {"zh": "自然点", "en": "Natural"}, "plain": {"zh": "普通点", "en": "Ordinary"},
	"shop": {"zh": "商店", "en": "Shop"}}
const GONE_TEXT := {
	"eaten": {"zh": "已吃", "en": "eaten"}, "cooked": {"zh": "已下锅", "en": "cooked"}, "soup": {"zh": "已熬汤", "en": "in the soup"},
	"sold": {"zh": "已卖", "en": "sold"}, "entrusted": {"zh": "已托付", "en": "entrusted"},
	"dropped": {"zh": "在 %s 的地上", "en": "on the ground at %s"}, "given": {"zh": "已放弃（接枝）", "en": "given up (graft)"},
	"left": {"zh": "留在上章", "en": "left behind"},
}
const LEAVE_TEXT := {"eat": {"zh": "吃了", "en": "Ate"}, "cook": {"zh": "下锅", "en": "Cooked"}, "sold": {"zh": "卖了", "en": "Sold"},
	"entrusted": {"zh": "托付", "en": "Entrusted"}, "drop": {"zh": "放下", "en": "Put down"}}

const WHY_TEXT := {
	"natural": {"zh": "本章自然点采得", "en": "found at a natural point this chapter"},
	"not_plant": {"zh": "不是可种物", "en": "not plantable"},
	"source": {"zh": "来源不计", "en": "its source does not count"},
	"plain": {"zh": "普通点所得", "en": "from an ordinary point"},
	"old": {"zh": "上章所得", "en": "from an earlier chapter"},
	"gone": {"zh": "已不在手", "en": "not in hand"},
	"over": {"zh": "超过四种", "en": "past four kinds"},
	"not_held": {"zh": "没持这张牌", "en": "that card is not held"},
	"no_event": {"zh": "现在没有可用的事件", "en": "no event is open for it"},
	"used": {"zh": "这次事件已用过", "en": "used on this event already"},
	"not_here": {"zh": "不是这次可选的", "en": "not one this can take"},
	"same": {"zh": "同一种", "en": "the same kind"},
	"not_counted": {"zh": "有一件现在不计入", "en": "one of them does not count now"},
	"not_this": {"zh": "不是本章自然点采得", "en": "not found at a natural point this chapter"},
	"again": {"zh": "上一次刚交过这件", "en": "handed on last time"},
	"counted": {"zh": "这种已经计入", "en": "that kind counts already"},
	"not_edible": {"zh": "跑图里不能生吃", "en": "cannot be eaten raw on the road"},
	"not_food": {"zh": "不是食材", "en": "not an ingredient"},
	"other_chapter": {"zh": "不是本章的点", "en": "not a point of this chapter"},
	"searched": {"zh": "本章已搜过", "en": "searched already this chapter"},
	"not_search": {"zh": "商店不能搜", "en": "a shop is not searched"},
	"not_shop": {"zh": "不是商店", "en": "not a shop"},
	"no_gold": {"zh": "金不够", "en": "not enough gold"},
	"not_on_ground": {"zh": "不在脚下", "en": "not on the ground here"},
	"last_chapter": {"zh": "演练只有三章", "en": "the practice has three chapters"},
	"need_two": {"zh": "要两件", "en": "two pieces are needed"},
}

## The practice's state, the window's own
var half := POUCH
## Pouch: {cards, acts (practice acts after the takes), sel, soup [uids], pending {kind, a, b}, preset}
var pouch_st: Dictionary = {}
var practice: P07GardenerSeedPractice = null
## A save made in the window: {text, acts, cards, mark}
var saved: Dictionary = {}
var last_fight: Dictionary = {}
## Fight: {scene, held, kinds, soup}
var fight_st: Dictionary = {}
var fight_out: Dictionary = {}
var fight_bare: Dictionary = {}
var message := ""

static var _eight: Dictionary = {}

var half_keys: Dictionary = {}
var card_keys: Dictionary = {}
var point_keys: Dictionary = {}
var buy_keys: Dictionary = {}
var piece_keys: Dictionary = {}
var do_keys: Dictionary = {}
var floor_keys: Dictionary = {}
var event_keys: Dictionary = {}
var confirm_keys: Dictionary = {}
var act_keys: Dictionary = {}
var route_keys: Dictionary = {}
var scene_keys: Dictionary = {}
var kind_keys: Dictionary = {}
var soup_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _keep_left := 0
## The choice the left column scrolls to once the layout settles: the confirm keys of a pending use, or the
## keys for a newly selected piece; null keeps the old scroll
var _reveal_at: Control = null
var _seen := ""
var _opened_with := POUCH


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func why_text(why: String) -> String:
	return UiText.pick(WHY_TEXT[why], why) if WHY_TEXT.has(why) else why


static func card_name(id: String) -> String:
	if id == K.GENERIC:
		return tx("generic")
	return "【%s】" % UiText.pick(CARD_TEXT[id][0], id) if CARD_TEXT.has(id) else id


static func card_rule(id: String) -> String:
	return UiText.pick(CARD_TEXT[id][1], "") if CARD_TEXT.has(id) else ""


static func reason_text(why: String) -> String:
	match why:
		R.R_P2:
			return card_name("06P2")
		R.R_P3:
			return card_name("06P3")
		R.R_S2:
			return card_name("06S2")
		R.R_S3:
			return card_name("06S3")
		R.R_S4:
			return card_name("06S4")
	return why_text(why)


static func scene_name(s: String) -> String:
	return UiText.pick(SCENE_TEXT[s], s) if SCENE_TEXT.has(s) else s


static func route_name(r: String) -> String:
	return UiText.pick(ROUTE_TEXT[r], r) if ROUTE_TEXT.has(r) else r


static func item_name(id: String) -> String:
	return R.name_of(id)


static func src_name(src: String) -> String:
	return UiText.pick(SRC_TEXT[src], src) if SRC_TEXT.has(src) else src


static func point_name(key: String) -> String:
	if key == P.START_AT:
		return tx("start_at")
	var k := PT.kind_of(key)
	return tx("point") % [UiText.pick(KIND_TEXT[k], k), key] if KIND_TEXT.has(k) else key


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.005 else ("%.2f" % f).rstrip("0").rstrip(".")


static func t_of(v: int) -> String:
	return "%.1f" % StatMath.to_float(v)


static func names_of(ids: Array) -> String:
	var parts: PackedStringArray = []
	for id in ids:
		parts.append(item_name(String(id)))
	return "、".join(parts) if UiText.lang == "zh" else ", ".join(parts)


## at: "pouch", "fight", a scene of [constant P07GardenerSeedFight.SCENES], or "route:<route>"
static func open(host: Node, at: String = POUCH) -> P07GardenerSeedWindow:
	if host == null:
		return null
	var w := P07GardenerSeedWindow.new()
	host.add_child(w)
	w.start(at)
	return w


func start(at: String) -> void:
	title = tx("title")
	transient = true
	exclusive = true
	unresizable = true
	content_scale_size = DESIGN
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var stone := PanelContainer.new()
	UiTheme.stone(stone, UiTheme.ART_STONE_SLATE, 0)
	add_child(stone)
	stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := Control.new()
	stone.add_child(bg)
	_badge = Label.new()
	_badge.position = Vector2(26, 12)
	_badge.size = Vector2(1128, 36)
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Report", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	_opened_with = at
	_begin(at)
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	# never shown, never disabled: a disabled mode would widen the column to its widest key and run it into the other
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


static func _trip_cards(key: String) -> Array:
	var out: Array = []
	for c in K.TRIPS[key]:
		if String(c) != K.GENERIC:
			out.append(String(c))
	return out


func _begin(at: String) -> void:
	pouch_st = {"cards": _trip_cards(K.TRIP_EAT), "acts": [], "sel": 0, "soup": [], "pending": {}, "preset": ""}
	fight_st = {"scene": "a1_mix", "held": [], "kinds": 0, "soup": false}
	saved = {}
	message = ""
	_replay_pouch(false)
	if at.begins_with("route:"):
		pick_route(at.substr(6))
		return
	if F.SCENES.has(at):
		pick_scene(at)
		return
	half = FIGHT if at == FIGHT else POUCH
	if half == FIGHT:
		pick_scene("a1_mix")
		return
	_refresh()


#region pouch actions
func pick_half(m: String) -> void:
	if _closed or not HALVES.has(m) or m == half:
		return
	half = m
	message = ""
	if half == FIGHT and fight_out.is_empty():
		pick_scene(String(fight_st["scene"]))
		return
	_refresh()


## Hold or drop a card (five at most): the pouch half's cards or the fight half's
func toggle_card(c: String) -> void:
	if _closed or not K.ALL.has(c):
		return
	var held: Array = pouch_st["cards"] if half == POUCH else fight_st["held"]
	message = ""
	if held.has(c):
		held.erase(c)
	elif held.size() >= MAX_HELD:
		message = tx("m_full")
	else:
		held.append(c)
	if half == POUCH:
		pouch_st["preset"] = ""
		_replay_pouch()
	else:
		_replay_fight()


func search_at(key: String) -> void:
	_act(["search", key])


func buy_one(key: String, id: String) -> void:
	_act(["buy", key, [id]])


func select(uid: int) -> void:
	if _closed:
		return
	pouch_st["sel"] = 0 if int(pouch_st["sel"]) == uid else uid
	message = ""
	_refresh()


## eat / cook / sold / entrusted / drop on the selected piece
func do_sel(verb: String) -> void:
	var uid := int(pouch_st["sel"])
	if uid <= 0:
		message = tx("pick_one")
		_refresh()
		return
	_act([verb, uid])


func pick_up(uid: int) -> void:
	_act(["pick", uid])


## 06S1: put the selected piece in the soup (or take it out); two at most
func toggle_soup() -> void:
	if _closed:
		return
	var uid := int(pouch_st["sel"])
	var soup: Array = pouch_st["soup"]
	message = ""
	if uid <= 0:
		message = tx("pick_one")
	elif soup.has(uid):
		soup.erase(uid)
	else:
		if soup.size() >= 2:
			soup.pop_front()
		soup.append(uid)
	pouch_st["pending"] = {"kind": "soup"} if not soup.is_empty() else {}
	_refresh()


## A card use to preview: soil (a), graft (a given up, b kept), hand (a)
func ask(kind: String, a: int, b: int = 0) -> void:
	if _closed:
		return
	pouch_st["pending"] = {"kind": kind, "a": a, "b": b}
	message = ""
	_refresh()


## The preview of the pending use: the practice's look, or {} when nothing is pending
func preview() -> Dictionary:
	var pd: Dictionary = pouch_st["pending"]
	match String(pd.get("kind", "")):
		"soil":
			return practice.soil_look(int(pd["a"]))
		"graft":
			return practice.graft_look(int(pd["a"]), int(pd["b"]))
		"hand":
			return practice.hand_on_look(int(pd["a"]))
		"soup":
			var soup: Array = pouch_st["soup"]
			if soup.size() < 2:
				return {"why": "need_two"}
			return practice.soup_look(int(soup[0]), int(soup[1]))
	return {}


func confirm() -> void:
	if _closed:
		return
	var pd: Dictionary = pouch_st["pending"]
	match String(pd.get("kind", "")):
		"soil":
			_act(["soil", int(pd["a"])])
		"graft":
			_act(["graft", int(pd["a"]), int(pd["b"])])
		"hand":
			_act(["end", int(pd["a"])])
		"soup":
			fight_now()
	if String(message) == "":
		message = tx("m_done")
		_refresh()


func cancel() -> void:
	if _closed:
		return
	pouch_st["pending"] = {}
	pouch_st["soup"] = []
	message = tx("m_cancel")
	_refresh()


func fight_now() -> void:
	var soup: Array = (pouch_st["soup"] as Array).duplicate()
	_act(["fight", soup if soup.size() == 2 else [], {}])


func end_now() -> void:
	_act(["end", 0])


## One act on the practice; kept when it goes, else its reason is the message
func _act(a: Array) -> void:
	if _closed:
		return
	message = ""
	var why := _apply(practice, a)
	if why == R.X_OK:
		(pouch_st["acts"] as Array).append(a)
		pouch_st["preset"] = ""
		pouch_st["pending"] = {}
		pouch_st["soup"] = []
		if practice.piece(int(pouch_st["sel"])).is_empty() or not bool(practice.piece(int(pouch_st["sel"]))["held"]):
			pouch_st["sel"] = 0
	else:
		message = why_text(why)
	_refresh()


func _apply(p: P07GardenerSeedPractice, a: Array) -> String:
	if String(a[0]) == "fight":
		var res := p.fight({"soup": a[1], "row": a[2]})
		if String(res["why"]) == R.X_OK:
			last_fight = res["out"]
		return String(res["why"])
	return p.replay(a)


func undo() -> void:
	if _closed:
		return
	var acts: Array = pouch_st["acts"]
	if acts.is_empty():
		message = tx("m_nothing")
		_refresh()
		return
	acts.pop_back()
	pouch_st["preset"] = ""
	message = ""
	_replay_pouch()


func save_now() -> void:
	if _closed:
		return
	saved = {"text": JSON.stringify(practice.to_dict()), "acts": (pouch_st["acts"] as Array).duplicate(true),
		"cards": (pouch_st["cards"] as Array).duplicate(), "mark": _mark(practice)}
	message = tx("m_saved") % [practice.chapter(), practice.held_pieces().size(), practice.shield_now()]
	_refresh()


func load_saved() -> void:
	if _closed:
		return
	if saved.is_empty():
		message = tx("m_no_save")
		_refresh()
		return
	var parsed: Variant = JSON.parse_string(String(saved["text"]))
	var back := P.from_dict(parsed if parsed is Dictionary else {})
	if _mark(back) != saved["mark"]:
		message = tx("m_load_bad")
		_refresh()
		return
	practice = back
	pouch_st["acts"] = (saved["acts"] as Array).duplicate(true)
	pouch_st["cards"] = (saved["cards"] as Array).duplicate()
	pouch_st["preset"] = ""
	pouch_st["pending"] = {}
	pouch_st["soup"] = []
	pouch_st["sel"] = 0
	message = tx("m_loaded")
	_refresh()


## What a read-back must keep
static func _mark(p: P07GardenerSeedPractice) -> Array:
	return [p.chapter(), p.here(), p.gold(), int(p.record["xp"]), p.pieces().size(), p.held_pieces().size(),
		(p.record["log"] as Array).size(), p.shield_now(), p.pouch()["rows"].size(), p.ground()]


## Start the pouch half again with [param cards] held (nothing done yet)
func fresh(cards: Array) -> void:
	if _closed:
		return
	half = POUCH
	pouch_st = {"cards": cards.slice(0, MAX_HELD), "acts": [], "sel": 0, "soup": [], "pending": {}, "preset": ""}
	message = ""
	_replay_pouch()


## A sample route with its card held and used
func pick_route(route: String) -> void:
	if _closed or not P.ROUTES.has(route):
		return
	half = POUCH
	var cards: Array = (ROUTE_CARD.get(route, []) as Array).duplicate()
	var p := P.run_route(route, P.USE, {"cards": cards})
	var acts: Array = []
	for a in p.acts:
		if String(a[0]) != "take":
			acts.append((a as Array).duplicate(true))
	pouch_st = {"cards": cards, "acts": acts, "sel": 0, "soup": [], "pending": {}, "preset": route}
	message = ""
	_replay_pouch()


## The pouch half from the start: the cards, then every act kept (one that no longer goes is dropped)
func _replay_pouch(draw_now: bool = true) -> void:
	practice = P.open(pouch_st["cards"])
	last_fight = {}
	var kept: Array = []
	for a in pouch_st["acts"]:
		if _apply(practice, a) == R.X_OK:
			kept.append(a)
	pouch_st["acts"] = kept
	var sel := practice.piece(int(pouch_st["sel"]))
	if sel.is_empty() or not bool(sel["held"]):
		pouch_st["sel"] = 0
	if draw_now:
		_refresh()
#endregion


#region fight actions
func pick_scene(s: String) -> void:
	if _closed or not F.SCENES.has(s):
		return
	half = FIGHT
	var row: Dictionary = F.SCENES[s]
	fight_st["scene"] = s
	fight_st["held"] = (row.get("held", []) as Array).duplicate()
	fight_st["kinds"] = int(row.get("kinds", 0))
	fight_st["soup"] = bool(row.get("soup", false))
	message = ""
	_replay_fight()


func set_kinds(v: int) -> void:
	if _closed:
		return
	fight_st["kinds"] = clampi(v, 0, int(R.NUMBERS["max_kinds"]))
	_replay_fight()


func toggle_fight_soup() -> void:
	if _closed:
		return
	fight_st["soup"] = not bool(fight_st["soup"])
	_replay_fight()


func _replay_fight() -> void:
	var scene := String(fight_st["scene"])
	fight_out = F.play(scene, {"held": fight_st["held"], "kinds": fight_st["kinds"], "soup": fight_st["soup"]})
	fight_bare = F.play(scene, {"held": [], "kinds": fight_st["kinds"], "soup": false})
	if _eight.is_empty():
		_eight = C.eight_ids()
	_refresh()


func restart() -> void:
	if _closed:
		return
	_begin(_opened_with)


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region pouch texts
func status_lines() -> Array[String]:
	var p := practice
	var bag := p.pouch()
	var mix := tx("mix_now") % [card_name("06P1"), int(bag["p1"])] if int(bag["p1"]) > 0 else ""
	var res: Array[String] = []
	res.append(tx("status") % [p.chapter(), point_name(p.here()), p.gold(), int(p.record["xp"])])
	res.append(tx("shield_now") % [int(bag["kinds"]), int(bag["shield"]), mix])
	return res


func preview_lines() -> Array[String]:
	var res: Array[String] = []
	var pd: Dictionary = pouch_st["pending"]
	var kind := String(pd.get("kind", ""))
	if kind == "":
		return res
	var look := preview()
	if kind == "soup":
		var soup: PackedStringArray = []
		for u in pouch_st["soup"]:
			soup.append(str(int(u)) + " " + item_name(String(practice.piece(int(u)).get("id", ""))))
		res.append(tx("pv_soup") % [card_name("06S1"), " + ".join(soup)])
	if String(look.get("why", "")) != R.X_OK:
		res.append(tx("pv_no") % why_text(String(look.get("why", ""))))
		return res
	if kind == "hand":
		var nx: Dictionary = look["next"]
		res.append(tx("pv_hand") % [int(nx["kinds"]), int(nx["shield"])])
		return res
	var d: Dictionary = look["diff"]
	res.append(tx("pv_shield") % [int(d["shield_from"]), int(d["shield_to"]), int(d["kinds_from"]), int(d["kinds_to"])])
	if not (d["gain"] as Array).is_empty():
		res.append(tx("pv_gain") % names_of(d["gain"]))
	if not (d["lose"] as Array).is_empty():
		res.append(tx("pv_lose") % names_of(d["lose"]))
	if kind != "soup":
		var lapse := int(look.get("lapse", 0))
		res.append(tx("pv_lapse") % [lapse, item_name(String(practice.piece(lapse)["id"]))] if lapse > 0 else tx("pv_none"))
	return res


func pouch_lines() -> Array[String]:
	var res: Array[String] = []
	var bag := practice.pouch()
	for row in bag["rows"]:
		var uids: PackedStringArray = []
		for u in row["uids"]:
			uids.append(str(int(u)))
		res.append(tx("pouch_row") % [item_name(String(row["id"])), reason_text(String(row["why"])),
			tx("pouch_uids") % " ".join(uids) if not uids.is_empty() else ""])
	if res.is_empty():
		res.append(tx("pouch_none"))
	if not (bag["over"] as Array).is_empty():
		var ids: Array = []
		for o in bag["over"]:
			ids.append(String(o["id"]))
		res.append(tx("over_row") % names_of(ids))
	return res


func piece_lines() -> Array[String]:
	var res: Array[String] = []
	for r in practice.piece_rows():
		var row := r as Dictionary
		var where := tx("in_hand")
		var gone := String(row["gone"])
		if gone != "":
			where = UiText.pick(GONE_TEXT[gone], gone) if GONE_TEXT.has(gone) else gone
			if gone == "dropped":
				where = where % String(row["ground"])
		var stand := tx("counts") % reason_text(String(row["why"])) if bool(row["counts"]) else tx("no_count") % (
			why_text(String(row["why"])) + (tx("kind_by") if bool(row["kind"]) and bool(row["held"]) else ""))
		res.append(tx("piece_row") % [int(row["uid"]), item_name(String(row["id"])), src_name(String(row["src"])),
			String(row["at"]) if String(row["at"]) != P.START_AT else "", int(row["ch"]), where, stand])
	return res


func history_lines() -> Array[String]:
	var res: Array[String] = []
	var rec := practice.record
	var ch := practice.chapter()
	for pair in [["06P2", R.kept(rec, ch)], ["06P3", R.plain_first(rec, ch)], ["06P4", R.tasted(rec, ch)]]:
		if practice.holds(String(pair[0])):
			res.append(tx("h_p2") % [card_name(String(pair[0])), names_of(pair[1]) if not (pair[1] as Array).is_empty() else tx("h_none")])
	for pair in [["06S2", "s2", "from"], ["06S3", "s3", "ch"], ["06S4", "s4", "ch"]]:
		if not practice.holds(String(pair[0])):
			continue
		var tg: Dictionary = rec.get(String(pair[1]), {})
		var uid := int(tg.get("uid", 0))
		if uid > 0:
			res.append(tx("h_target") % [card_name(String(pair[0])), uid, item_name(String(practice.piece(uid)["id"])),
				int(tg.get(String(pair[2]), 0))])
		else:
			res.append(tx("h_p2") % [card_name(String(pair[0])), tx("h_none")])
	return res


func last_lines() -> Array[String]:
	var res: Array[String] = []
	var fights: Array = practice.record["fights"]
	if fights.is_empty():
		return res
	var f: Dictionary = fights[fights.size() - 1]
	res.append(tx("last_row") % [int(f["n"]), int(f["kinds"]), int(f["shield"]), n(int(f["mix"])), n(int(f["souped"])),
		n(int(f["hp"])), n(int(f["max"]))])
	if not (f["kept"] as Array).is_empty():
		res.append(tx("last_kept") % [card_name("06P2"), names_of(f["kept"])])
	return res


func log_lines() -> Array[String]:
	var res: Array[String] = []
	for row in practice.record["log"]:
		var d := row as Dictionary
		match String(d["act"]):
			"open":
				res.append(tx("l_open") % int(d["pieces"]))
			"take":
				res.append(tx("l_take") % [int(d["slot"]), card_name(String(d["card"]))])
			"search":
				var ids: Array = []
				for u in d["uids"]:
					ids.append(String(practice.piece(int(u))["id"]))
				res.append(tx("l_search") % [point_name(String(d["at"])), names_of(ids), int(d["shield"])])
			"go":
				res.append(tx("l_go") % point_name(String(d["at"])))
			"buy":
				var ids: Array = []
				for u in d["uids"]:
					ids.append(String(practice.piece(int(u))["id"]))
				res.append(tx("l_buy") % [point_name(String(d["at"])), names_of(ids), int(d["cost"]), int(d["gold"])])
			"eat", "cook", "sold", "entrusted", "drop":
				var more := ""
				if bool(d.get("kept", false)):
					more += tx("l_kept") % card_name("06P2")
				if int(d.get("xp", 0)) > 0:
					more += tx("l_xp") % [card_name("06P4"), int(d["xp"])]
				res.append(tx("l_leave") % [UiText.pick(LEAVE_TEXT[String(d["act"])], ""), int(d["uid"]), item_name(String(d["id"])),
					int(d["from"]), int(d["to"]), more])
			"pick":
				res.append(tx("l_pick") % [int(d["uid"]), item_name(String(d["id"])), int(d["from"]), int(d["to"])])
			"soil", "graft":
				var lapse := tx("l_lapse") % int(d["lapse"]) if int(d["lapse"]) > 0 else ""
				res.append(tx("l_use") % [card_name("06S3" if String(d["act"]) == "soil" else "06S4"), int(d["uid"]),
					item_name(String(d["id"])), int(d["from"]), int(d["to"]), lapse])
			"fight":
				res.append(tx("l_fight") % [int(d["n"]), int(d["kinds"]), int(d["shield"]), n(int(d["hp"])), n(int(d["max"]))])
			"end":
				var hand := tx("l_hand") % [card_name("06S2"), int(d["uid"])] if int(d["uid"]) > 0 else ""
				res.append(tx("l_end") % [int(d["to"]), hand, int(d["left"]), int(d["shield"])])
	if res.size() > LOG_SHOWN:
		res = res.slice(res.size() - LOG_SHOWN)
	return res
#endregion


#region fight texts
func status_fight() -> String:
	var w := int(fight_out["winner"])
	var how := tx("won") if w == 0 else (tx("lost") if w == 1 else tx("timeout"))
	return tx("status_fight") % [scene_name(String(fight_st["scene"])), how, n(int(fight_out["my_hp"])),
		n(int(fight_out["my_max"])), t_of(int(fight_out["end"]))]


func plan_line() -> String:
	var plan: Dictionary = fight_out["plan"]
	return tx("plan_row") % [int(plan["kinds"]), int(plan["shield"]), card_name("06P1"), int(plan["p1"]), card_name("06S1"),
		tx("soup_on") if int(plan["soup"]) > 0 else tx("soup_off")]


func with_line() -> String:
	return tx("with_row") % [n(int(fight_bare["my_hp"])), n(int(fight_out["my_hp"])), n(F.healed(fight_bare)),
		n(F.healed(fight_out))]


func hit_lines() -> Array[String]:
	var res: Array[String] = []
	var all: Array = fight_out["taken"]
	for i in mini(all.size(), HITS_SHOWN):
		var h: Dictionary = all[i]
		res.append(tx("hit") % [t_of(int(h["t"])), n(int(h["raw"])), n(int(h["shield"])), n(int(h["amount"]))])
	if all.size() > HITS_SHOWN:
		res.append(tx("hits_more") % (all.size() - HITS_SHOWN))
	return res


func heal_lines() -> Array[String]:
	var res: Array[String] = []
	for f in fight_out["fired"]:
		if String(f["key"]) == F.SALVE_FULL:
			res.append(tx("fired_full") % t_of(int(f["t"])))
	for h in fight_out["heals"]:
		res.append(tx("heal") % [t_of(int(h["t"])), tx("by_" + String(h["by"])), n(int(h["amount"]))])
	var soup: Dictionary = fight_out["soup"]
	if not soup.is_empty() and String(soup["act"]) == E.A_SOUP_DEAD:
		res.append(tx("soup_dead") % t_of(int(soup["t"])))
	if (fight_out["heals"] as Array).is_empty():
		res.append(tx("heal_none"))
	return res


func eight_lines() -> Array[String]:
	var res: Array[String] = []
	if _eight.is_empty():
		return res
	for r in _eight["rows"]:
		var d := r as Dictionary
		var m := String(d["metric"])
		var vals: Array = []
		for k in ["none_unused", "held_unused", "none_used", "used"]:
			vals.append(n(int(d[k])) if m == "hp" else str(int(d[k])))
		res.append(tx("eight_row") % [card_name(String(d["card"])), tx("metric_" + m), vals[0], vals[1], vals[2], vals[3]])
	var diff: PackedStringArray = []
	for c in _eight["diff"]:
		diff.append(card_name(String(c)))
	res.append(tx("eight_diff") % [(_eight["tested"] as Array).size(), "、".join(diff) if not diff.is_empty() else tx("none")])
	return res
#endregion


#region layout
func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


static func _text_of(box: Node) -> String:
	var res: Array = []
	if box == null:
		return ""
	for nd in box.find_children("*", "", true, false):
		if nd is Label:
			res.append((nd as Label).text)
		elif nd is Button:
			res.append((nd as Button).text)
	return "\n".join(res)


func _line_in(box: Node, text: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = text
	box.add_child(label)
	return label


func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _flow(box: Node, nm: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = nm
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(flow)
	return flow


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	flow.add_child(b)
	return b


## The chips shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in [["m", half_keys], ["h", card_keys], ["p", point_keys], ["b", buy_keys], ["i", piece_keys], ["a", do_keys],
			["g", floor_keys], ["e", event_keys], ["q", confirm_keys], ["k", act_keys], ["r", route_keys], ["s", scene_keys],
			["n", kind_keys], ["u", soup_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res


func slots_line(held: Array) -> String:
	var parts: PackedStringArray = []
	var picks := K.picks_for(held)
	for p in picks:
		parts.append(tx("slot") % [int(p["slot"]), card_name(String(p["card"]))])
	var i := picks.size()
	while i < K.SLOTS.size():
		parts.append(tx("slot") % [K.SLOTS[i], card_name(K.GENERIC)])
		i += 1
	return " · ".join(parts)


func _cards_group(held: Array) -> void:
	_line_in(_list, tx("g_held"), 17, GOLD)
	var cf := _flow(_list, "Cards")
	for c in K.ALL:
		var cid := c
		card_keys[c] = _chip(cf, card_name(c), held.has(c), func(): toggle_card(cid))
	_line_in(_list, slots_line(held), 13, DIM)


func _rules_of(held: Array) -> void:
	for c in K.ALL:
		if held.has(c):
			_line_in(_list, "%s %s" % [card_name(c), card_rule(c)], 13, DIM)


func _refresh_list() -> void:
	_clear(_list)
	for d in [half_keys, card_keys, point_keys, buy_keys, piece_keys, do_keys, floor_keys, event_keys, confirm_keys, act_keys,
			route_keys, scene_keys, kind_keys, soup_keys]:
		d.clear()
	var mf := _flow(_list, "Modes")
	for m in HALVES:
		var mm := m
		half_keys[m] = _chip(mf, tx("mode_" + m), m == half, func(): pick_half(mm))
	if half == POUCH:
		_pouch_list()
	else:
		_fight_list()


func _pouch_list() -> void:
	var p := practice
	_cards_group(pouch_st["cards"])
	_line_in(_list, tx("g_points") % p.chapter(), 17, GOLD)
	var pf := _flow(_list, "Points")
	for key in PT.of_chapter(p.chapter()):
		var k := key
		if PT.kind_of(key) == PT.KIND_SHOP:
			for g in PT.point(key)["goods"]:
				var id := String(g)
				buy_keys[key + ":" + id] = _chip(pf, tx("buy") % [key, item_name(id), PT.PRICE], false, func(): buy_one(k, id))
		else:
			var done := (p.record["searched"] as Array).has(key)
			point_keys[key] = _chip(pf, tx("point_done" if done else "point") % [UiText.pick(KIND_TEXT[PT.kind_of(key)], ""), key],
				done, func(): search_at(k))
	_line_in(_list, tx("g_hand"), 17, GOLD)
	var held := p.held_pieces()
	if held.is_empty():
		_line_in(_list, tx("hand_none"), 13, DIM)
	else:
		var hf := _flow(_list, "Hand")
		for q in held:
			var uid := int(q["uid"])
			piece_keys[uid] = _chip(hf, tx("piece") % [uid, item_name(String(q["id"]))], uid == int(pouch_st["sel"]),
				func(): select(uid))
	var sel := int(pouch_st["sel"])
	if sel > 0:
		_line_in(_list, tx("g_do") % [sel, item_name(String(p.piece(sel)["id"]))], 15, GOLD)
		var af := _flow(_list, "Do")
		_reveal_at = af
		do_keys["eat"] = _chip(af, tx("k_eat"), false, func(): do_sel("eat"))
		do_keys["cook"] = _chip(af, tx("k_cook"), false, func(): do_sel("cook"))
		do_keys["sold"] = _chip(af, tx("k_sell") % PT.SELL, false, func(): do_sel("sold"))
		do_keys["entrusted"] = _chip(af, tx("k_entrust"), false, func(): do_sel("entrusted"))
		do_keys["drop"] = _chip(af, tx("k_drop"), false, func(): do_sel("drop"))
		if p.holds("06S1"):
			do_keys["soup"] = _chip(af, tx("k_soup") % card_name("06S1"), (pouch_st["soup"] as Array).has(sel), toggle_soup)
		if p.holds("06S2"):
			do_keys["hand"] = _chip(af, tx("k_hand") % [card_name("06S2"), sel, item_name(String(p.piece(sel)["id"]))],
				false, func(): ask("hand", sel))
	var ground := p.ground()
	if not ground.is_empty():
		_line_in(_list, tx("g_ground") % point_name(p.here()), 15, GOLD)
		var gf := _flow(_list, "Ground")
		for u in ground:
			var uid := int(u)
			floor_keys[uid] = _chip(gf, tx("piece") % [uid, item_name(String(p.piece(uid)["id"]))], false, func(): pick_up(uid))
	_event_group()
	if not (pouch_st["pending"] as Dictionary).is_empty():
		_line_in(_list, tx("g_confirm"), 15, GOLD)
		var qf := _flow(_list, "Confirm")
		_reveal_at = qf
		confirm_keys["yes"] = _chip(qf, tx("k_yes"), false, confirm)
		confirm_keys["no"] = _chip(qf, tx("k_no"), false, cancel)
	var kf := _flow(_list, "Keys")
	act_keys["fight"] = _chip(kf, tx("k_fight_soup") if (pouch_st["soup"] as Array).size() == 2 else tx("k_fight"), false, fight_now)
	act_keys["end"] = _chip(kf, tx("k_end"), false, end_now)
	act_keys["undo"] = _chip(kf, tx("k_undo"), false, undo)
	act_keys["save"] = _chip(kf, tx("k_save"), false, save_now)
	act_keys["load"] = _chip(kf, tx("k_load"), false, load_saved)
	_line_in(_list, tx("g_routes"), 17, GOLD)
	var rf := _flow(_list, "Routes")
	for r in P.ROUTE_KEYS:
		var rk := r
		route_keys[r] = _chip(rf, route_name(r), String(pouch_st["preset"]) == r, func(): pick_route(rk))
	_rules_of(pouch_st["cards"])


## The open event and the cards it allows: borrowed soil on the deal, a graft on the harvest
func _event_group() -> void:
	var p := practice
	var ev := p.event()
	if ev.is_empty():
		return
	var ids: Array = []
	for u in ev["uids"]:
		ids.append(String(p.piece(int(u))["id"]))
	var head := tx("ev_deal") if String(ev["kind"]) == "deal" else tx("ev_harvest")
	_line_in(_list, (head % [point_name(String(ev["at"])), names_of(ids)]) + (tx("ev_used") if bool(ev["used"]) else ""), 15, GOLD)
	if bool(ev["used"]):
		return
	var ef := _flow(_list, "Event")
	if String(ev["kind"]) == "deal" and p.holds("06S3"):
		for u in ev["uids"]:
			var uid := int(u)
			if R.is_plant(String(p.piece(uid)["id"])):
				event_keys["soil:%d" % uid] = _chip(ef, tx("k_soil") % [card_name("06S3"), uid, item_name(String(p.piece(uid)["id"]))],
					_pending_is("soil", uid, 0), func(): ask("soil", uid))
	if String(ev["kind"]) == "harvest" and p.holds("06S4"):
		var keep := int(pouch_st["sel"])
		if keep <= 0 or (ev["uids"] as Array).has(keep):
			_line_in(_list, tx("graft_hint") % card_name("06S4"), 13, DIM)
			return
		var head_line := _line_in(_list, tx("graft_head") % [card_name("06S4"), keep, item_name(String(p.piece(keep)["id"]))], 13, GOLD)
		_list.move_child(head_line, ef.get_index())
		for u in ev["uids"]:
			var give := int(u)
			var gp := p.piece(give)
			if bool(gp["held"]) and R.is_plant(String(gp["id"])):
				event_keys["graft:%d" % give] = _chip(ef, tx("piece") % [give, item_name(String(gp["id"]))],
					_pending_is("graft", give, keep), func(): ask("graft", give, keep))


func _pending_is(kind: String, a: int, b: int) -> bool:
	var pd: Dictionary = pouch_st["pending"]
	return String(pd.get("kind", "")) == kind and int(pd.get("a", 0)) == a and int(pd.get("b", 0)) == b


func _fight_list() -> void:
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var sf := _flow(_list, "Scenes")
	for s in F.SCENE_ORDER:
		var sc := s
		scene_keys[s] = _chip(sf, scene_name(s), s == String(fight_st["scene"]), func(): pick_scene(sc))
	_cards_group(fight_st["held"])
	_line_in(_list, tx("g_kinds"), 15, GOLD)
	var nf := _flow(_list, "Kinds")
	for i in int(R.NUMBERS["max_kinds"]) + 1:
		var kv := i
		kind_keys[i] = _chip(nf, tx("kinds") % i, int(fight_st["kinds"]) == i, func(): set_kinds(kv))
	if (fight_st["held"] as Array).has("06S1"):
		var uf := _flow(_list, "Soup")
		soup_keys["soup"] = _chip(uf, tx("k_with_soup") % card_name("06S1"), bool(fight_st["soup"]), toggle_fight_soup)
	_rules_of(fight_st["held"])


func _section(head: String, rows: Array, ink: Color = INK) -> void:
	_line_in(_right, head, 17, GOLD)
	for s in rows:
		_line_in(_right, String(s), 14, ink)


func _refresh_right() -> void:
	_clear(_right)
	if half == POUCH:
		for s in status_lines():
			_line_in(_right, s, 16, INK)
		if message != "":
			_line_in(_right, message, 16, GOLD)
		var pv := preview_lines()
		if not pv.is_empty():
			_section(tx("g_preview"), pv, GOLD)
		_section(tx("g_pouch"), pouch_lines())
		_section(tx("g_pieces"), piece_lines())
		var hist := history_lines()
		if not hist.is_empty():
			_section(tx("g_history"), hist)
		var last := last_lines()
		if not last.is_empty():
			_section(tx("g_last"), last)
		_section(tx("g_log"), log_lines(), DIM)
		return
	_line_in(_right, status_fight(), 16, INK)
	if message != "":
		_line_in(_right, message, 16, GOLD)
	_section(tx("g_plan"), [plan_line()])
	_section(tx("g_with"), [with_line()])
	_section(tx("g_hits"), hit_lines())
	_section(tx("g_heals"), heal_lines())
	_section(tx("g_eight"), eight_lines(), DIM)


func _refresh() -> void:
	if _list == null or practice == null:
		return
	if half == FIGHT and fight_out.is_empty():
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	var focused := ""
	var keys := chips()
	for k in keys:
		if (keys[k] as Control).has_focus():
			focused = String(k)
	_reveal_at = null
	_refresh_list()
	_refresh_right()
	var now := "%s|%s" % [str(pouch_st["pending"]), str(pouch_st["sel"])] if half == POUCH else ""
	if now == _seen:
		_reveal_at = null
	_seen = now
	keys = chips()
	if focused != "" and keys.has(focused) and is_inside_tree():
		(keys[focused] as Control).grab_focus()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := _list.get_parent() as ScrollContainer
	if _reveal_at != null and is_instance_valid(_reveal_at):
		sc.ensure_control_visible(_reveal_at)
	else:
		sc.scroll_vertical = _keep_left
#endregion
