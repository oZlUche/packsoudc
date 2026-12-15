# QA-Recovery-Hints · 最后一次机会的提示时机

待修复与补验，交修复 Claude 和排查 Codex。来源 [P06-4](../../推进/发布/P06-4.md) · [#1413](https://github.com/oZlUche/packsoudc/pull/1413) · `81de694e5d18295bd7fe36303c1b8639fccab5b7` · [主线实测](../../../reports/testing/2026-12-15-recovery-hints.md)。影响同章末次说明和线索可见性，没有证据表明此处误扣机会或丢失物品。与旧档、原件归属、到期凭据各单分开处理。

## 已见与待核

- 中英三档出发页均在地图生成前就说「本趟仍可取回，离开本章后到期」。[出发文案](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/text/ui_text.gd#L1003-L1010)仅多次机会说明放不下不扣。[选择文案](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/run/p06/recovery.gd#L217-L234)只看同章剩余次数。
- [放置](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/run/p06/recovery.gd#L82-L98)可能返回 no_location，仍在等待。[地图提示](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/run/p06/recovery.gd#L255-L260)找不到节点就返回空。[原测试](https://github.com/oZlUche/packsoudc/blob/81de694e5/tests/run/test_p06_recovery.gd#L93-L111)只在余三次构造无落点。末次无落点的整局表现尚待复现。

## 处理与复测

1. 从有合法扣次历史的 waiting 余一次出发。同章生成前说明这是最后一次机会，成功放置才消耗，放不下保留。无合适点时明确本趟未放置、不扣次，离章、读档、下次出发仍有一次。不要造假坐标或修改扣次规则。
2. 对照同章成功放置，active 余零才显示本趟可取、离章到期。中途读档不能重扣，拾取后消标，未取离章才到期。对照多次、异章和关闭开关。中英均检查语义，不能只比对同一翻译键。
3. [截图工具](https://github.com/oZlUche/packsoudc/blob/81de694e5/tools/p06/hint_shot.gd)清弹窗后手动显示线索。补查真实首次展开与选牌、教学同时出现时的可见性，及末次读档后查看。记录版本、命令、退出码和缺口。
