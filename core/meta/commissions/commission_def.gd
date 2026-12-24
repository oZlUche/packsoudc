## 336（W0，报告 335 第三节）：一份具名委托或一种可重复模板。
##
## 档位（[member tier]）定接取要多少声望、给多少声望（[method Commissions.required_rep]、[method Commissions.default_reputation]）：
## 入门随时能接、调查和结案要到这一方对应的声望节点（报告 389）；模板（告示栏纸条）给的声望不封顶。
##
## 走内容管线：`data/authoring/commissions/*.json` → `data/commissions/*.tres`（[method Commissions.defs]）
class_name CommissionDef
extends Resource

const INTRO := &"intro"
const INQUIRY := &"inquiry"
const FINALE := &"finale"
const TEMPLATE := &"template"
const TIERS: Array[StringName] = [INTRO, INQUIRY, FINALE, TEMPLATE]

@export var id: StringName = &""
## 委托名（方案里的书名号里那几个字）
@export var display_name: String = ""
@export var display_names: Dictionary = {}
## 所属阵营（[FactionDef] 的 id）
@export var faction: StringName = &""
## JOINT-01：一起贴这张的另一方（空 = 只有一方）；办成两方各得 [member reputation] 点
var partner: StringName = &""
## 同一方里的先后（小的在上）
@export var order: int = 0
## intro / inquiry / finale / template
@export var tier: StringName = INTRO
## 完成给几点声望（0 = 按档位默认，[method Commissions.reputation_of]）
@export var reputation: int = 0
## 报告 389：接取要多少声望（-1 = 按档位，[method Commissions.required_rep]）
@export var min_rep: int = -1
## 要先完成的委托 id（同一方）
@export var requires: Array[StringName] = []
## 能在哪几章做（空 = 正式版的常规章都行）
@export var chapters: Array[StringName] = []
## 步骤，按顺序
@export var stages: Array[CommissionStage] = []
## 完成时的酬金（金币）与实物（道具 id → 件数）。数值是候选
@export var funds: int = 0
@export var items: Dictionary = {}
## 342 B2：办成后开放的基地设施（`smithy` / `tech` / `market`；342 B3 加 `bias` / `nursery`，354 加 `alchemy`；空 = 不开）。剧情委托（[member tier] 不是模板）才用
@export var opens: StringName = &""
## 396：办成还给什么局外的东西（`temple` = 多一次解锁神殿的机会，[method Pantheon.chances_earned]）
@export var grants: StringName = &""
## 互斥组：同组只能有一份结案（空 = 不互斥）
@export var mutex: StringName = &""
## 委托人原话（方案里加了引号的原样用）
@export var quote: String = ""
@export var quotes: Dictionary = {}
## 「替谁办」那一栏（候选文本）
@export var client: String = ""
@export var clients: Dictionary = {}
## GUILD-01：回营报告时要先答对的一问（`{"ask", "asks", "options"}`，写法同 `choose` 的参数）：答对了才领得到酬，答错能重来
@export var report: Dictionary = {}
## GUILD-01：办成之后委托人的回话：选了哪一样（没得选 = 空键）→ `{"zh", "en"}`。写在能领酬的卡上和回执里
@export var replies: Dictionary = {}


## 选了 [param pick] 的那一句回话；没写 = 空
func reply(pick: String) -> String:
	var row: Variant = replies.get(pick, replies.get("", {}))
	return Names.pick(row, String(row.get("zh", ""))) if row is Dictionary else ""
