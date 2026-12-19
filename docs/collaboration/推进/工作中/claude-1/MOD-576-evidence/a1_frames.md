## MOD-576 自然升级时选牌与进点界面：真实引擎帧

搜索范围：章节 free_mode, slice_ruins × 种子 1–6，每局最多 12 步（往深走：没走过的邻点里环最深、同环编号小；路上界面按玩家常见选择看完，选牌选第一张）。试了 1 局 3 步。
样例：章节 free_mode，种子 1，路径 [2, 10, 18, 24]（第 1 个是入口）。开局那次选牌点第一张。

### 路线逐步（动画关着走的搜索）

| 步 | 点 | 环 | 类型 | 经验 前→后 | 等级 前→后 | 欠选 前→后 | 这步来源 | 屏 | 分类 | 走完那一刻 |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2→10 | 1 | battle | 0.0→8.0 | 1→1 | 0→0 | { "depth": 8.0 } | PREBATTLE | screen | screen_first |
| 2 | 10→18 | 2 | battle | 8.0→16.0 | 1→2 | 0→1 | { "depth": 8.0 } | PREBATTLE | same | both |
| 3 | 18→24 | 3 | event | 16.0→24.0 | 2→3 | 0→1 | { "depth": 8.0 } | EVENT | same | both |

欠选「前」是走这一步之前还欠着的（旧选牌：上一步收尾时都选掉了，所以是 0）；「后」多出来的是本步新升。

### 动画开 · 点第一张牌 · 老玩家（讲解都看过）

判定：先后对。结束：MAP，欠选 0，这一屏开了 1 次，点记成走过 是。
注：界面按玩家常见选择看完（直接调流程，第 130 帧）

| 帧 | 阶段 | 压着 | 选牌 | 为这步弹 | 叠层 | 没站定 | 流程屏 | 开了几次 | 欠选 | 焦点 | 鼠标下 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | click_node | — | — | — | — | — | MAP | 0 | 0 | — | @Control@3553/@Control@3555/@Control@3556 |
| 3 | click_node | 是 | — | — | — | 是 | EVENT | 1 | 1 | — | @Control@3553/@Control@3555/@Control@3556 |
| 5 | wait_pick | 是 | — | — | — | 是 | EVENT | 1 | 1 | — | @Control@3553/@Control@3555/@Control@3556 |
| 109 | wait_pick | 是 | 是 | 是 | — | — | EVENT | 1 | 1 | — | @Control@3553/@Control@3555/@Control@3556 |
| 110 | act | 是 | 是 | 是 | — | — | EVENT | 1 | 1 | — | @Control@3553/@Control@3555/@Control@3556 |
| 111 | act | 是 | 是 | 是 | — | — | EVENT | 1 | 1 | — | @VBoxContainer@5793/@HBoxContainer@5770/Card0 |
| 113 | act | 是 | — | — | — | — | EVENT | 1 | 0 | — | — |
| 114 | act | — | — | — | @Control@5923 | — | EVENT | 1 | 0 | — | — |
| 130 | back | — | — | — | @Control@5923 | — | EVENT | 1 | 0 | — | — |
| 131 | back | — | — | — | — | — | MAP | 1 | 0 | — | — |
| 140 | reopen | — | — | — | — | — | MAP | 1 | 0 | — | — |

### 动画开 · Esc · 老玩家（讲解都看过）

判定：先后对。结束：MAP，欠选 0，这一屏开了 1 次，点记成走过 是。
注：界面按玩家常见选择看完（直接调流程，第 130 帧）；经验值管重开（直接调 show_level_pick，第 139 帧）

| 帧 | 阶段 | 压着 | 选牌 | 为这步弹 | 叠层 | 没站定 | 流程屏 | 开了几次 | 欠选 | 焦点 | 鼠标下 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | click_node | — | — | — | — | — | MAP | 0 | 0 | — | @Control@6586/@Control@6588/@Control@6589 |
| 3 | click_node | 是 | — | — | — | 是 | EVENT | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 5 | wait_pick | 是 | — | — | — | 是 | EVENT | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 109 | wait_pick | 是 | 是 | 是 | — | — | EVENT | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 110 | act | 是 | 是 | 是 | — | — | EVENT | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 111 | act | 是 | — | — | — | — | EVENT | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 112 | act | — | — | — | @Control@8947 | — | EVENT | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 130 | back | — | — | — | @Control@8947 | — | EVENT | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 131 | back | — | — | — | — | — | MAP | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 140 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | @Control@6586/@Control@6588/@Control@6589 |
| 141 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | @VBoxContainer@9045/@HBoxContainer@9022/Card0 |
| 143 | reopen | — | — | — | — | — | MAP | 1 | 0 | — | — |

### 动画关 · 点第一张牌 · 老玩家（讲解都看过）

判定：选牌和界面同时开着 50 帧（第 3–52 帧）；界面（第 3 帧）比选牌收起（第 65 帧）早。结束：MAP，欠选 0，这一屏开了 1 次，点记成走过 是。
注：点第一张牌 10 次没收（鼠标下是 Book/Image/@TextureRect@12105）；界面按玩家常见选择看完（直接调流程，第 52 帧）

