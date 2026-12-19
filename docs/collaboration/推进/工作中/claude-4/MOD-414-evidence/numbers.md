# MOD-414 说明文字数字检查的覆盖与定位

## 逐类样例（只在内存里造）

| 原文 | 切段 | 可见数 | 应查 | 原判 | 结论 |
| --- | --- | --- | --- | --- | --- |
| `减少 -0.5 秒` | body:减少 -0.5 秒 | number -0.5 | 是 | 是 | 一致 |
| `提高 25%` | body:提高 25% | number 25% | 是 | 是 | 一致 |
| `三秒一下` | body:三秒一下 | hanzi 三、hanzi 一 | 否 | 否 | 一致 |
| `{dmg} 点伤害` | param:{dmg} · body: 点伤害 | — | 否 | 否 | 一致 |
| `[color=#ff3300]红[/color]` | style:[color=#ff3300] · body:红 · style:[/color] | — | 否 | 否 | 一致 |
| `[font_size=24]大[/font_size]` | style:[font_size=24] · body:大 · style:[/font_size] | — | 否 | 否 | 一致 |
| `颜色 #ff3300 的字` | body:颜色 #ff3300 的字 | color #ff3300 | 是 | 是 | 一致 |
| `持续 [3 秒` | body:持续  · open:[3 秒 | number 3 | 是 | 是 | 一致 |
| `{dmg 点 2 次` | open:{dmg 点 2 次 | number 2 | 是 | 是 | 一致 |
| `[第 3 阶段] 开始` | bracket:[第 3 阶段] · body: 开始 | number 3 | 是 | 否 | 漏检 |
| `按 [key=slot_1]` | body:按  · bracket:[key=slot_1] | number 1 | 是 | 否 | 漏检 |
| `按 [key=rotate_cw]` | body:按  · key:[key=rotate_cw] | — | 否 | 否 | 一致 |
| `持续３秒` | body:持续３秒 | fullwidth ３ | 是 | 否 | 漏检 |
| `[开战时] 加速` | bracket:[开战时] · body: 加速 | — | 否 | 否 | 一致 |

## 结构缺口（路径对照）

| 数据 | 原命中 | 独立应查 | 漏检 | 误报 | 路径反查失败 | 其他可见 |
| --- | --- | --- | --- | --- | --- | --- |
| `{"options":[{"label":"走 2 步"},{"labels":{"en":"Walk 3","zh":"走 3 步"},"result":{"text":"得 {gold} 金"}},{"sub":[{"description":"等 5 秒"}]}]}` | `options[0].label`<br>`options[1].labels.zh`<br>`options[1].labels.en`<br>`options[2].sub[0].description` | `options[0].label`<br>`options[1].labels.zh`<br>`options[1].labels.en`<br>`options[2].sub[0].description` | — | — | — | — |
| `{"text":{"en":"3 s","zh":"3 秒"}}` | — | `text.zh`<br>`text.en` | `text.zh`<br>`text.en` | — | — | — |
| `{"descriptions":"持续 4 秒"}` | — | `descriptions` | `descriptions` | — | — | — |
| `{"texts":{"zh":["第 1 句","第二句"]}}` | — | `texts.zh[0]` | `texts.zh[0]` | — | — | — |
| `{"text":["第 1 句"]}` | — | `text[0]` | `text[0]` | — | — | — |
| `{"a.b":{"note":"2 次"}}` | `a.b.note` | `a.b.note` | — | — | `a.b.note` | — |
| `{"x":{"a":{"b":{"note":"7"}}},"x.a":{"b":{"note":"8"}}}` | `x.a.b.note`<br>`x.a.b.note` | `x.a.b.note`<br>`x.a.b.note` | — | — | `x.a.b.note` | — |
| `{"lines":["说 4 句"],"name":"第 2 号","title":"3 层"}` | — | — | — | — | — | `name`<br>`title`<br>`lines[0]` |
| `{"id":"ev_3","next":"n2","value":12}` | — | — | — | — | — | — |

## 正式作者内容

作者 JSON 1234 份，说明串 3061 段；原 `TextLint.scan_all` 0 条；独立与原不一致或有其他可见数字的 0 份。
