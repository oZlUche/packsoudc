## 作者 11-30：【擎天一柱】在拿到【支柱】之前就出现了。
## 守住「只有拿了某张质变牌才会出现」的牌：
## 1. 牌面提到某张质变牌带来的词（支柱、拳头、神罚……）的牌，必须写 after 接在那张牌后面；
## 2. 每张写了 after 的神的牌：没拿前置牌不进池，拿了才进池；奉别的神也不进池。
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")

## 词 → 带来这个词的牌（多是质变牌；压缩是专属牌）
const TERMS := {
	"支柱": "god_earth_pillar",
	"基石": "god_earth_stone",
	"大地结晶": "god_earth_compress",
	"拳头": "god_skill_fist",
	"神罚": "god_brute_smite",
	"死斗": "god_brute_deathfight",
	"困兽": "god_brute_cornered",
	"日光": "god_sun_sunbath",
	"月光": "god_sun_moonbath",
	"收割": "god_nature_reap",
}

## 只是顺带提一句、没有前置牌也照样生效的牌
const CONDITIONAL_MENTIONS := {
	"god_earth_jade": "大地结晶",     # 玉石俱焚：「若该道具为堆叠的大地结晶」，没有结晶也能用
}


static func _zh(cid: StringName) -> String:
	var row: Variant = UiText.TEXT.get("gcard.%s" % cid)
	return String((row as Dictionary).get("zh", "")) if row is Dictionary else ""


static func run_terms_need_after(t: TestCase) -> void:
	t.begin("作者 11-30 · 牌面提到质变牌带来的词（支柱 / 拳头 / 神罚……）的牌，都只在拿了那张质变牌以后才出现")
	var run := G._start(91)
	var lv := LevelModule.of(run)
	if lv == null:
		t.check(false, "开局")
		return
	var r := lv.rules()
	for term in TERMS:
		t.check(not r.card(StringName(String(TERMS[term]))).is_empty(), "质变牌 %s 还在" % TERMS[term])
	for cid in r.card_ids():
		var row := r.card(cid)
		if r.is_qual(cid) or bool(row.get("hidden", false)):
			continue     # 质变牌和它的升级版各有自己的规矩
		var text := _zh(cid)
		for term in TERMS:
			if String(cid) == String(TERMS[term]) or not text.contains(String(term)) or String(CONDITIONAL_MENTIONS.get(String(cid), "")) == String(term):
				continue
			t.eq(String(row.get("after", "")), String(TERMS[term]), "%s（%s）提到【%s】：要接在 %s 后面" % [cid, text, term, TERMS[term]])
	t.eq(String(r.card(&"god_earth_pillar_sky").get("after", "")), "god_earth_pillar", "擎天一柱接在支柱后面")
	run.dispose()


static func run_after_gates_pool(t: TestCase) -> void:
	t.begin("作者 11-30 · 每张「拿过某张才出」的神的牌：没拿不进池、拿了进池、奉别的神不进池")
	var probe := G._start(92)
	if probe == null or LevelModule.of(probe) == null:
		t.check(false, "开局")
		return
	var r := LevelModule.of(probe).rules()
	var by_god := {}
	for cid in r.card_ids():
		var g := r.god_of(cid)
		if g == &"" or String(r.card(cid).get("after", "")) == "":
			continue
		if not by_god.has(g):
			by_god[g] = []
		(by_god[g] as Array).append(cid)
	probe.dispose()
	t.check(by_god.has(&"earth") and (by_god[&"earth"] as Array).has(&"god_earth_pillar_sky"), "擎天一柱在名单里")
	var seed_ := 93
	for g in by_god:
		seed_ += 1
		var run := G._start(seed_, g)
		var lv := LevelModule.of(run)
		if lv == null or run.active_faith_id() != g:
			t.check(false, "开局奉 %s" % g)
			continue
		var other: StringName = &"earth" if g != &"earth" else &"brute"
		for cid in by_god[g]:
			var row := lv.rules().card(cid)
			var after := StringName(String(row["after"]))
			lv.taken.erase(String(after))
			lv.taken.erase(String(cid))
			t.check(not lv.eligible(cid), "%s：没拿 %s 不出" % [cid, after])
			lv.taken[String(after)] = 1
			if String(row.get("requires", "")) == "" and String(row.get("when", "")) == "":
				t.check(lv.eligible(cid), "%s：拿了 %s 进池" % [cid, after])
			run.selected_faith = other
			t.check(run.active_faith_id() != g and not lv.eligible(cid), "%s：奉别的神不出" % cid)
			run.selected_faith = g
			lv.taken.erase(String(after))
		run.dispose()
