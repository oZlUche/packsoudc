# 商店合堆与撤单、存读、重访交叉排查

2026-12-14 · [QA-Shop-Stack](../../collaboration/qa/QA-Shop-Stack.md) · 历史缺陷，待修复。沿用[整摞估价](2026-12-14-p05-3-stack-review.md)与[组合估价](2026-12-14-p05-3-combo-review.md)结果。本轮只判断未再次成交时是否守恒，不重验价格。

## 重访实账

起始玩家 1000、商人 133。卖出 UID 19 的 5 枚后，玩家余 UID 20 的 2 枚。此后没有第二次成交，预期保留首笔余额、双方合计 7 枚。下表均为存盘退出、继续游戏、走回原店后的值，地面均为 0。

| 版本 | 操作 | 玩家 / 商人余额 | 玩家 / 商人件数 | 总量差 |
|---|---|---|---|---|
| main 513c61ead | 普通取货离店 | 1001 / 132 | 2 / 5 | 0 |
| 同上 | 商人拖向玩家 | 1001 / 132 | 7 / 5 | +5 |
| 同上 | 玩家拖向商人 | 1001 / 132 | 0 / 5 | −2 |
| #1316 59b526cad | 普通取货离店 | 1009 / 124 | 2 / 5 | 0 |
| 同上 | 商人拖向玩家 | 1009 / 124 | 7 / 5 | +5 |
| 同上 | 玩家拖向商人 | 1009 / 124 | 0 / 5 | −2 |

正向拖放让玩家无偿拿回已售数量并保留卖款，离店时 taken 仍引用消失的 19。反向时商店临时堆变为 7，given 为空，没有第二笔支付。两个方向磁盘地图均保留成交时的 5 枚。实测为数量复制和丢失，未见同 UID 双持、重复扣款或无法读档。未推断无限循环。

## 复现环境和证据

Godot 4.6.3，独立临时目录，1920×1080 无头界面。两个版本各三次独立运行。临时探针命令 `godot --headless -s /tmp/shopqa.gd -- forward`，另两组参数为 reverse、control。六次均退出 0，退出码只表示采集完成。以下步骤可用仓库现有接口重建，无需依赖临时文件。

1. 参照 tests/ui/test_shop_keys.gd 的开屏方式。TestSupport 加载 free_mode 的 loadouts、events、faiths、recipes，FlowSupport.flow 建局，standard 开局装备，种子 1，选择 earth，出生点 6，受控增加 1000 钱，step_to(17) 打开实际商店。用 ItemInstance.create 与 set_stack 配置两摞普通 earth_crystal 并放入玩家棋盘，不改归属表或报价。
2. ShopScreen.offer(19) 后 deal，等待 6 帧。对照用 take(19)。两组拖放分别取 merchant_view 和背包 board_view 作源或目标，以源格中心调用 DragLayer._on_grab_requested，以目标格中心全局坐标调用 drop_at。记录抓取成功和实际命中，调用 sync 观察，不直接调用合堆服务。
3. ShopScreen.leave，GameFlow.save_and_quit 和 continue_run，走 17 → 6 → 17。读取 current_shop 的 home_board、home_ground、board，逐 UID 核对 stack_count，并比对钱包与商人钱袋。

早期探针遇到资源尚未导入、未选信仰的类型日志和误用 resume，均排除在最终证据外。最终六组无脚本异常，退出清理均有 ObjectDB 及资源未释放日志，来源未定位；账目取于退出前。无预期负向报错。未覆盖结晶自然生成、旧版本跨版本迁移、真人和实机体验，后两项待统一验证。

## 六次采集摘录

每行物品数组依次为玩家棋盘、地面、商店，各项为 UID 与数量。

### 513c61ead · control

```text
QA seed { "seed": 1, "entry": 6, "next": 17 }
QA moved true
QA setup true true
QA initial wallet/purse 1000/133 board/ground/shop [[[19, 5], [20, 2]], [], []] taken {  } given {  }
QA sell true true
QA sold wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA filters false true true (90.0, 330.0) (1384.0, 200.0)
QA take true
QA drop wallet/purse 1001/132 board/ground/shop [[[20, 2], [19, 5]], [], []] taken { 19: 1 } given {  }
QA leave wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA save true
QA continue true
QA reload 1001
QA loaded 20 2
QA return true true
QA revisit wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
```

