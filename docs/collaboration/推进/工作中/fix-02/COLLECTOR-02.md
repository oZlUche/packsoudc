# COLLECTOR-02 · 开幕献礼与图录Ⅰ · fix-02 认领

- 卡片：[内容第四批](../../发布/2026-12-23-内容第四批.md#collector-02)；设计：[战斗组合](../../../../plans/2026-12-19-collector-catalog.md) 01–12
- 线程：fix-02 · 认领 2026-12-23T17:19Z
- 基线：#3039 分支 collab/role-collector-01-r1 并入最新 main（658672129）→ 唯一分支 `collab/collector-02-r1` → PR 指向 main（#3039 进 main 后再并一次；合并归整合线程）
- 写入范围：展品组合规则（新文件）、战斗主循环一个调用点、【开幕献礼】质变与【展品图录】专属卡数据、展柜旁的组合列表、对应测试

## 交付（2026-12-23）

- 牌：`card_collector_opening`【开幕献礼】（质变，收藏家专属，权重 95）开放 01–06。`card_collector_catalog`【展品图录】（普通专属，拿过开幕献礼才出，权重 85，max 1）开放 07–12，选一次就退池。奉神后按 `RoleRules.rank` 的现有规则暂停，也不再出现
- 规则（局内）`core/run/roles/collector_catalog.gd`：
  - 展品按材质计件，一摞按件数
  - 每条独立核对，凑够最低数就亮；强化各材质各计两次
  - 开战前 `compile` 写进 `CombatantSpec.exhibit`
  - `board_rows` 给展柜旁的列表用
- 战斗 `core/battle/exhibit_battle.gd`。接线：
  - 主循环：`BattleSim` 的 next_due / resolve_due，管铁壁、连弩台、攻城锤、回春香
  - `DamageResolver`：扣护甲前调 `guard`（替身衣）；落血后调 `after_land`（碎晶炮、封瓮、猎宴、留声机、磨牙罐）
  - `CombatantRuntime.heal`：`on_heal`（提神袋）
  - `BattleContext.create`：排时间轮前调 `quickdraw`（快拔套）
- 展柜伤害：物理、效果途径（不暴击、不触发武器事件、不吃格挡），逐次向下取整到整点，正常过护甲。日志出处写牌名
- 展柜旁：`InventoryPanel.combo_list` 列「已亮」（带强化、缺柜外武器提示）与「差一件」，棋盘变动、拿牌、改信时刷新
- 没做：
  - 悬浮高亮所需展品（列表只有文字）
  - 图录Ⅱ、Ⅲ（13–24）
- 测试 `tests/run/test_collector_catalog.gd` 67 项；字库补「宴」「瓮」（charset 取并集，一行一字）；两张牌用拾荒者同款图标占位
