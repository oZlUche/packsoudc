# 追索旧档与重建凭据

主线 370928c81。两个独立候选，Godot 4.7.1 headless，隔离用户目录。仅定向复测，未合流。以下为独立存档实测节选。

## [旧档返修](../../collaboration/qa/未解决区/QA-Recovery-Legacy.md)

#1428 b77c2b056。用 _legacy 的 plate_cuirass、old_run、编号 10，各组只改一处。按 ok、删 uid、origin=[]、seq=[]、替换来源键前缀、state=[] 顺序独立存盘、读回、free_mode 种子 1 出发到落点。-1 为无 remaining 字段的测试显示值。seq 组两次脚本错误来自游戏解析；来源不匹配仍可取，未证实重复发物。

```text
QA ok placed=placed status=["active", 2] got=true
QA uid placed=closed status=["active", -1] got=false
QA origin placed=closed status=["active", -1] got=false
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
          at: from_dict (res://core/inventory/item_instance.gd:311)
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
          at: from_dict (res://core/inventory/item_instance.gd:311)
QA seq placed=placed status=["active", 2] got=false
QA key placed=placed status=["active", 2] got=true
QA state placed=closed status=["active", -1] got=false
```

## [重建资格](../../collaboration/qa/未解决区/QA-Rebuild-Trail.md)

#1418 e0fc7c49b。_expired 构造到期记录，替换 charged_runs 后逐组 save_meta，新流程从磁盘读回，核对 snapshot 和 evaluate。重复、空、数字三组误判，合法和少一趟两组符合预期。

```text
QA bengshan ["a", "b", "c"] expired { "eligible": true, "reason": "eligible" }
QA bengshan ["a", "a", "a"] expired { "eligible": true, "reason": "eligible" }
QA bengshan ["", "", ""] expired { "eligible": true, "reason": "eligible" }
QA bengshan ["a", "b"] unconfirmed { "eligible": false, "reason": "not_final" }
QA bengshan [1.0, 2.0, 3.0] expired { "eligible": true, "reason": "eligible" }
```

## 范围

分别运行 tests/run_tests.gd 过滤 test_qa_recovery 与 test_p06_rebuild，64 项和 182 项均通过，零跳过，未覆盖上述新负例。重号暂缓告警为预期，退出有 ObjectDB 和资源未释放提示。未发现工具导致上述误判。未测真人实机、真实商店、实际重建交易及最终全量。两个分支均未证实正常流程产生这种异常存档。
