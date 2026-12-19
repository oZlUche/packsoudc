# MOD-620 营地汇总、悬停与实扣（真实游戏屏，自由模式种子 9 起点 1）

「原文」= 汇总 / 造物效果按模板写的扣时、回体力；「副本」= 本卡独立副本（Mod620Cost）同一起点算的；「点下」= 真点下去行动钟、倒计时、体力的变化。

| 场景 | 造物 | 汇总这一行 | 悬停 | 原文 扣 / 回 | 副本 扣 / 回 | 点下 行动 / 扣 / 回 | 信号 歇 / 结 / 等 | 本卡一行 |
|---|---|---|---|---|---|---|---|---|
| fire | fire | 篝火 · 倒计时 −1，回 1 点体力 | 篝火 / 倒计时 −1，回 1 点体力 | 1 / 1 | 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 | 篝火 · 倒计时 −1，回 1 点体力 |
| tent | tent | 帐篷 · 倒计时 −2，回 2 点体力 | 帐篷 / 倒计时 −2，回 2 点体力 | 2 / 2 | 2 / 1 | 2 / 2 / 1 | 1 / 1 / 1 | 帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2） |
| tent_low | tent | 帐篷 · 倒计时 −2，回 2 点体力 | 帐篷 / 倒计时 −2，回 2 点体力 | 2 / 2 | 2 / 2 | 2 / 2 / 2 | 1 / 1 / 1 | 帐篷 · 倒计时 −2，回 2 点体力 |
| full | fire | 篝火 · 倒计时 −1，回 1 点体力 | 篝火 / 倒计时 −1，回 1 点体力 | 1 / 1 | 1 / 0 | 1 / 1 / 0 | 1 / 1 / 1 | 篝火 · 倒计时 −1，回 0 点体力（满了，原本 1） |
| a7_fire | fire | 篝火 · 倒计时 −1，回 1 点体力 | 篝火 / 倒计时 −1，回 1 点体力 | 1 / 1 | 2 / 1 | 1 / 2 / 1 | 1 / 1 / 1 | 篝火 · 倒计时 −2，回 1 点体力 |
| a7_tent | tent | 帐篷 · 倒计时 −2，回 2 点体力 | 帐篷 / 倒计时 −2，回 2 点体力 | 2 / 2 | 3 / 1 | 2 / 3 / 1 | 1 / 1 / 1 | 帐篷 · 倒计时 −3，回 1 点体力（满了，原本 2） |
| a7_plain | fire | 篝火 · 倒计时 −1，回 1 点体力 | 篝火 / 倒计时 −1，回 1 点体力 | 1 / 1 | 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 | 篝火 · 倒计时 −1，回 1 点体力 |
| nocd | fire | 篝火 · 倒计时 −1，回 1 点体力 | 篝火 / 倒计时 −1，回 1 点体力 | 1 / 1 | 无 / 1 | 1 / 0 / 1 | 1 / 1 / 1 | 篝火 · 没有倒计时，回 1 点体力 |
| pause | tent | 帐篷 · 倒计时 −2，回 2 点体力 | 帐篷 / 倒计时 −2，回 2 点体力 | 2 / 2 | 暂停 0 / 1 | 2 / 0 / 1 | 1 / 1 / 1 | 帐篷 · 倒计时暂停，不扣，回 1 点体力（满了，原本 2） |

## 对照

| 场景 | 说明 | 汇总=悬停效果 | 副本扣=点下 | 副本回=点下 | 原文扣=点下 | 原文回=点下 | 行动=行动钟 | 信号各一次 | 布置 |
|---|---|---|---|---|---|---|---|---|---|
| fire | 普通：体力差 1，点篝火 | 是 | 是 | 是 | 是 | 是 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 normal、关猎手 |
| tent | 普通：体力差 1，点帐篷（原文写回 2） | 是 | 是 | 是 | 是 | 否 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 normal、关猎手 |
| tent_low | 普通：体力 0，点帐篷（回满 2） | 是 | 是 | 是 | 是 | 是 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 normal、关猎手 |
| full | 满体力：点篝火 | 是 | 是 | 是 | 是 | 否 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 normal、关猎手 |
| a7_fire | 构造 · 进阶 7 取整：营地里累计行动点补到个位 9，点篝火 | 是 | 是 | 是 | 否 | 是 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 ascension_7、关猎手；构造：行动钟先记 4 点（累计 9），倒计时剩 27 |
| a7_tent | 构造 · 进阶 7 取整：同上，点帐篷 | 是 | 是 | 是 | 否 | 否 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 ascension_7、关猎手；构造：行动钟先记 4 点（累计 9），倒计时剩 27 |
| a7_plain | 进阶 7 不补点（个位不是 9），点篝火 | 是 | 是 | 是 | 是 | 是 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 ascension_7、关猎手 |
| nocd | 构造 · 没有倒计时（章节副本步数上限 0），点篝火 | 是 | 是 | 是 | 否 | 是 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 normal、关猎手；构造：章节换成副本（无地图源、步数上限 0），倒计时 没了 |
| pause | 构造 · 倒计时模块暂停，点帐篷 | 是 | 是 | 是 | 否 | 否 | 是 | 是 | 布置：free_mode 种子 9、出生点 4、难度 normal、关猎手；布置：倒计时模块暂停 true，剩 35（对外 CountdownModule.of 为空：true） |

