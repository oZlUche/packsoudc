## 423: one short line an opponent says during the replay ([BarkDef]).
class_name BarkLine
extends Resource

## hp state filters for [member when]
const ANY := &""
const STRONG := &"strong"     # speaker above half hp
const WEAK := &"weak"         # speaker at or below half hp
const WHENS: Array[StringName] = [ANY, STRONG, WEAK]

## which moment ([BarkScript] keys; `status:poison`, `reaction:fire_poison`, `open_lost:poison` narrow a key)
@export var key: StringName = &""
## only said in this hp state; empty = any
@export var when: StringName = ANY
@export var text: String = ""
## other languages (`{"en": "..."}`)
@export var texts: Dictionary = {}


func said() -> String:
	return Names.pick(texts, text)
