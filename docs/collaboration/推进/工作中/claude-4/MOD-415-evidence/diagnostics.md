# MOD-415 多份内容导入错误的归属与阻断

## 逐份（新上下文，每份一张报告再合并）

| 来源 | 种类 | ok | 实得资源 | 错误 | 警告 |
| --- | --- | --- | --- | --- | --- |
| `a/ok.json` | buffs | 是 | BuffDef | 0 | 0 |
| `a/warn.json` | buffs | 是 | BuffDef | 0 | 1 |
| `a/deep.json` | buffs | 否 | BuffDef | 1 | 0 |
| `a/notype.json` | buffs | 否 | BuffDef | 1 | 0 |
| `a/badtype.json` | buffs | 否 | BuffDef | 1 | 0 |
| `a/kind.json` | mod415_kind | 否 | （空） | 1 | 0 |
| `b/ok.json` | buffs | 是 | BuffDef | 0 | 0 |
| `c/noid.json` | buffs | 否 | BuffDef | 1 | 0 |
| `d/[b]br.json` | buffs | 否 | BuffDef | 1 | 0 |

整批 ok 否；6 条错误，1 条警告；有资源 8 份、干净 3 份；摘要一致 是

## 每条诊断的定位

| 来源 | 严重度 | 路径 | 回原字段 | 纯文本含来源+路径 | 富文本可见字含路径 | 富文本含来源 | 富文本可见字 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `a/deep.json` | error | `rules[0].effects[0].zzz` | 是 | 是 | 是 | 否 | ✗ rules[0].effects[0].zzz：未知字段（可用：target |
| `a/notype.json` | error | `rules[0].trigger` | 是 | 是 | 是 | 否 | ✗ rules[0].trigger：Trigger 必须写明 type |
| `a/badtype.json` | error | `rules[0].cadence` | 是 | 是 | 是 | 否 | ✗ rules[0].cadence：认不得的 type 'mod415_nop |
| `a/kind.json` | error | `` | 是 | 是 | 否 | 否 | ✗ ：不认识的内容种类 'mod415_kind'（登记在 ContentPat |
| `c/noid.json` | error | `id` | 否 | 是 | 是 | 否 | ✗ id：增益必须有 id |
| `d/[b]br.json` | error | `x[b]y` | 否 | 是 | 否 | 否 | ✗ xy：未知字段（可用：id, display_name, display_n |
| `a/warn.json` | warning | `blurb` | 是 | 是 | 是 | 否 | ! blurb：「mod415_warn」勾了有专属解说但解说是空的（句子里只会 |

## 串批与同 ID

| 情形 | 引用份 ok | 整批 ok | 诊断 |
| --- | --- | --- | --- |
| 同批：失败份在前，引用它的在后 | 是 | 否 | 1 条错误，0 条警告 |
| 新上下文单跑引用份 | 否 | 否 | 1 条错误，0 条警告 |
| 沿用上一批上下文单跑引用份 | 是 | 是 | 0 条错误，0 条警告 |
| 同 ID 两个来源 | — | 是 | 0 条错误，0 条警告 |

不落盘：资源目录 + 用户目录 不变（前 2496 个文件 / 3173922 字节）