### 513c61ead · forward

```text
QA seed { "seed": 1, "entry": 6, "next": 17 }
QA moved true
QA setup true true
QA initial wallet/purse 1000/133 board/ground/shop [[[19, 5], [20, 2]], [], []] taken {  } given {  }
QA sell true true
QA sold wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA filters false true true (90.0, 330.0) (1384.0, 200.0)
QA grab true target true (5, 0) (5, 0)
QA drop wallet/purse 1001/132 board/ground/shop [[[20, 7]], [], []] taken { 19: 1 } given {  }
QA leave wallet/purse 1001/132 board/ground/shop [[[20, 7]], [], []] taken { 19: 1 } given {  }
QA save true
QA continue true
QA reload 1001
QA loaded 20 7
QA return true true
QA revisit wallet/purse 1001/132 board/ground/shop [[[20, 7]], [], [[19, 5]]] taken {  } given {  }
```

### 513c61ead · reverse

```text
QA seed { "seed": 1, "entry": 6, "next": 17 }
QA moved true
QA setup true true
QA initial wallet/purse 1000/133 board/ground/shop [[[19, 5], [20, 2]], [], []] taken {  } given {  }
QA sell true true
QA sold wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA filters true false true (330.0, 30.0) (570.0, 492.0)
QA grab true target true (1, 5) (1, 5)
QA drop wallet/purse 1001/132 board/ground/shop [[], [], [[19, 7]]] taken {  } given {  }
QA leave wallet/purse 1001/132 board/ground/shop [[], [], [[19, 7]]] taken {  } given {  }
QA save true
QA continue true
QA reload 1001
QA return true true
QA revisit wallet/purse 1001/132 board/ground/shop [[], [], [[19, 5]]] taken {  } given {  }
```

### 59b526cad · control

```text
QA seed { "seed": 1, "entry": 6, "next": 17 }
QA moved true
QA setup true true
QA initial wallet/purse 1000/133 board/ground/shop [[[19, 5], [20, 2]], [], []] taken {  } given {  }
QA sell true true
QA sold wallet/purse 1009/124 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA filters false true true (90.0, 330.0) (1384.0, 200.0)
QA take true
QA drop wallet/purse 1009/124 board/ground/shop [[[20, 2], [19, 5]], [], []] taken { 19: 9 } given {  }
QA leave wallet/purse 1009/124 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA save true
QA continue true
QA reload 1009
QA loaded 20 2
QA return true true
QA revisit wallet/purse 1009/124 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
```

### 59b526cad · forward

```text
QA seed { "seed": 1, "entry": 6, "next": 17 }
QA moved true
QA setup true true
QA initial wallet/purse 1000/133 board/ground/shop [[[19, 5], [20, 2]], [], []] taken {  } given {  }
QA sell true true
QA sold wallet/purse 1009/124 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA filters false true true (90.0, 330.0) (1384.0, 200.0)
QA grab true target true (5, 0) (5, 0)
QA drop wallet/purse 1009/124 board/ground/shop [[[20, 7]], [], []] taken { 19: 9 } given {  }
QA leave wallet/purse 1009/124 board/ground/shop [[[20, 7]], [], []] taken { 19: 9 } given {  }
QA save true
QA continue true
QA reload 1009
QA loaded 20 7
QA return true true
QA revisit wallet/purse 1009/124 board/ground/shop [[[20, 7]], [], [[19, 5]]] taken {  } given {  }
```

### 59b526cad · reverse

```text
QA seed { "seed": 1, "entry": 6, "next": 17 }
QA moved true
QA setup true true
QA initial wallet/purse 1000/133 board/ground/shop [[[19, 5], [20, 2]], [], []] taken {  } given {  }
QA sell true true
QA sold wallet/purse 1009/124 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
QA filters true false true (330.0, 30.0) (570.0, 492.0)
QA grab true target true (1, 5) (1, 5)
QA drop wallet/purse 1009/124 board/ground/shop [[], [], [[19, 7]]] taken {  } given {  }
QA leave wallet/purse 1009/124 board/ground/shop [[], [], [[19, 7]]] taken {  } given {  }
QA save true
QA continue true
QA reload 1009
QA return true true
QA revisit wallet/purse 1009/124 board/ground/shop [[], [], [[19, 5]]] taken {  } given {  }
```
