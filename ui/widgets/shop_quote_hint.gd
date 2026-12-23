extends RefCounted

static func describe(quote: Dictionary, english: bool) -> String:
	var due: int = quote.get("due", 0)
	var side: String = quote.get("side", "even")
	var short: int = quote.get("short", 0)
	var text := ""
	if english:
		match side:
			"mine":
				text = "Table after offer: you owe %d gold" % due
			"his":
				text = "Table after offer: merchant owes %d gold" % due
			_:
				text = "Table after offer: even"
		if short > 0:
			text += " (short %d gold)" % short
	else:
		match side:
			"mine":
				text = "上桌后整单：你需付 %d 金" % due
			"his":
				text = "上桌后整单：商人需付 %d 金" % due
			_:
				text = "上桌后整单：两清"
		if short > 0:
			text += "（还差 %d 金）" % short
	return text
