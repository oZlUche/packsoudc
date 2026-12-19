# MOD-622 店内首访提示只撤这一条、回地图重排（真实游戏屏、真实引擎输入）

每个场景同一起点跑两遍：「原」= 宿主原样；「副」= 隔离副本（进店前后比告示层每一份认出这一次推的提示，首个有效操作 / 离店只撤这一份，回地图按日晷边界重排）。

| 路线 | 场景 | 遍 | 推了 | 各下输入（有效？变了什么 → 撤） | 凭据去向 | 离店后地图上的卷（剩余秒） | 卷顶 / 日晷底 | 记录（提示 / 构造句） | 重排 |
|---|---|---|---|---|---|---|---|---|---|
| A | esc | 原 | line | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line | 双击挑选商品，双方自动补（57.9） | 78.0 / 172.0 | 提示×1 | 0 |
| A | esc | 副 | dropped | 键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| A | close | 原 | gone | 点 ×：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 宿主挪动:gone | （空） | 78.0 / 172.0 | 提示×1 | 0 |
| A | close | 副 | dropped | 点 ×：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| A | bag | 原 | line | 键 B：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line | 双击挑选商品，双方自动补（57.9） | 78.0 / 172.0 | 提示×1 | 0 |
| A | bag | 副 | dropped | 键 B：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| A | arrows | 原 | line | 键 Right：无效；键 Down：无效；键 Enter：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line | 双击挑选商品，双方自动补（57.8） | 78.0 / 172.0 | 提示×1 | 0 |
| A | arrows | 副 | dropped | 键 Right：无效；键 Down：无效；键 Enter：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| A | invalid | 原 | line | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line | 双击挑选商品，双方自动补（57.9） | 78.0 / 172.0 | 提示×1 | 0 |
| A | invalid | 副 | dropped | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| A | deal | 原 | gone | 双击货物（棋盘信号）：有效（table,ground,tbl_n）；点成交：无效（focus）；键 Escape：有效（screen,overlay,table,ground,purse,tbl_n） | 进店推句:line → 宿主挪动:gone | （空） | 78.0 / 172.0 | 提示×1 | 0 |
| A | deal | 副 | dropped | 双击货物（棋盘信号）：有效（table,ground,tbl_n） → 撤 line；点成交：无效（focus）；键 Escape：有效（screen,overlay,table,ground,purse,tbl_n） | 进店推句:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| A | idle | 原 | gone | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 宿主挪动:gone | （空） | 78.0 / 172.0 | 提示×1 | 0 |
| A | idle | 副 | gone | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 宿主挪动:gone | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| A | urgent_shown | 原 | gone | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 宿主挪动:gone → 推构造句:gone | 【急】构造告警：猎手逼近（3.9） | 78.0 / 172.0 | 猎手逼近×1，提示×1 | 0 |
| A | urgent_shown | 副 | gone | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 宿主挪动:gone → 推构造句:gone | 【急】构造告警：猎手逼近（3.9） | 178.0 / 172.0 | 猎手逼近×1，提示×1 | 1 |
| A | normal_shown | 原 | gone | 键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 宿主挪动:gone → 推构造句:gone | 构造告示：拾到一枚铜币（1.9） | 78.0 / 172.0 | 拾到一枚铜币×1，提示×1 | 0 |
| A | normal_shown | 副 | gone | 键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 宿主挪动:gone → 推构造句:gone | 构造告示：拾到一枚铜币（1.9） | 178.0 / 172.0 | 拾到一枚铜币×1，提示×1 | 1 |
| A | urgent_queued | 原 | line | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 推构造句: → 推构造句: → 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（59.0） | 78.0 / 172.0 | 提示×1，倒计时将尽×1，猎手逼近×1 | 0 |
| A | urgent_queued | 副 | dropped | 键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 推构造句: → 推构造句: → 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1，倒计时将尽×1，猎手逼近×1 | 1 |
| A | normal_queued | 原 | line | 键 J：无效；键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 推构造句: → 推构造句: → 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（58.9） | 78.0 / 172.0 | 提示×1，背包整理好了×1，拾到一枚铜币×1 | 0 |
| A | normal_queued | 副 | dropped | 键 J：无效；键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 推构造句: → 推构造句: → 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1，背包整理好了×1，拾到一枚铜币×1 | 1 |
| A | reenter | 原 | none | 键 Escape：有效（screen,overlay,table,purse,tbl_n）；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 进店推句:none | 双击挑选商品，双方自动补（55.7） | 78.0 / 172.0 | 提示×1 | 0 |
| A | reenter | 副 | none | 键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:line → 本卡撤:dropped → 进店推句:none | （空） | 178.0 / 172.0 | 提示×1 | 2 |
| B | esc | 原 | line | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（59.0） | 78.0 / 172.0 | 提示×1 | 0 |
| B | esc | 副 | dropped | 键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| B | close | 原 | gone | 点 ×：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 宿主挪动:gone | （空） | 78.0 / 172.0 | 提示×1 | 0 |
| B | close | 副 | dropped | 点 ×：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| B | bag | 原 | line | 键 B：有效（map_bag）；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（58.9） | 78.0 / 172.0 | 提示×1 | 0 |
| B | bag | 副 | dropped | 键 B：有效（map_bag） → 撤 line；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| B | arrows | 原 | line | 键 Right：无效；键 Down：无效；键 Enter：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（58.8）；包里一件能出手的都没有，（1.9） | 78.0 / 172.0 | 提示×1 | 0 |
| B | arrows | 副 | dropped | 键 Right：无效；键 Down：无效；键 Enter：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | 包里一件能出手的都没有，（1.9） | 178.0 / 172.0 | 提示×1 | 1 |
| B | invalid | 原 | line | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（58.9） | 78.0 / 172.0 | 提示×1 | 0 |
| B | invalid | 副 | dropped | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| B | deal | 原 | gone | 双击货物（棋盘信号）：有效（table,board,tbl_n）；点成交：有效（focus,wallet,purse,dealt,tbl_n）；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 宿主挪动:gone | 成交了：骨柄双手剑（1.9） | 78.0 / 172.0 | 提示×1 | 0 |
| B | deal | 副 | dropped | 双击货物（棋盘信号）：有效（table,board,tbl_n） → 撤 line；点成交：有效（focus,wallet,purse,dealt,tbl_n）；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 本卡撤:dropped | 成交了：骨柄双手剑（1.9） | 178.0 / 172.0 | 提示×1 | 1 |
| B | idle | 原 | gone | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 宿主挪动:gone | （空） | 78.0 / 172.0 | 提示×1 | 0 |
| B | idle | 副 | gone | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 宿主挪动:gone | （空） | 178.0 / 172.0 | 提示×1 | 1 |
| B | urgent_shown | 原 | gone | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 推构造句:line → 宿主挪动:gone | 【急】构造告警：猎手逼近（5.0） | 78.0 / 172.0 | 猎手逼近×1，提示×1 | 0 |
| B | urgent_shown | 副 | dropped | 键 J：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:pending → 宿主挪动:line → 推构造句:line → 本卡撤:dropped | 【急】构造告警：猎手逼近（4.0） | 178.0 / 172.0 | 猎手逼近×1，提示×1 | 1 |
| B | normal_shown | 原 | gone | 键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 推构造句:line → 宿主挪动:gone | 构造告示：拾到一枚铜币（3.0） | 78.0 / 172.0 | 拾到一枚铜币×1，提示×1 | 0 |
| B | normal_shown | 副 | dropped | 键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line | 进店推句:pending → 宿主挪动:line → 推构造句:line → 本卡撤:dropped | 构造告示：拾到一枚铜币（2.0） | 178.0 / 172.0 | 拾到一枚铜币×1，提示×1 | 1 |
| B | urgent_queued | 原 | line | 键 Escape：有效（screen,overlay,table,purse,tbl_n） | 推构造句: → 推构造句: → 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（60.0） | 78.0 / 172.0 | 提示×1，倒计时将尽×1，猎手逼近×1 | 0 |
| B | urgent_queued | 副 | dropped | 键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 pending | 推构造句: → 推构造句: → 进店推句:pending → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1，倒计时将尽×1，猎手逼近×1 | 1 |
| B | normal_queued | 原 | line | 键 J：无效；键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 推构造句: → 推构造句: → 进店推句:pending → 宿主挪动:line | 双击挑选商品，双方自动补（60.0） | 78.0 / 172.0 | 提示×1，背包整理好了×1，拾到一枚铜币×1 | 0 |
| B | normal_queued | 副 | dropped | 键 J：无效；键 Right：无效；键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 pending | 推构造句: → 推构造句: → 进店推句:pending → 本卡撤:dropped | （空） | 178.0 / 172.0 | 提示×1，背包整理好了×1，拾到一枚铜币×1 | 1 |
| B | reenter | 原 | none | 键 Escape：有效（screen,overlay,table,purse,tbl_n）；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 进店推句:none | 双击挑选商品，双方自动补（56.8） | 78.0 / 172.0 | 提示×1 | 0 |
| B | reenter | 副 | none | 键 Escape：有效（screen,overlay,table,purse,tbl_n） → 撤 line；键 Escape：有效（screen,overlay,table,purse,tbl_n） | 进店推句:pending → 宿主挪动:line → 本卡撤:dropped → 进店推句:none | （空） | 178.0 / 172.0 | 提示×1 | 2 |