| 帧 | 阶段 | 压着 | 选牌 | 为这步弹 | 叠层 | 没站定 | 流程屏 | 开了几次 | 欠选 | 焦点 | 鼠标下 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | click_node | — | — | — | — | — | MAP | 0 | 0 | — | @Control@9777/@Control@9779/@Control@9780 |
| 3 | click_node | — | 是 | — | @Control@12097 | — | EVENT | 1 | 1 | — | @Control@9777/@Control@9779/@Control@9780 |
| 5 | wait_pick | — | 是 | — | @Control@12097 | — | EVENT | 1 | 1 | — | @Control@9777/@Control@9779/@Control@9780 |
| 11 | act | — | 是 | — | @Control@12097 | — | EVENT | 1 | 1 | — | @Control@9777/@Control@9779/@Control@9780 |
| 12 | act | — | 是 | — | @Control@12097 | — | EVENT | 1 | 1 | — | Book/Image/@TextureRect@12105 |
| 52 | back | — | 是 | — | @Control@12097 | — | EVENT | 1 | 1 | — | Book/Image/@TextureRect@12105 |
| 53 | back | — | 是 | — | — | — | MAP | 1 | 1 | — | — |
| 62 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | — |
| 63 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | @VBoxContainer@12008/@HBoxContainer@11985/Card0 |
| 65 | reopen | — | — | — | — | — | MAP | 1 | 0 | — | @VBoxContainer@12008/@HBoxContainer@11985/Card0 |
| 66 | reopen | — | — | — | — | — | MAP | 1 | 0 | — | — |

### 动画关 · Esc · 老玩家（讲解都看过）

判定：选牌和界面同时开着 29 帧（第 3–31 帧）；界面（第 3 帧）比选牌收起（第 44 帧）早。结束：MAP，欠选 0，这一屏开了 1 次，点记成走过 是。
注：界面按玩家常见选择看完（直接调流程，第 31 帧）

| 帧 | 阶段 | 压着 | 选牌 | 为这步弹 | 叠层 | 没站定 | 流程屏 | 开了几次 | 欠选 | 焦点 | 鼠标下 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | click_node | — | — | — | — | — | MAP | 0 | 0 | — | @Control@12801/@Control@12803/@Control@12804 |
| 3 | click_node | — | 是 | — | @Control@15121 | — | EVENT | 1 | 1 | — | @Control@12801/@Control@12803/@Control@12804 |
| 5 | wait_pick | — | 是 | — | @Control@15121 | — | EVENT | 1 | 1 | — | @Control@12801/@Control@12803/@Control@12804 |
| 11 | act | — | 是 | — | @Control@15121 | — | EVENT | 1 | 1 | — | @Control@12801/@Control@12803/@Control@12804 |
| 31 | back | — | 是 | — | @Control@15121 | — | EVENT | 1 | 1 | — | @Control@12801/@Control@12803/@Control@12804 |
| 32 | back | — | 是 | — | — | — | MAP | 1 | 1 | — | @Control@12801/@Control@12803/@Control@12804 |
| 41 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | @Control@12801/@Control@12803/@Control@12804 |
| 42 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | @VBoxContainer@15032/@HBoxContainer@15009/Card0 |
| 44 | reopen | — | — | — | — | — | MAP | 1 | 0 | — | @VBoxContainer@15032/@HBoxContainer@15009/Card0 |
| 45 | reopen | — | — | — | — | — | MAP | 1 | 0 | — | — |

### 动画开 · 点第一张牌 · 第一次玩（讲解没看）

判定：界面（第 109 帧）比选牌收起（第 279 帧）早。结束：MAP，欠选 0，这一屏开了 1 次，点记成走过 是。
注：鼠标没点动（鼠标下是 @Control@15224/@Control@15826/CoachOverlay），改用 map.step 走这一步（不是玩家输入）；界面按玩家常见选择看完（直接调流程，第 266 帧）；经验值管重开（直接调 show_level_pick，第 275 帧）

| 帧 | 阶段 | 压着 | 选牌 | 为这步弹 | 叠层 | 没站定 | 流程屏 | 开了几次 | 欠选 | 焦点 | 鼠标下 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | click_node | — | — | — | — | — | MAP | 0 | 0 | — | @Control@15224/@Control@15826/CoachOverlay |
| 5 | wait_pick | 是 | — | — | — | 是 | EVENT | 1 | 1 | — | @Control@15224/@Control@15826/CoachOverlay |
| 109 | wait_pick | — | — | — | @Control@18028 | — | EVENT | 1 | 1 | — | @Control@15224/@Control@15826/CoachOverlay |
| 246 | act | — | — | — | @Control@18028 | — | EVENT | 1 | 1 | — | @Control@15224/@Control@15826/CoachOverlay |
| 266 | back | — | — | — | @Control@18028 | — | EVENT | 1 | 1 | — | @Control@15224/@Control@15826/CoachOverlay |
| 267 | back | — | — | — | — | — | MAP | 1 | 1 | — | @Control@15224/@Control@15826/CoachOverlay |
| 276 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | @Control@15224/@Control@15826/CoachOverlay |
| 277 | reopen | — | 是 | — | — | — | MAP | 1 | 1 | — | @VBoxContainer@18126/@HBoxContainer@18103/Card0 |
| 279 | reopen | — | — | — | — | — | MAP | 1 | 0 | — | — |
