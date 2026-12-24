## SIGN-01 牌子上和牌子旁边的字：木片、有人回的那句、两名角色在营地里说的话（55 对，初稿）
class_name RoadSignText
extends RefCounted

const TILES := {
	RoadSigns.CARE: {"zh": "小心", "en": "Careful"},
	RoadSigns.ONWARD: {"zh": "往前走", "en": "Keep going"},
	RoadSigns.FOOD: {"zh": "有吃的", "en": "Food here"},
	RoadSigns.DOUBT: {"zh": "别信他", "en": "Don't trust him"},
	RoadSigns.REST: {"zh": "歇一会儿", "en": "Rest a while"},
	RoadSigns.ME: {"zh": "我来过", "en": "I was here"},
	RoadSigns.THANKS: {"zh": "谢谢", "en": "Thanks"},
}
## 立着的时候有什么用（立牌子的窗里写）
const USES := {
	RoadSigns.CARE: {"zh": "看得见牌子周围 1 步的点是什么", "en": "Shows what is within 1 step of the sign"},
	RoadSigns.ONWARD: {"zh": "从这里出发的头一步不花行动钟", "en": "The first step from here costs no time"},
	RoadSigns.FOOD: {"zh": "走到这里回 %d 点体力", "en": "Restores %d Vitality on arrival"},
	RoadSigns.DOUBT: {"zh": "这一局头一家店，每样东西旁边写着收购价", "en": "The first shop this run shows its buying price on every item"},
	RoadSigns.REST: {"zh": "能把这一局留在别处地上的东西都搬到脚下，一次", "en": "Once, brings everything you left on the ground this run to your feet"},
	RoadSigns.ME: {"zh": "写着是谁，哪一天", "en": "Says who, and on what day"},
	RoadSigns.THANKS: {"zh": "下次有人在旁边回一句", "en": "Next time, someone writes back"},
}
## 有人在「谢谢」旁边回的那句
const REPLIES := {
	"andreus": {"zh": "不用谢。我也是跑着路过的。", "en": "Don't mention it. I was running past too."},
	"astrologer": {"zh": "星星说你会来，我就先回一句。", "en": "The stars said you would come, so I answered early."},
	"brutus": {"zh": "嗯。", "en": "Mm."},
	"collector": {"zh": "字写得不错，牌子我就不带走了。", "en": "Fine lettering. I will leave the sign where it is."},
	"gambler": {"zh": "我赌你会回来看这句。", "en": "I bet you'd come back to read this."},
	"gardener": {"zh": "牌子底下撒了几粒种子。", "en": "I dropped a few seeds under the sign."},
	"marcus": {"zh": "收到。继续前进。", "en": "Received. Carry on."},
	"mechanist": {"zh": "钉子松了，我替你拧紧了。", "en": "The nail was loose. I tightened it for you."},
	"merchant": {"zh": "客气。下次照顾我生意就行。", "en": "You're welcome. Buy something next time."},
	"scavenger": {"zh": "本来想拆了当柴，算了。", "en": "I was going to take it for firewood. Never mind."},
	"tamer": {"zh": "小家伙在柱子上蹭过了，它也说谢谢。", "en": "The little one rubbed against the post. It says thanks too."},
}
## 一对角色 → [前一个说的, 后一个说的]，次序同键
const TALKS := {
	"andreus+astrologer": [{"zh": "你看见牌子，就没算算我跑不跑得掉？", "en": "You saw the sign. Did you check whether I got away?"}, {"zh": "算了。星星说你跑得比它们快。", "en": "I did. The stars say you outrun them."}],
	"andreus+brutus": [{"zh": "那条路我是绕着走的。", "en": "I went around on that road."}, {"zh": "难怪。拦路的都留给我了。", "en": "That explains it. You left them all to me."}],
	"andreus+collector": [{"zh": "一块破木板，你也要估个价？", "en": "It's a plank. You put a price on it?"}, {"zh": "活着回来的人写的，总要贵一点。", "en": "Written by someone who came back alive. That adds a little."}],
	"andreus+gambler": [{"zh": "你押我回不来？", "en": "You bet I wouldn't come back?"}, {"zh": "押了。这回输得挺高兴。", "en": "I did. Never been happier to lose."}],
	"andreus+gardener": [{"zh": "牌子旁边怎么长草了？", "en": "Why is there grass by the sign?"}, {"zh": "是麦子。你下次跑慢点，别踩。", "en": "That's wheat. Run slower next time and mind your feet."}],
	"andreus+marcus": [{"zh": "军团的人也会绕路？", "en": "Legion men take detours too?"}, {"zh": "那叫迂回。字写得正一点，就更像了。", "en": "It's called flanking. Straighter letters would help the case."}],
	"andreus+mechanist": [{"zh": "我从你的机关边上溜过去了。", "en": "I slipped right past your contraption."}, {"zh": "我听见了。所以才没让它响。", "en": "I heard you. That's why it stayed quiet."}],
	"andreus+merchant": [{"zh": "看见牌子，还以为你在那儿收过路钱。", "en": "I saw a sign and thought you were charging a toll."}, {"zh": "好主意。下回给你打折。", "en": "Good idea. I'll give you a discount."}],
	"andreus+scavenger": [{"zh": "我丢在半路的东西，是你捡走的？", "en": "The things I dropped on the way. Was that you?"}, {"zh": "牌子我没动，别的不好说。", "en": "I left the sign alone. I can't speak for the rest."}],
	"andreus+tamer": [{"zh": "有什么东西跟了我一路。", "en": "Something followed me the whole way."}, {"zh": "它只是喜欢跑得快的人。", "en": "It just likes people who run fast."}],
	"astrologer+brutus": [{"zh": "昨夜有一颗星走得很慢，很稳。", "en": "One star moved slowly last night, and steadily."}, {"zh": "那是我。扛着东西呢。", "en": "That was me. I was carrying things."}],
	"astrologer+collector": [{"zh": "同一块地方，我们看的不是一样东西。", "en": "The same place, and we saw different things."}, {"zh": "你看天，我看有没有落款。", "en": "You look at the sky. I look for a signature."}],
	"astrologer+gambler": [{"zh": "你来过的那天，星象不好。", "en": "The signs were poor the day you passed."}, {"zh": "所以赔率才好啊。", "en": "That's why the odds were good."}],
	"astrologer+gardener": [{"zh": "新月下种，你也记得？", "en": "Sow at the new moon. You remember too?"}, {"zh": "不记得。土说行，我就种。", "en": "No. When the soil says yes, I sow."}],
	"astrologer+marcus": [{"zh": "你走的是直线。", "en": "You walked in a straight line."}, {"zh": "命令上没写要看星星。", "en": "The orders said nothing about stars."}],
	"astrologer+mechanist": [{"zh": "天上的齿轮，和你匣子里的差不多。", "en": "The gears up there are much like those in your box."}, {"zh": "天上的不用上油，真叫人羡慕。", "en": "Those never need oil. I envy them."}],
	"astrologer+merchant": [{"zh": "我改过那颗星，你的货才没迟到。", "en": "I moved that star. That is why your goods were on time."}, {"zh": "那我得把它算进运费里。", "en": "Then I should put it on the bill."}],
	"astrologer+scavenger": [{"zh": "地上掉过一颗星，你看见没有？", "en": "A star fell somewhere there. Did you see it?"}, {"zh": "看见了。装不进袋子。", "en": "I did. It wouldn't fit in the sack."}],
	"astrologer+tamer": [{"zh": "它对着天叫了一整夜。", "en": "It howled at the sky all night."}, {"zh": "它说你把星星挪了位置。", "en": "It says you moved the stars around."}],
	"brutus+collector": [{"zh": "那块牌子，我没舍得劈。", "en": "I couldn't bring myself to split that sign."}, {"zh": "多谢。你手上那把斧子也别劈了，卖给我。", "en": "Thank you. Don't split that axe either. Sell it to me."}],
	"brutus+gambler": [{"zh": "扳手腕，赌一顿饭。", "en": "Arm wrestling. Loser buys dinner."}, {"zh": "我押你赢，饭还是你请。", "en": "I bet on you, and you still buy dinner."}],
	"brutus+gardener": [{"zh": "那边的地太硬。", "en": "The ground there is too hard."}, {"zh": "你踩的。", "en": "You walked on it."}],
	"brutus+marcus": [{"zh": "路上那几个，是你放倒的？", "en": "Those men on the road. Your work?"}, {"zh": "前面两个。后面的一看就是你。", "en": "The first two. The rest were plainly yours."}],
	"brutus+mechanist": [{"zh": "门卡住了，我推开的。", "en": "The door was stuck. I pushed it."}, {"zh": "那扇门是往里拉的。", "en": "That door opens inward."}],
	"brutus+merchant": [{"zh": "你的箱子我替你扛过那段坡。", "en": "I carried your crate up that slope."}, {"zh": "我记着呢。工钱换成肉行不行？", "en": "I haven't forgotten. Will you take your pay in meat?"}],
	"brutus+scavenger": [{"zh": "拿得动吗？", "en": "Can you carry all that?"}, {"zh": "拿不动。所以在那儿歇了一会儿。", "en": "No. That's why I rested there a while."}],
	"brutus+tamer": [{"zh": "它咬了我一口。", "en": "It bit me."}, {"zh": "它说硌牙，正生你的气。", "en": "It says you hurt its teeth. It's cross with you."}],
	"collector+gambler": [{"zh": "那块牌子，开个价吧。", "en": "That sign. Name your price."}, {"zh": "正面归你，反面归我。", "en": "Heads it's yours, tails it's mine."}],
	"collector+gardener": [{"zh": "你种在路边的，是哪一年的种？", "en": "What year is the seed you planted by the road?"}, {"zh": "今年的。明年再来，就是去年的了。", "en": "This year's. Come next year and it will be last year's."}],
	"collector+marcus": [{"zh": "你胸前那块牌子，比路上那块值钱。", "en": "The badge on your chest is worth more than the sign on the road."}, {"zh": "都不卖。", "en": "Neither is for sale."}],
	"collector+mechanist": [{"zh": "我柜子的锁，你动过？", "en": "Did you touch the lock on my case?"}, {"zh": "修过。原来那把，一根草就能捅开。", "en": "I fixed it. A blade of grass could open the old one."}],
	"collector+merchant": [{"zh": "同一件东西，你卖得比我便宜。", "en": "You sell the same piece for less than I do."}, {"zh": "因为我没给它编故事。", "en": "That's because I don't make up a story for it."}],
	"collector+scavenger": [{"zh": "你从那边背回来的，让我先看看。", "en": "Let me look first at whatever you hauled back."}, {"zh": "都是破烂。你看上哪件，哪件就不是了。", "en": "It's all junk. Whichever you like stops being junk."}],
	"collector+tamer": [{"zh": "它不会碰我的展柜吧？", "en": "It won't touch my display case, will it?"}, {"zh": "它只在里面睡过一觉。", "en": "It only slept in it once."}],
	"gambler+gardener": [{"zh": "我押你那棵先开花。", "en": "I've got money on yours blooming first."}, {"zh": "那是萝卜。", "en": "That's a radish."}],
	"gambler+marcus": [{"zh": "军团发饷那天，记得叫我。", "en": "Call me when the Legion pays out."}, {"zh": "上回叫过你。这回不叫了。", "en": "I called you last time. Not again."}],
	"gambler+mechanist": [{"zh": "你能做一枚两面都是正面的吗？", "en": "Can you make a coin with two heads?"}, {"zh": "能。你手上那枚就是我做的。", "en": "I can. I made the one in your hand."}],
	"gambler+merchant": [{"zh": "你的货能不能到，我开了个盘。", "en": "I opened a book on whether your goods arrive."}, {"zh": "给我留一注，押到。", "en": "Save me a stake. On arrival."}],
	"gambler+scavenger": [{"zh": "猜猜你下一回能翻出什么？", "en": "Guess what you'll dig up next?"}, {"zh": "你丢的骰子。已经三颗了。", "en": "The dice you keep losing. That's three now."}],
	"gambler+tamer": [{"zh": "我跟它玩了两把。", "en": "I played it a couple of hands."}, {"zh": "它赢了，你的帽子现在是它的窝。", "en": "It won. Your hat is its bed now."}],
	"gardener+marcus": [{"zh": "你从我的苗上走过去的。", "en": "You marched over my seedlings."}, {"zh": "回程绕开了。下次插个旗，好认。", "en": "I went around on the way back. Plant a flag next time."}],
	"gardener+mechanist": [{"zh": "能不能做个会浇水的？", "en": "Could you build something that waters plants?"}, {"zh": "做了。它现在只浇我。", "en": "I did. So far it only waters me."}],
	"gardener+merchant": [{"zh": "你车上掉下来的种子，都发芽了。", "en": "The seeds that fell off your cart have sprouted."}, {"zh": "那算我入股。", "en": "Count that as my investment."}],
	"gardener+scavenger": [{"zh": "烂叶子留给我，别的随你拿。", "en": "Leave me the rotten leaves. Take what you like of the rest."}, {"zh": "头一回有人跟我抢烂叶子。", "en": "Nobody ever fought me for rotten leaves before."}],
	"gardener+tamer": [{"zh": "有谁在我地里打了个滚。", "en": "Somebody rolled around in my field."}, {"zh": "它在帮你松土。", "en": "It was loosening the soil for you."}],
	"marcus+mechanist": [{"zh": "那块牌子立得很正。用尺子量的？", "en": "That sign stood very straight. Did someone use a ruler?"}, {"zh": "用的是你的盾。靠了一下。", "en": "Your shield. I leaned it there for a moment."}],
	"marcus+merchant": [{"zh": "过哨卡，箱子要打开。", "en": "Crates are opened at the checkpoint."}, {"zh": "打开可以，尝一口要付钱。", "en": "Open them, fine. Tasting costs money."}],
	"marcus+scavenger": [{"zh": "战场上的东西要上交。", "en": "Anything from the battlefield gets handed in."}, {"zh": "你们走了以后，那就不叫战场了。", "en": "Once you've left, it isn't a battlefield."}],
	"marcus+tamer": [{"zh": "它会站岗吗？", "en": "Can it stand guard?"}, {"zh": "会。就是谁给吃的，它就放谁过去。", "en": "It can. It lets through anyone with food."}],
	"mechanist+merchant": [{"zh": "你的车轮响，我在路上就听见了。", "en": "I could hear your wheel squeak from the road."}, {"zh": "那是故意的。省得我吆喝。", "en": "That's on purpose. It saves me shouting."}],
	"mechanist+scavenger": [{"zh": "少了一个齿轮，你见过没有？", "en": "I'm missing a gear. Have you seen it?"}, {"zh": "哪一个？我有半袋。", "en": "Which one? I have half a sack."}],
	"mechanist+tamer": [{"zh": "它把我的发条叼走了。", "en": "It ran off with my mainspring."}, {"zh": "它以为那是条虫子。明天还你。", "en": "It thought it was a worm. You'll have it back tomorrow."}],
	"merchant+scavenger": [{"zh": "别人丢的，你捡；你捡的，我收。", "en": "What others drop, you pick up. What you pick up, I buy."}, {"zh": "那你卖给谁？又是他们。", "en": "And who do you sell to? Them again."}],
	"merchant+tamer": [{"zh": "它对我的货箱很有兴趣。", "en": "It takes a great interest in my crates."}, {"zh": "是对腌肉那只。别的它不看。", "en": "Only the one with salted meat."}],
	"scavenger+tamer": [{"zh": "它捡东西比我还快。", "en": "It finds things faster than I do."}, {"zh": "可它从来不肯还。", "en": "It never gives them back, though."}],
}


