# MOD-641 选牌词条说明窗在刷新、换批、关闭重开、中英切换时的去向

真实游戏屏：自由模式种子 3、起点 1，升一级弹普通选牌窗（宿主按种子抽牌）。布置：重选次数 3（万神院才给）、关猎手。
同步动作按宿主信号顺序发：说明窗自己的 click_at 先跑（真实点击时它的 _input 先于界面输入），再牌 button_down → 富文本 meta_clicked → 牌 pressed。最后一段是真实输入（等帧排版，视口鼠标 / 按键）。
「T」= 此刻第一张带词条的牌，「P」= 第一张不带词条的牌。窗数 = 说明窗开着的窗（主窗 + 子窗）。

## 总表

| 场景 | 点词不取牌 | 旧说明指向新牌（次） | 关说明不扣重选 / 不重抽 | 说明窗最多几扇 | 最后：选牌窗 / 说明窗 / 剩余重选 / 选了 |
|---|---|---|---|---|---|
| hover_short_reroll | 是 | 0 | 是 | 0 | 开 / 收 / 2 / — |
| hover_full_leave | 是 | 0 | 是 | 1 | 开 / 收 / 3 / — |
| pin_reroll | 是 | 0 | 是 | 1 | 开 / 收 / 2 / — |
| pin_empty | 是 | 0 | 是 | 1 | 开 / 收 / 3 / — |
| pin_esc | 是 | 0 | 是 | 1 | 开 / 收 / 3 / — |
| pin_other | 是 | 0 | 是 | 1 | 收 / 收 / 3 / card_hp_flat |
| term_no_take | 是 | 0 | 是 | 1 | 收 / 收 / 3 / card_carry |
| close_reopen | 是 | 0 | 是 | 1 | 开 / 开 / 3 / — |
| lang | 是 | 0 | 是 | 1 | 开 / 收 / 3 / — |

## 同种子：看说明与不看

A 走：hover T 0.3 → click_term T → empty → close → reopen → click_term T → reroll → hover T 0.3 → leave T → click_card 0。B 走：reroll → click_card 0。

| | 首批 | 重选后 | 选了 | 抽牌次数 | 剩余重选 | 等级 / 欠选 |
|---|---|---|---|---|---|---|
| A | card_carry,card_hp_flat,card_vitality | card_rest,card_next_search,card_regen | card_rest | 3 | 2 | 2 / 0 |
| B | card_carry,card_hp_flat,card_vitality | card_rest,card_next_search,card_regen | card_rest | 3 | 2 | 2 / 0 |

一致：是

## 真实输入（等帧排版）

| 步 | 命中控件 | 说明窗窗数 | 钉住 | 词 | 牌面 | 剩余重选 | 选了 | 选牌窗 | 副本 |
|---|---|---|---|---|---|---|---|---|---|
| 鼠标扫第 1 张的说明区找词：headless 下富文本不报停在词上（词的停留 / 点击改发宿主信号，其余真实输入） | — | 0 | 否 | — | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | closed |
| 停留（信号）后真实等 0.1 秒 | — | 0 | 否 | — | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | closed |
| 再等 0.2 秒（满 0.25 秒） | — | 1 | 否 | 负重 | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | no_ref |
| 点词（信号）钉住 | — | 1 | 是 | 负重 | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | 有效 |
| 钉住时真实 Esc（鼠标仍停在词上：宿主收窗后满 0.25 秒又开未钉的窗） | — | 1 | 否 | 负重 | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | 有效 |
| 点词（信号）钉住 | — | 1 | 是 | 负重 | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | 有效 |
| 钉住时真实点遮罩空处 | @CenterContainer@16160 | 0 | 否 | — | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | closed |
| 点词（信号）钉住 | — | 1 | 是 | 负重 | card_carry,card_hp_flat,card_vitality | 3 | 0 | 开 | 有效 |
| 钉住时真实点【重选】 | Reroll | 0 | 否 | — | card_rest,card_next_search,card_regen | 2 | 0 | 开 | closed |
| 鼠标停在原处真实等 0.3 秒（这里已是新牌） | — | 0 | 否 | — | card_rest,card_next_search,card_regen | 2 | 0 | 开 | closed |
| 真实 Esc（说明没钉：收选牌窗） | — | 0 | 否 | — |  | 2 | 0 | 收 | closed |
| 点经验值管那条路重开 | — | 0 | 否 | — | card_rest,card_next_search,card_regen | 2 | 0 | 开 | closed |
| 真实点第 2 张牌 | Card1 | 0 | 否 | — |  | 2 | 1 | 收 | closed |

## 宿主入口

