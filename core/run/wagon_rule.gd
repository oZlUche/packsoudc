## WAGON-01：章节的货车规则（[member ChapterDef.wagon_rule]）。没写 = 这一章没有货车。局内的做法在 [WagonModule]
class_name WagonRule
extends Resource

## 装上车轴以后，过几点倒计时能走
@export var wait: int = 6
