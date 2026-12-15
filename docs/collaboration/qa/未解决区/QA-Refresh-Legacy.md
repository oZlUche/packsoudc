# QA-Refresh-Legacy · 升级后已付待选不能换新

新增兼容回归，待修复。仅暂停旧开发档待选换新。[交接 #1375](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7729115138) · [实录](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/upgrade.txt)。与异常双件冲突不同，此处无需改档。

1. 在 4e677a130 用 test_p05_refresh._staff 建一件 flat、pct、edge 金杖，1000 金尘。第三位正常付 80 金、40 尘，得到 room 2。未选即退出。此时 key 完整，process_hold 是原格式整数 1。
2. 同一已付档分别在 4e677a130 和 7bc29086e 读盘，直接 choose_refresh(1,true) 再读。旧版换新并清待选。新版只允许留旧，仍是 edge 2，待选未清。另组新版重交完整报价成功后仍不能换新。均为 920 金、960 尘、操作号 1，未重扣。
3. [hold_matches](https://github.com/oZlUche/packsoudc/blob/7bc29086e/core/meta/affix_refresh.gd#L376-L382)直接排除非字典保护。请依据[身份裁决](../已复测/QA-Refresh-Pending.md)兼容原格式。独立核对原件保护、操作号、旧报价、锁位与快照，唯一确认时保留原候选两种选择，不按现价重算。证据冲突或不唯一时仅安全留旧。验收覆盖真实旧档跨版、变费率、结清重放与写失败。不得为通过兼容对照而放宽双件身份检查。

## 5e2d9d93c 定向复测 · 仅无完整报价的旧格式待裁决

[4e677a130 原档](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/direct-5e2d9d93c.txt)已恢复，换新后仍 920/960，待选清空。[更早的 a358653f7](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/no-key.txt)以同法自然付费后退出。只有一件，原始整数保护 1、操作号和快照匹配，未存 key。5e2d9d93c 的 key_matches 直接拒绝，留旧可结清，未重扣。[已请主会话裁决](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7729515176)该格式的独立证据是否足够。仅保留此范围，不能用宽松的 UID 匹配绕过身份检查。