- `ui/game/map_screen.gd show_level_pick / close_level_pick / escape`：开选牌：遮罩 + 面板 + 新的一扇说明窗（压在遮罩上）；Esc 先收起选牌窗（欠的次数记下，点经验值管再开）
- `ui/game/level_pick_panel.gd _card`：每张牌是一颗按钮：button_down 清点词标记，pressed 时没点词才 choose；牌面说明的富文本 meta_hover_started / ended / clicked 接到面板
- `ui/game/level_pick_panel.gd _term_entered / hover_tick`：停在词上记词、记牌、计时；满说明窗的停留门槛（0.25 秒）开说明窗，锚在牌的全局矩形
- `ui/game/level_pick_panel.gd _term_clicked`：点词：记下这次不选牌；说明窗没钉就开这个词并钉住，已钉就什么也不做
- `ui/game/level_pick_panel.gd rebuild`：换批 / 选了 / 禁用：清停留词与牌、收说明窗、旧牌 remove_child + queue_free，按 offer() 重画
- `ui/inventory/hover_tip.gd _input / click_at`：钉住时：Esc 收整串并吃掉这次按键；鼠标按在窗外收整串，但不吃掉这次点击（底下的牌 / 键照样响应）
- `core/run/modules/level_module.gd offer / reroll / pick`：抽牌按 run_seed 与 draws 计数定种；reroll 记一次、重抽；pick 发 picked、level_changed
- `core/text/ui_text.gd apply`：切语言：牌面文字与词条按当时语言重找（只在重画时）
- `save / load`：Mod641Run.save / restore（开关）

## 逐步

### hover_short_reroll

停留不够 0.25 秒就按【重选】，再停 0.3 秒。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 停在第 1 张「负重」0.10 秒 | 0.10 | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | 负重 / 是 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 2 | 按【重选】 | pressed | card_carry,card_hp_flat,card_vitality → card_rest,card_next_search,card_regen | 否/否/—/0 | zh · — | — / 否 | — | 3 → 2 | 2 → 3 | 0 | closed |
| 3 | 再停 0.30 秒 | 0.30 | card_rest,card_next_search,card_regen → card_rest,card_next_search,card_regen | 否/否/—/0 | zh · — | — / 否 | — | 2 → 2 | 3 → 3 | 0 | closed |

### hover_full_leave

停够 0.3 秒开说明窗，移出词。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 停在第 1 张「负重」0.30 秒 | 0.30 | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/否/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | 负重 / 是 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 2 | 移出第 1 张的词 | left | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |

### pin_reroll

点词钉住，再按【重选】。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 点第 1 张的词「负重」 | clicked | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/是/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | — / 否 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 2 | 按【重选】 | pressed | card_carry,card_hp_flat,card_vitality → card_rest,card_next_search,card_regen | 否/否/—/0 | zh · — | — / 否 | — | 3 → 2 | 2 → 3 | 0 | closed |
| 3 | 再停 0.30 秒 | 0.30 | card_rest,card_next_search,card_regen → card_rest,card_next_search,card_regen | 否/否/—/0 | zh · — | — / 否 | — | 2 → 2 | 3 → 3 | 0 | closed |

### pin_empty

点词钉住，点遮罩空处收起。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 点第 1 张的词「负重」 | clicked | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/是/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | — / 否 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 2 | 点遮罩空处 | tip_closed | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |

### pin_esc

点词钉住，按 Esc 收起。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 点第 1 张的词「负重」 | clicked | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/是/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | — / 否 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 2 | 按 Esc | esc | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |

### pin_other

点词钉住，直接点另一张不带词条的牌。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 点第 1 张的词「负重」 | clicked | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/是/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | — / 否 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 2 | 点第 2 张（普通文字） | card_hp_flat | card_carry,card_hp_flat,card_vitality → — | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 1 | closed |

### term_no_take

点词不取牌；Esc 收说明后再点同一张的普通文字。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 点第 1 张的词「负重」 | clicked | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/是/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | — / 否 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 2 | 按 Esc | esc | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 3 | 点第 1 张（普通文字） | card_carry | card_carry,card_hp_flat,card_vitality → — | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 1 | closed |

### close_reopen

点词钉住 → Esc 收说明 → Esc 收选牌窗 → 重开 → 停留开说明。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 点第 1 张的词「负重」 | clicked | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/是/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | — / 否 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 2 | 按 Esc | esc | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 3 | 按 Esc | esc | card_carry,card_hp_flat,card_vitality → — | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 4 | 重开选牌窗 | true | — → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 5 | 停在第 1 张「负重」0.30 秒 | 0.30 | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/否/负重/1 | zh · 负重 棋盘上道具的总重量。包本身、地上、仓库里和已托付的东西 | 负重 / 是 | — | 3 → 3 | 2 → 2 | 0 | 有效 |

### lang

收起 → 切英文 → 重开点词 → Esc → 收起 → 切回中文 → 重开。布置：重选次数 3（万神院才给，这里直接记上）；自由模式种子 3、起点 2、关猎手

| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 收起选牌窗 | closed | card_carry,card_hp_flat,card_vitality → — | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 2 | 切到 en | en | — → — | 否/否/—/0 | en · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 3 | 重开选牌窗 | true | — → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | en · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 4 | 点第 1 张的词「负重」 | clicked | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 是/是/负重/1 | en · Load Total weight of items on  | — / 否 | — | 3 → 3 | 2 → 2 | 0 | 有效 |
| 5 | 按 Esc | esc | card_carry,card_hp_flat,card_vitality → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | en · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 6 | 收起选牌窗 | closed | card_carry,card_hp_flat,card_vitality → — | 否/否/—/0 | en · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 7 | 切到 zh | zh | — → — | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |
| 8 | 重开选牌窗 | true | — → card_carry,card_hp_flat,card_vitality | 否/否/—/0 | zh · — | — / 否 | — | 3 → 3 | 2 → 2 | 0 | closed |

