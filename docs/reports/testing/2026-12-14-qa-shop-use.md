# 商店待成交物品的使用与本地存读

2026-12-14 · Godot 4.6.3 · [main c67606476](https://github.com/oZlUche/packsoudc/commit/c67606476214de35e9b6c161e1f72643a385a51e) 与 [#1316 59b526cad](https://github.com/oZlUche/packsoudc/commit/59b526cad92e5d24395e57738db7977749f25201)。两版各 8 组同装备测试及 17 组相关对照。均使用隔离测试档。未修改游戏或仓库脚本。

## 同一件装备

自由模式标准装备、种子 1，出生点 6 → 商店 17。受控钱包 1000，商人 133。用 InventoryService.enchant 给匕首 19 附「嗜血的」，另备毒药瓶 20 和「坚壁的」铸牌 28。各组从同样起点独立开局。卖出用 ShopScreen.offer，买回组先成交卖出再 take，取消用 withdraw，成交用 deal。每组连续两次 save_and_quit → continue_run → 17 走到 6 再回 17，枚举玩家背包、地面、商店，并比较订单和钱袋。[保存前自动撤桌](https://github.com/oZlUche/packsoudc/blob/c67606476/core/run/game_flow.gd#L1811) 属于现行规则。

| 保存前 | 两轮重访匕首位置 | 玩家 / 商人 | 复制、丢失、重复结算 |
|---|---|---|---|
| 待售 | 玩家 (4,0) | 1000 / 133 | 未确认 |
| 撤销出售 | 玩家 (4,0) | 1000 / 133 | 未确认 |
| 出售成交 | 商店 (6,5) | 1003 / 130 | 未确认 |
| 待买回 | 商店 (6,5) | 1003 / 130 | 未确认 |
| 撤销买回 | 商店 (6,5) | 1003 / 130 | 未确认 |
| 买回成交 | 玩家 (4,0) | 1000 / 133 | 未确认 |

六组中每次匕首仅一件，原附魔保留，毒药瓶和铸牌各一件，待成交清单清空。两轮重访快照一致。另两组在待售与待买回时拖入铸牌，均允许覆盖。待售撤桌后玩家得到「坚壁的」匕首；待买回撤桌后商店恢复「嗜血的」匕首，玩家损失铸牌。均无第二笔成交。

| 尝试 | 结果与判定 |
|---|---|
| 匕首 + 毒药瓶 | 待售和未付款时界面拒绝，正式买回能开确认窗。界面绕过未确认 |
| 消耗匕首 | 菜单无进食，FoodModule.eat 返回空。匕首本身不可食用，不能据此推断食物受保护 |
| 铸牌拖到匕首 | [QA-Shop-Enchant](../../collaboration/qa/未解决区/QA-Shop-Enchant.md) 已确认，阻塞。反向使用商人的铸牌还可免费附魔 |
| 托付匕首 | 商店节点 open_safe 拒绝，托付绕过未确认 |

以上三项拒绝检查（合成、进食、托付）前后比对所跟踪物品 UID、位置、件数、附魔、订单和资金，组合快照相同。附魔另行操作。

## 相邻对照与判定依据

- [QA-Shop-Eat](../../collaboration/qa/未解决区/QA-Shop-Eat.md) 已确认，阻塞。先卖口粮再取回不付款，实际调用背包菜单已启用的进食动作，读档保留 7 步，重访货架仍有原件。控制获得啖肉吮血后，鳗段同样可吃，读档保留 32 点加成记录。仅上桌的玩家口粮无吃按钮，付清买回后吃掉则无货架副本。
- [QA-Shop-Fuse](../../collaboration/qa/未解决区/QA-Shop-Fuse.md) 仅服务层确认。纱布与亚麻布卷的待售、未付款界面均拒绝，付款后确认能产出绷带卷。绕过界面直接调用 fuse 才见成品与商店原料并存，玩家路径未确认。
- 商店直接拖铸牌和先取到背包再拖均复现。主线卖此测试铸牌收入 3，开发分支 0。按各自实收核对，未将差价单列为缺陷。单纯待售物参与附魔的规则取舍留主会话，已确认的损失来自商人所有物。
- 取未付款口粮后走回 6，商店关闭且玩家已不持有该 UID。受控定位免费撤离点，开托付屏后 put_in 旧 UID 返回 false，封存为空。复位到商店点后存读重访，仅商人持有口粮。未模拟全程步行至出口。

## 证据与局限

使用 1920×1080 无头界面和真实本地存档。用临时探针运行 `godot --headless -s /tmp/knifeqa.gd -- sellpending sellcancel selldeal buypending buycancel buydeal sellenchant buyenchant`。相邻组用同样命令分别运行 useqa.gd 与 use2.gd，模式见下。两版各三批退出 0，仅表示采集完成。首次搭建漏开商店面板的空引用批次已排除。正式批次无脚本异常，退出时有 ObjectDB 和资源未释放日志，来源未定位。拒绝及空返回为预期负例。未测真人实机、跨版本迁移、中断写盘。

下列同装备日志两版逐行相同，列一份。快照依次为玩家余额、商人余额、待买、待卖和物品列表。每件依次为容器（1 玩家，0 商店）、UID、数量、格坐标、附魔前缀。相邻组保留关键观测，两版差异见上文。

```text
QA mode sellpending
QA checks [&"withdraw"] fuse false eat {  } entrust false unchanged true
QA before [1000, 133, {  }, { 19: 3 }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA back 0 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "嗜血的"], [1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"]]]
QA back 1 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "嗜血的"], [1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"]]]
QA mode sellcancel
QA checks [&"withdraw"] fuse false eat {  } entrust false unchanged true
QA before [1000, 133, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [1, 19, 1, (4, 0), "嗜血的"]]]
QA back 0 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "嗜血的"], [1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"]]]
QA back 1 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "嗜血的"], [1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"]]]
QA mode selldeal
QA checks [&"withdraw"] fuse false eat {  } entrust false unchanged true
QA before [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA back 0 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA back 1 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA mode buypending
QA checks [&"withdraw", &"lock", &"bench"] fuse false eat {  } entrust false unchanged true
QA before [1003, 130, { 19: 3 }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [1, 19, 1, (4, 0), "嗜血的"]]]
QA back 0 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA back 1 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA mode buycancel
QA checks [&"withdraw", &"lock", &"bench"] fuse false eat {  } entrust false unchanged true
QA before [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA back 0 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA back 1 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA mode buydeal
QA checks [&"withdraw", &"lock", &"bench"] fuse false eat {  } entrust false unchanged true
QA paid preview true
QA before [1000, 133, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"], [1, 19, 1, (4, 0), "嗜血的"]]]
QA back 0 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "嗜血的"], [1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"]]]
QA back 1 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "嗜血的"], [1, 20, 1, (5, 0), "-"], [1, 28, 1, (2, 1), "坚壁的"]]]
QA mode sellenchant
QA checks [&"withdraw"] fuse false eat {  } entrust false unchanged true
QA drag true true
QA before [1000, 133, {  }, { 19: 3 }, [[1, 20, 1, (5, 0), "-"], [0, 19, 1, (6, 5), "坚壁的"]]]
QA back 0 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "坚壁的"], [1, 20, 1, (5, 0), "-"]]]
QA back 1 [1000, 133, {  }, {  }, [[1, 19, 1, (4, 0), "坚壁的"], [1, 20, 1, (5, 0), "-"]]]
QA mode buyenchant
QA checks [&"withdraw", &"lock", &"bench"] fuse false eat {  } entrust false unchanged true
QA drag true true
QA before [1003, 130, { 19: 3 }, {  }, [[1, 20, 1, (5, 0), "-"], [1, 19, 1, (4, 0), "坚壁的"]]]
QA back 0 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA back 1 [1003, 130, {  }, {  }, [[1, 20, 1, (5, 0), "-"], [0, 19, 1, (6, 5), "嗜血的"]]]
QA mode food
QA action eat_food true
QA saved true continued true 1001 food [{ "id": "ration", "left": 7, "steps": 7, "mult": 1.0, "fruit": false }]
QA item 0 19 ration enchanted false
QA mode foodpaid
QA action eat_food true
QA saved true continued true 1000 food [{ "id": "ration", "left": 7, "steps": 7, "mult": 1.0, "fruit": false }]
QA mode foodoffer
QA item 1 19 ration enchanted false
QA mode token
QA drag true true true
QA item 1 19 knife enchanted true
QA item 0 23 forge_token enchanted true
QA mode knife
QA drag true true true
QA item 0 19 knife enchanted false
QA mode tokenoffer
QA drag true true true
QA item 1 19 knife enchanted true
QA mode knifeoffer
QA drag true true true
QA item 1 19 knife enchanted true
QA mode own
QA drag true true true
QA item 1 19 knife enchanted true
QA mode fuse
QA fuse false false
QA item 1 20 linen_bolt enchanted false
QA item 0 19 bandage enchanted false
QA mode fuseoffer
QA fuse false false
QA item 1 19 bandage enchanted false
QA item 1 20 linen_bolt enchanted false
QA mode fusepaid
QA fuse true true
QA item 1 19 bandage enchanted false
QA item 1 20 linen_bolt enchanted false
QA mode foodbrute
QA action eat true
QA bonus 32.0
QA item 0 19 eel_cut enchanted false
QA mode fuseservice
QA fuse false false
QA direct { "ok": true, "output": "bandage_roll", "recipe": "bandage_roll", "where": "board", "log": ["「纱布」和「亚麻布卷」合成了「绷带卷」。"] }
QA item 1 21 bandage_roll enchanted false
QA item 0 19 bandage enchanted false
QA mode fusepaid
QA fuse true true
QA item 1 21 bandage_roll enchanted false
QA mode tokenshelf
QA drag true true true
QA item 1 19 knife enchanted true
QA item 0 23 forge_token enchanted true
QA mode knifeshelf
QA drag true true true
QA item 0 19 knife enchanted false
QA mode foodsafe
QA action eat_food true
QA depart true active false held false
QA open true
QA put false close false sealed {  }
QA item 0 19 ration enchanted false
```
