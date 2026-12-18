# MOD-238 元素印并存：反应选择与消耗

每行：对手身上先挂旧印，再由我方原 ApplyStatus 施加新印。预测按原判据只读算，实际取这次施加发出的事件（反应 N、反应扣层、最后一笔加层）。

| 情形 | 施加 | 之前（按元素） | 取哪种旧印 | 依据 | 逐个扣层（预测） | 实际反应 | 余量（预测 / 实加） | 之后 |
|---|---|---|---|---|---|---|---|---|
| 同元素 | scorch 3 | fire 2 | — | stack | — | — | 3 / 实加 3 | fire 5 |
| 来量高于旧印 | scorch 3 | ice 2 | ice | only | chill 计 2 实扣 2 | fire_ice N 2 | 1 / 实加 1 | fire 1 |
| 来量低于旧印 | scorch 2 | ice 5 | ice | only | chill 计 2 实扣 2 | fire_ice N 2 | 0 / 实加 0 | ice 3 |
| 异元素并列 | poison 2 | ice 3、lightning 3 | ice | tie_elements_order | chill 计 2 实扣 2 | ice_poison N 2 | 0 / 实加 0 | ice 1、lightning 3、poison 2 |
| 并列且余量大 | poison 5 | ice 1、lightning 1 | ice | tie_elements_order | chill 计 1 实扣 1 | ice_poison N 1 | 4 / 实加 4 | lightning 1、poison 5 |
| 层数多者优先 | scorch 2 | ice 1、lightning 4 | lightning | most | numb 计 2 实扣 2 | fire_lightning N 2 | 0 / 实加 0 | ice 1、lightning 2 |
| 带保底 | scorch 5 | poison 5 | poison | only | poison 计 5 实扣 2 | fire_poison N 5 | 0 / 实加 0 | poison 3、fire 2 |

## 交换两件施印先后（固定对手，开战各施一次）

| 先后 | 反应 | 旧印 / 新印 | N | 反应扣层 |
|---|---|---|---|---|
| 先 scorch 3 后 chill 2 | fire_ice | fire / ice | 2 | scorch -2 剩 1 |
| 先 chill 2 后 scorch 3 | fire_ice | ice / fire | 2 | chill -2 剩 0 |

每行只反应一次：余量（n − N）照常叠，「之后」里多出的同种印来自反应效果（凝毒补保底中毒、爆燃叠灼伤）；不再和留下的另一种印反应（并列且余量大那行麻痹 1 留着）。带保底那行 N 按 5 算、实扣 2。