## 同一局前后

### used：点篝火后再看：两件都用过（同一份），汇总写原因、悬停写原因，再点帐篷

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
click_fire: {"d_clock":1,"d_heard":{"event_waited":1,"resolved":1,"rested":1,"travel_waited":1},"d_left":1,"d_vit":1,"ok":true}
after: {"count":1,"fire_enabled":false,"fire_hover":"篝火\n这一份用过了","fire_mine":"篝火 · 这一份用过了","lang":"zh","summary":"篝火 · 这一份用过了\n帐篷 · 这一份用过了\n体力 +1，现在 3 / 3","tent_enabled":false,"tent_hover":"帐篷\n这一份用过了","tent_mine":"帐篷 · 这一份用过了"}
fire_state: {"effect":"倒计时 −1，回 1 点体力","enabled":false,"index":0,"why":"这一份用过了"}
tent_state: {"effect":"倒计时 −2，回 2 点体力","enabled":false,"index":1,"why":"这一份用过了"}
tent_mine: "帐篷 · 这一份用过了"
click_tent: {"d_clock":0,"d_heard":{"event_waited":0,"resolved":0,"rested":0,"travel_waited":0},"d_left":0,"d_vit":0,"ok":false}
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手"]
```

### stale：点篝火前留住旧营地屏，点完在旧屏上再点帐篷、篝火；新屏上再点篝火（重复点）

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
click_fire: {"d_clock":1,"d_heard":{"event_waited":1,"resolved":1,"rested":1,"travel_waited":1},"d_left":1,"d_vit":1,"ok":true}
new_screen: true
stale_tent: {"d_clock":0,"d_heard":{"event_waited":0,"resolved":0,"rested":0,"travel_waited":0},"d_left":0,"d_vit":0,"ok":false}
stale_fire: {"d_clock":0,"d_heard":{"event_waited":0,"resolved":0,"rested":0,"travel_waited":0},"d_left":0,"d_vit":0,"ok":false}
again_fire: {"d_clock":0,"d_heard":{"event_waited":0,"resolved":0,"rested":0,"travel_waited":0},"d_left":0,"d_vit":0,"ok":false}
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手"]
```

### reopen：收起背包原地重画：用前、用后各一次，比汇总、悬停、行数和汇总面板个数

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
reopen_before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
click_fire: {"d_clock":1,"d_heard":{"event_waited":1,"resolved":1,"rested":1,"travel_waited":1},"d_left":1,"d_vit":1,"ok":true}
used: {"count":1,"fire_enabled":false,"fire_hover":"篝火\n这一份用过了","fire_mine":"篝火 · 这一份用过了","lang":"zh","summary":"篝火 · 这一份用过了\n帐篷 · 这一份用过了\n体力 +1，现在 3 / 3","tent_enabled":false,"tent_hover":"帐篷\n这一份用过了","tent_mine":"帐篷 · 这一份用过了"}
reopen_after: {"count":1,"fire_enabled":false,"fire_hover":"篝火\n这一份用过了","fire_mine":"篝火 · 这一份用过了","lang":"zh","summary":"篝火 · 这一份用过了\n帐篷 · 这一份用过了\n体力 +1，现在 3 / 3","tent_enabled":false,"tent_hover":"帐篷\n这一份用过了","tent_mine":"帐篷 · 这一份用过了"}
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手"]
```

### reload：用前存档退出、读盘继续：比汇总、悬停，再点篝火比实扣

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
reloaded: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
screen: "event"
click_fire: {"d_clock":1,"d_heard":{"event_waited":1,"resolved":1,"rested":1,"travel_waited":1},"d_left":1,"d_vit":1,"ok":true}
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手","存档退出 true、读盘继续 true，停在 event"]
```