宿主读点：
- ui/game/shop_screen.gd open → _first_visit_hint：存档位头一回进店：coach_seen 记上 shop_first_visit，往告示层推一句、停 60 秒（VISIT_HINT_SEC），_visit_hint_up = 真
- ui/game/game_screen.gd notice_layer：有导演时是导演那层（盖在所有屏之上，换屏不换层）；没有才在屏上自己挂一层
- ui/game/shop_screen.gd _input：店屏在树上、提示挂着时，任一鼠标按下 → dismiss 这一句；键盘不收
- ui/game/shop_screen.gd escape / leave：Esc = 离开（session.leave），店屏关掉，告示层不动
- ui/widgets/notice_layer.gd step / _pump：按真实帧减时，到 0 收卷；卷满（地图 2 卷）再来新句时最老那卷挂满 1 秒就收
- ui/game/map_screen.gd open → set_top(notice_top())：地图屏开时把卷顶挪到日晷下凸下面；从叠层回地图不重开，卷顶不动
- ui/game/map_screen.gd toggle_pause：开暂停窗清掉全部告示
- ui/game/game_screen.gd notice_cap：店屏是帐篷框：只留一卷；首访提示挂着时再来任何一句，提示的 60 秒被催成 1 秒（NoticeLayer._pump 催最老那卷）
- ui/widgets/notice_layer.gd dismiss(text)：按字收：排队里第一条同字的，没有再收挂着的第一卷同字的（本卡不用，改按卷对象 / 排队字典收）
- ui/game/map_screen.gd show_level_pick：普通升级的选牌窗（遮罩 + 面板），告示层在它上面
