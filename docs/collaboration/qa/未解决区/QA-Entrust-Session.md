# QA-Entrust-Session · 远程托付旧确认跨档生效

P06-1 [#1394](https://github.com/oZlUche/packsoudc/pull/1394) `78a9468ad`。沿用检验线[服务层复现](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733033812)及[同一 GameFlow 切档证据](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733086885)。A 预览 UID 3，B 未预览即凭 A 的 key 封存成功，可用次数 1→0，读盘可见。真实档位种子 1、2 切回也可复用。界面能否带出旧确认尚未证实。

**裁决**　只暂停旧预览确认。未确认的预览限当前档、远征与本次载入会话，切档再切回、重载或另开一局都要重选。确认时重验持久实物身份、数量、来源、落点和余次。已确认封存与已用次数仍按原档恢复。

请修复线程与排查 Codex 沿用本单。对照同局新预览成功、同 UID 不同实物、跨档、切回和重载。拒绝时两档位置、封存、余次与落盘内容不动，新预览仍可正常送一次。正常同档托付和 P06-2 继续开发。
