## MOD-394：交易原因串的金币标记与纯文本回退。对照 [method CoinShort.tag] / [method CoinShort.coin] / [method CoinShort.has] /
## [method CoinShort.amount] / [method CoinShort.has_coin] / [method CoinShort.coin_amount] / [method CoinShort.strip]：
## 不用正则，逐字找每一处前缀，分「只是前缀」与「合法标记」（取到的数、位数、是否超出 64 位），首项取值、去掉全部合法标记后的纯文本、
## 再清一次的结果与原实现逐项比。不执行交易、不改翻译、不碰按钮排版。
class_name Mod394CoinScan
extends RefCounted

const SHORT := "[coin_short"
const COIN := "[coin="
const COLONS := ["：", ":"]
## 正则 \s（PCRE2 不开 Unicode）认的空白
const SPACES := [" ", "\t", "\n", "\r", "\f", "\v"]
const INT_MAX := "9223372036854775807"


## 一处前缀从 [param at] 起是否是合法标记：{kind, at, end（不含）, valid, digits（"" = 不带数）, overflow, text}
static func read_at(text: String, at: int, kind: String) -> Dictionary:
	var head := SHORT if kind == "short" else COIN
	var i := at + head.length()
	var out := {"kind": kind, "at": at, "end": i, "valid": false, "digits": "", "overflow": false, "text": head}
	if kind == "short":
		if i < text.length() and text[i] == "]":
			out.valid = true
			out.end = i + 1
			out.text = text.substr(at, out.end - at)
			return out
		if i >= text.length() or text[i] != "=":
			return out
		i += 1
	var j := i
	while j < text.length() and text.unicode_at(j) >= 48 and text.unicode_at(j) <= 57:
		j += 1
	if j > i and j < text.length() and text[j] == "]":
		out.valid = true
		out.digits = text.substr(i, j - i)
		out.end = j + 1
		out.overflow = overflows(out.digits)
	out.text = text.substr(at, (out.end if out.valid else mini(text.length(), j + 1)) - at)
	return out


## 十进制数字串是否超过 64 位有符号整数（前导 0 不算位）
static func overflows(digits: String) -> bool:
	var d := digits.lstrip("0")
	return d.length() > INT_MAX.length() or (d.length() == INT_MAX.length() and d > INT_MAX)


## 所有前缀出现处（可重叠起点），按位置
static func marks(text: String) -> Array:
	var out: Array = []
	for pair in [["short", SHORT], ["coin", COIN]]:
		var from := 0
		while true:
			var at := text.find(pair[1], from)
			if at < 0:
				break
			out.append(read_at(text, at, pair[0]))
			from = at + 1
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return out


## 首个合法标记的数（[param kind]）：{found（有合法标记）, value（不带数 / 没有 = −1）, digits, overflow}
static func first_value(ms: Array, kind: String) -> Dictionary:
	for m in ms:
		if m.kind == kind and m.valid:
			var v := -1
			if m.digits != "" and not m.overflow:
				v = int(m.digits)
			return {"found": true, "value": v, "digits": m.digits, "overflow": m.overflow}
	return {"found": false, "value": -1, "digits": "", "overflow": false}


## 独立去标记：每个合法标记连同它前面的空白、再前面最多一个冒号一起去掉；最后去首尾空白
static func own_strip(text: String) -> String:
	var cuts: Array = []
	for m in marks(text):
		if not m.valid:
			continue
		var lo: int = m.at
		while lo > 0 and SPACES.has(text[lo - 1]):
			lo -= 1
		if lo > 0 and COLONS.has(text[lo - 1]):
			lo -= 1
		if not cuts.is_empty() and lo < int(cuts[-1][1]):
			lo = int(cuts[-1][1])
		cuts.append([lo, m.end])
	var out := ""
	var at := 0
	for c in cuts:
		out += text.substr(at, int(c[0]) - at)
		at = int(c[1])
	out += text.substr(at)
	return out.strip_edges()


## 一条样本对照：原实现各函数的返回 vs 独立结果
static func check(text: String) -> Dictionary:
	var ms := marks(text)
	var s := first_value(ms, "short")
	var c := first_value(ms, "coin")
	var short_seen := 0
	var coin_seen := 0
	var bad: Array = []
	for m in ms:
		if m.kind == "short":
			short_seen += 1
		else:
			coin_seen += 1
		if not m.valid:
			bad.append(m.text)
	# 20 位以上的数原实现会报错（截成最大值），这种不调原 amount
	var long_s: bool = s.found and String(s.digits).lstrip("0").length() > INT_MAX.length()
	var long_c: bool = c.found and String(c.digits).lstrip("0").length() > INT_MAX.length()
	var orig_strip := CoinShort.strip(text)
	var mine := own_strip(text)
	var out := {"text": text, "marks": ms, "bad": bad,
		"has": CoinShort.has(text), "short_seen": short_seen, "short_valid": s.found, "amount": -2 if long_s else CoinShort.amount(text), "own_amount": s.value, "amount_overflow": s.overflow,
		"has_coin": CoinShort.has_coin(text), "coin_seen": coin_seen, "coin_valid": c.found, "coin_amount": -2 if long_c else CoinShort.coin_amount(text), "own_coin": c.value, "coin_overflow": c.overflow,
		"strip": orig_strip, "own_strip": mine, "strip2": CoinShort.strip(orig_strip), "own_strip2": own_strip(mine)}
	out["idempotent"] = out.strip2 == orig_strip
	out["leftover"] = marks(orig_strip).size()
	out["same"] = out.strip == mine and out.strip2 == out.own_strip2 and out.has == (short_seen > 0) and out.has_coin == (coin_seen > 0) \
		and (long_s or s.overflow or out.amount == s.value) and (long_c or c.overflow or out.coin_amount == c.value)
	return out


## 通用交易样本：真实原因串的拼法（中英各一份），数随便给
static func samples() -> Array:
	var out: Array = []
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		out.append(["%s · 撤离费（告示）" % lang, UiText.t("notice.extract_fee") % 30])
		out.append(["%s · 撤离费（事件行）" % lang, "撤离点" + UiText.t("event.extract_fee_line") % 30])
		out.append(["%s · 付不起撤离点" % lang, UiText.t("node.extract_unaffordable") % CoinShort.coin(30)])
		out.append(["%s · 钱不够（操作）" % lang, UiText.t("act.short")])
		out.append(["%s · 秤上还差" % lang, UiText.t("shop.gap_short") + CoinShort.coin(12)])
		out.append(["%s · 卖出一件" % lang, UiText.t("meta.sold_one") % "纱布" + CoinShort.coin(5)])
		out.append(["%s · 卖出多件" % lang, UiText.t("meta.sold_many") % 3 + CoinShort.coin(40)])
	UiText.lang = keep
	out.append(["预览 · 确定花钱", "−" + CoinShort.coin(8)])
	return out