static func tile(id: String) -> String:
	return UiText.pick(TILES[id])


static func use(id: String) -> String:
	var text := UiText.pick(USES[id])
	return text % RoadSigns.FOOD_VITALITY if id == RoadSigns.FOOD else text


## 从左到右念一遍
static func sentence(row: Dictionary) -> String:
	return " · ".join((row["tiles"] as Array).map(func(t: Array) -> String: return tile(String(t[0]))))


## 地图上那几个点的记号：{点号: 牌子上的话}
static func tags(run: RunState) -> Dictionary:
	var out := {}
	for u: Dictionary in RoadSigns.standing(run):
		out[int(u["node"])] = UiText.t("sign.tag") % sentence(u)
	return out


## 站到牌子跟前时，板下面写的几行
static func notes(row: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var used: Array = row["used"]
	for t: Array in row["tiles"]:
		match String(t[0]):
			RoadSigns.ME:
				out.append(UiText.t("sign.by") % [who(String(row["char"])), row["day"]])
			RoadSigns.THANKS:
				if REPLIES.has(row["reply"]):
					out.append(UiText.t("sign.reply") % [who(String(row["reply"])), UiText.pick(REPLIES[row["reply"]])])
	for id: String in row.get("now", []):
		match id:
			RoadSigns.FOOD:
				out.append(UiText.t("sign.ate") % RoadSigns.FOOD_VITALITY)
			RoadSigns.CARE:
				out.append(UiText.t("sign.shown"))
	if not used.has(RoadSigns.ONWARD) and has(row, RoadSigns.ONWARD):
		out.append(use(RoadSigns.ONWARD))
	if not used.has(RoadSigns.DOUBT) and has(row, RoadSigns.DOUBT):
		out.append(use(RoadSigns.DOUBT))
	return out


static func has(row: Dictionary, id: String) -> bool:
	return (row["tiles"] as Array).any(func(t: Array) -> bool: return t[0] == id)


static func who(id: String) -> String:
	var path := "res://data/characters/%s.tres" % id
	var c := load(path) as CharacterDef if id != "" and ResourceLoader.exists(path) else null
	return Names.of(c) if c != null else UiText.t("sign.someone")


## 营地里那两句：[[谁, 说什么], [谁, 说什么]]；没写过的一对 = 空
static func talk(pair: String) -> Array:
	var out: Array = []
	if TALKS.has(pair):
		var two := pair.split("+")
		for i in 2:
			out.append([who(two[i]), UiText.pick(TALKS[pair][i])])
	return out