### reload_en：用前设置语言改英文后读盘：比英文汇总、悬停和副本，再点帐篷

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
reloaded: {"count":1,"fire_enabled":true,"fire_hover":"Campfire\nCountdown −1, restore 1 Vitality","fire_mine":"Campfire · Countdown −1, restore 1 Vitality","lang":"en","summary":"Campfire · Countdown −1, restore 1 Vitality\nTent · Countdown −2, restore 2 Vitality","tent_enabled":true,"tent_hover":"Tent\nCountdown −2, restore 2 Vitality","tent_mine":"Tent · Countdown −2, restore 1 Vitality (capped, 2 listed)"}
tent_mine: "Tent · Countdown −2, restore 1 Vitality (capped, 2 listed)"
click_tent: {"d_clock":2,"d_heard":{"event_waited":1,"resolved":1,"rested":1,"travel_waited":1},"d_left":2,"d_vit":1,"ok":true}
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手","存档退出 true、设置语言改成 en、读盘继续 true，停在 event"]
```

### live_en：局内直接切英文（营地原地重画）再切回中文：比汇总、悬停

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
en: {"count":1,"fire_enabled":true,"fire_hover":"Campfire\nCountdown −1, restore 1 Vitality","fire_mine":"Campfire · Countdown −1, restore 1 Vitality","lang":"en","summary":"Campfire · Countdown −1, restore 1 Vitality\nTent · Countdown −2, restore 2 Vitality","tent_enabled":true,"tent_hover":"Tent\nCountdown −2, restore 2 Vitality","tent_mine":"Tent · Countdown −2, restore 1 Vitality (capped, 2 listed)"}
zh_back: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手"]
```

### live_en_used：点篝火后局内切英文、再切回中文：造物行跟着换，歇完那一行（额外告示）还是不是旧语言

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
click_fire: {"d_clock":1,"d_heard":{"event_waited":1,"resolved":1,"rested":1,"travel_waited":1},"d_left":1,"d_vit":1,"ok":true}
used: {"count":1,"fire_enabled":false,"fire_hover":"篝火\n这一份用过了","fire_mine":"篝火 · 这一份用过了","lang":"zh","summary":"篝火 · 这一份用过了\n帐篷 · 这一份用过了\n体力 +1，现在 3 / 3","tent_enabled":false,"tent_hover":"帐篷\n这一份用过了","tent_mine":"帐篷 · 这一份用过了"}
en: {"count":1,"fire_enabled":false,"fire_hover":"Campfire\nAlready used","fire_mine":"Campfire · Already used","lang":"en","summary":"Campfire · Already used\nTent · Already used\n体力 +1，现在 3 / 3","tent_enabled":false,"tent_hover":"Tent\nAlready used","tent_mine":"Tent · Already used"}
zh_back: {"count":1,"fire_enabled":false,"fire_hover":"篝火\n这一份用过了","fire_mine":"篝火 · 这一份用过了","lang":"zh","summary":"篝火 · 这一份用过了\n帐篷 · 这一份用过了\n体力 +1，现在 3 / 3","tent_enabled":false,"tent_hover":"帐篷\n这一份用过了","tent_mine":"帐篷 · 这一份用过了"}
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手"]
```

### reload_after：点篝火后存档退出、读盘继续：停在哪一屏、行动点 / 体力有没有再变

```
camp: true
before: {"count":1,"fire_enabled":true,"fire_hover":"篝火\n倒计时 −1，回 1 点体力","fire_mine":"篝火 · 倒计时 −1，回 1 点体力","lang":"zh","summary":"篝火 · 倒计时 −1，回 1 点体力\n帐篷 · 倒计时 −2，回 2 点体力","tent_enabled":true,"tent_hover":"帐篷\n倒计时 −2，回 2 点体力","tent_mine":"帐篷 · 倒计时 −2，回 1 点体力（满了，原本 2）"}
click_fire: {"d_clock":1,"d_heard":{"event_waited":1,"resolved":1,"rested":1,"travel_waited":1},"d_left":1,"d_vit":1,"ok":true}
screen: "map"
camp_after: false
d_clock: 0
d_vit: 0
d_left: 0
notes: ["布置：free_mode 种子 9、出生点 4、难度 normal、关猎手","存档退出 true、读盘继续 true，停在 map"]
```

宿主读点：
- ui/game/rest_camp_screen.gd _build_pieces / _build_rest_summary：造物的效果 = 选项文字按模板展开；汇总每行「名字 · 效果（能用）/ 原因（不能用）」，再加歇完那一行
- ui/game/rest_camp_screen.gd _on_piece_hovered：悬停浮窗：名字 + 效果；不能用写原因，原因空写「现在用不了」
- data/authoring/events/rest_default.json：篝火 = 原地耗时 1 + 照常休息；帐篷 = 原地耗时 2 + 照常休息 + 回体力；文字「倒计时 −{pass_time_actions}」
- core/run/modules/countdown_module.gd spent_at：倒计时扣 = 累计行动点 ×（100 + 进阶多扣几成）/ 100 向下取整；暂停冻结累计
- core/run/game_flow.gd choose_event / _back_to_camp：营地里选了不跳屏：营地重开、冒「体力 +N」
- save / load：Mod620Run.save / restore（开关）
