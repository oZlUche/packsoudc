# main 每日巡检红（2026-12-23）· r1 · fix-02 认领

- 来源：每日测试巡检线程 12-23 报告（main a081b2f52 红：70913 项断言 20 项失败，静态警告 84 条），经修复区调度 12-23 09:35 UTC 交 fix-02。认领时远端无同范围修复分支、无在途修复 PR。如 Codex 或别的线另有安排，本分支停在认领提交交回
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-23T09:45Z
- 基线：main dfc23d871 → 唯一分支 fix/main-daily-red-2026-12-23-r1 → PR 目标 main（合并需作者允许）
- 写入范围：纯机械修复（字体子集重算、静态警告、测试自比较、分层违例的最小搬移、导入产物同步）及对应测试；物品来源、台词、说明文字、词语、帮助页数字、add_theme_ 棘轮等设计 / 内容取舍只报 Codex，不自定；物品说明由作者填写
- 下次交接点：逐项复现与来源核实表 → 对话里给原因和方案 → 改机械类 → 全套 + warnings

## r1 交件（2026-12-23）

- 基线 main dfc23d871：70915 项断言 19 项失败，静态警告 84 条（巡检在 a081b2f 报 20 项；Q119 售罄换轮一条巡检报告里没列）。全套 1596 s（runner 内）
- 代码 SHA：字体 cc6c3273c · Q119 cef6f55b1 · buckle_77 5f619c7ea · 道具 JSON c968d2dce · 负重页 f57dbed72 + 2db5db021 · 警告 85dcab9dc
- 修后全套（85dcab9dc）：70927 项 10 项失败，1501 s；2db5db021 修掉其中 221 F4（英文占位符集合与中文一致），剩 9 项全在下面「交 Codex」。warnings 共 0 条。证据 docs/reports/testing/evidence/2026-12-23-fix02-main-daily-red/

### 机械修复（原因 → 修法）
1. 168 字体缺 23 字（廉轨罄陈……，#2903 / #2914 新文案）→ font_charset.py 新字集与旧字集取并集（保留 哦室晾煮熬盔融贬，熬 有约定要留），subset_fonts.sh 重裁四个子集。注意：本地要先 `godot --import` 字体测试才读到新子集
2. 静态审计「变量自比」test_buckle_77:106 `t.check(true)` → 删空断言，保留 `GearBuckle.restore(null)` 调用（出错由框架记 SCRIPT ERROR）
3. Q119 售罄换轮测试 frame_carry_supply_rounds 用默认 user://run.json：全套里别的套件留下这个文件 → has_save() 为真 → CarrySupplyPlan.current 返回空，「换轮前有可定位散货」红。改用专用存档路径，前后各清一次（单跑本来就红，只要 user:// 里有旧 run.json）
4. 100 内容管线：link_pin / metal_clasp / ratchet_hammer 的作者 JSON 没有 description 键、scrap_launcher 没有 descriptions 键 → 按其余 429 件的写法补空字段（说明内容留空给作者），重导入只收这 4 个 .tres（导入顺带改了 17 个无关 .tres 的 sub_resource id，已还原）
5. 104⑤ / 125 负重帮助页写死 10%、25% → 新占位符 `{load:regen1～3}`（第几级耐力回复降低百分之几，读 standard 负重规则），docs/text-placeholders.md 同步；test_effect_text_288 改为去 BBCode 后比对并核对规则读数。英文「The 25% recovery penalty still applies」指的是超重那档，用 regen2，和中文占位符集合一致。文字本身没改
6. 84 条警告 → 0：重名全局类的 preload 常量删掉（ScrapFire / MapGraph / MapNode / MapNavigator / MapTravel / MoveIntent / PaidExtracts）；整数除法加 `@warning_ignore("integer_division")`（原意就是取整）；float → int 收窄显式 `int()`（StatValue.base 本来就是 int）；未赋值变量补 `= null`；遮蔽 / 未用参数 / 未用变量改名或去掉。不改行为

### 交 Codex（设计 / 内容，fix-02 不动）
- **310 / 改造 D**：ratchet_hammer、scrap_sword 不进随机来源但没有铁匠铺打造或合成来源；「不进随机来源」名单 30 → 40；角色 JSON 点名 star_ruler、gear_case、ratchet_hammer、rag_bag（#2903）。要么补来源，要么改测试口径
- **425 / 427**：pendulum_foreman 没有台词（#2828）
- **179**：「行动点」一词回到玩家文字 5 处：ui/game/map_screen.gd:185（原地休整按钮）、ui/game/supply_race_view.gd:17 / 19（猎手争物）、ui/map/map_view.gd:1072 / 1082（#2838、#2849）。换成什么说法请定
- **121 棘轮**：add_theme_ 83 处 > 上限 75。是改成主题变体，还是放宽上限
- **101 第 5 刀依赖方向**：core/battle、core/inventory 引用 core/run 的 guide_rewards、brutus_road、gear_buckle、gear_evolution、scrap_ammo、scavenger_patch（battle_context、battle_sim、brutus_toss、deal_damage、bag_geometry、grid_inventory、item_instance 共 8 处，#2918 roles-70）。可选：把这几段下沉到 core/battle / core/inventory，或在低层开钩子由 core/run 注册。动在途结构，请 Codex 选
- **221 F5c**：scrap_launcher 没有英文说明（说明由作者写）
- **耗时**：全套 runner 内 1596 s（基线）/ 1501 s（修后），巡检 12-23 报 1722 s，tools/test.sh 上限 1800 s

### 没覆盖
- 2db5db021 只跑了定点套件和 check_content，没有再跑一遍全套（改动只是一页帮助的一个占位符）
