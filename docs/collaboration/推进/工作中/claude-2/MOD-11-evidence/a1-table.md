## real rules, no dev

| key | rule | rule source | dev | final | why |
|---|---|---|---|---|---|
| workshop.refresh | true | affix_rules.process_open.refresh | - | true |  |
| workshop.fill | true | affix_rules.process_open.fill | - | true |  |
| workshop.transfer | true | affix_rules.process_open.transfer | - | true |  |
| workshop.first_lock | true | (no rule: original always allows) | - | true |  |
| workshop.tier.0 | true | craft_rules.tiers.0.on | - | true |  |
| workshop.tier.1 | true | craft_rules.tiers.1.on | - | true |  |
| workshop.tier.2 | true | craft_rules.tiers.2.on | - | true |  |
| workshop.tier.3 | true | craft_rules.tiers.3.on | - | true |  |
| workshop.tier.4 | true | craft_rules.tiers.4.on | - | true |  |

## dev: refresh off

| key | rule | rule source | dev | final | why |
|---|---|---|---|---|---|
| workshop.refresh | true | affix_rules.process_open.refresh | false | false | dev_off |
| workshop.fill | true | affix_rules.process_open.fill | - | true |  |
| workshop.transfer | true | affix_rules.process_open.transfer | - | true |  |
| workshop.first_lock | true | (no rule: original always allows) | - | true |  |
| workshop.tier.0 | true | craft_rules.tiers.0.on | - | true |  |
| workshop.tier.1 | true | craft_rules.tiers.1.on | - | true |  |
| workshop.tier.2 | true | craft_rules.tiers.2.on | - | true |  |
| workshop.tier.3 | true | craft_rules.tiers.3.on | - | true |  |
| workshop.tier.4 | true | craft_rules.tiers.4.on | - | true |  |

## dev: first lock off

| key | rule | rule source | dev | final | why |
|---|---|---|---|---|---|
| workshop.refresh | true | affix_rules.process_open.refresh | - | true |  |
| workshop.fill | true | affix_rules.process_open.fill | - | true |  |
| workshop.transfer | true | affix_rules.process_open.transfer | - | true |  |
| workshop.first_lock | true | (no rule: original always allows) | false | false | dev_off |
| workshop.tier.0 | true | craft_rules.tiers.0.on | - | true |  |
| workshop.tier.1 | true | craft_rules.tiers.1.on | - | true |  |
| workshop.tier.2 | true | craft_rules.tiers.2.on | - | true |  |
| workshop.tier.3 | true | craft_rules.tiers.3.on | - | true |  |
| workshop.tier.4 | true | craft_rules.tiers.4.on | - | true |  |

## dev: tier 4 off + fill on

| key | rule | rule source | dev | final | why |
|---|---|---|---|---|---|
| workshop.refresh | true | affix_rules.process_open.refresh | - | true |  |
| workshop.fill | true | affix_rules.process_open.fill | true | true |  |
| workshop.transfer | true | affix_rules.process_open.transfer | - | true |  |
| workshop.first_lock | true | (no rule: original always allows) | - | true |  |
| workshop.tier.0 | true | craft_rules.tiers.0.on | - | true |  |
| workshop.tier.1 | true | craft_rules.tiers.1.on | - | true |  |
| workshop.tier.2 | true | craft_rules.tiers.2.on | - | true |  |
| workshop.tier.3 | true | craft_rules.tiers.3.on | - | true |  |
| workshop.tier.4 | true | craft_rules.tiers.4.on | false | false | dev_off |

## entries (for MOD-13)

| entry | key | have | missing |
|---|---|---|---|
| refresh.quote | workshop.refresh | AffixRefresh.plan (process_open) | first lock: workshop.first_lock has no check in plan/submit |
| refresh.submit | workshop.refresh | AffixRefresh.submit -> plan (closed / quote mismatch / foreign session) | first lock (same as quote) |
| refresh.settle |  | AffixRefresh.choose (works while closed) |  |
| fill.quote | workshop.fill | AffixFill.plan (process_open) |  |
| fill.submit | workshop.fill | AffixFill.submit -> plan |  |
| transfer.quote | workshop.transfer | AffixTransfer.plan (process_open) |  |
| transfer.submit | workshop.transfer | AffixTransfer.submit -> plan |  |
| craft.standard | workshop.tier.N | StandardCraft.why_closed / plan / craft (tiers.N.on) |  |
| craft.smithy |  | Smithy.forge (not tiered; never closed by these keys) |  |
| dev override | * |  | host reader for dev overrides (rule layer takes them as input only) |
| ui: smithy refresh / fill / transfer tabs | * | process_open read by panels via plan why | first-lock reason text in the smithy refresh box (ui) |
