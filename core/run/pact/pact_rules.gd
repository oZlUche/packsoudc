## 466 契约难度的奖励规矩（`data/authoring/base_rules/pact.json`）：总点数 → 奖励档 → 掉落三件套；计分按点数插值；旧进阶怎么换成选择。
class_name PactRules
extends Resource

const ID := &"pact"
const PATH := "res://data/base_rules/pact.tres"

@export var id: StringName = &""
@export var display_name: String = ""
## 各奖励档的门槛点数（第 0 档 = 0 点），严格升序
@export var thresholds: Array[int] = []
## 过了最后一个门槛后每多几点再升一档
@export var tail_step: int = 3
## 各奖励档的掉落：`{"search_floors": {...}, "held_floor_percent": N, "elite_rarity": N}`，没写的沿用掉落规则。
## 档数超过这张表时取最后一项
@export var tiers: Array[Dictionary] = []
## 计分：最后一个门槛以后每点加多少
@export var score_tail: float = 0.03
## 旧进阶 N（下标）对应的选择 `{选项 id: 级数}`
@export var legacy: Array[Dictionary] = []


static func load_rules() -> PactRules:
	return load(PATH) as PactRules if ResourceLoader.exists(PATH) else null
