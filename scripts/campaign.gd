extends RefCounted
## Persistent milestones for the lease and the residents' original documents.
const RENT := 300
const DUE := 25
const PLACES := ["河岸", "矿洞", "村口"]
const WITNESSES := ["阿禾的田渠底片", "小林的采访录音", "梅姨的账簿夹页"]
const ERRANDS := [
	{"title":"找回老田界","key":"wood","count":3,"relic":"刻痕界桩","note":"那年我亲手刻的三道印子还在。你捎三段木材来，咱把歪掉的田界扶正，旧桩头留作见证。","result":"王伯把刻痕朝上放好。三道印子圈住的是公田，跟买地人画的红线隔了一整条田埂。","card":"valuation_sheet"},
	{"title":"抄下工棚的夜话","key":"ore","count":2,"relic":"采访录音带","note":"先核时间，再核人名。带两块矿样来，工头才肯辨认是哪班工人下的井。我会把原声留给你。","result":"小林按下倒带键。录音里，三个不同的声音报出了同一个欠薪日期。","card":"wage_note"},
	{"title":"等一轮清水","key":"fish","count":2,"relic":"田渠底片","note":"清水里长大的鱼，鳃是红的。给我瞧两条你钓的鱼吧，我陪你去认认那条发白的水渠。","result":"阿禾把沾着泥的底片举到窗前。排水口的编号在晨光里清清楚楚。","card":"discharge_photo"},
	{"title":"对一笔旧粮账","key":"5","count":2,"relic":"粮账夹页","note":"两把新麦作个秤样。秤杆抬这么高，账本却记那么轻，这笔账我得跟你算明白。","result":"梅姨翻开泛黄的账簿。两笔相同面积的田，收购价差了整整一倍。","card":"valuation_sheet"}
]

static func initial() -> Dictionary:
	return {"rent_paid":false,"expelled":false,"channel":-1,"errands":[]}

static func valid(value: Variant) -> bool:
	if not value is Dictionary or not value.get("rent_paid") is bool or not value.get("expelled") is bool:
		return false
	var channel: Variant = value.get("channel")
	if not (channel is int or channel is float) or channel != int(channel) or int(channel) not in [-1,0,1,2]:
		return false
	if value.expelled != (channel >= 0) or (value.expelled and not value.rent_paid):
		return false
	if not value.get("errands") is Array: return false
	var seen := {}
	for i: Variant in value.errands:
		if not (i is int or i is float) or i != int(i) or int(i) not in [0,1,2,3] or seen.has(int(i)): return false
		seen[int(i)] = true
	return true

static func summary(s: RefCounted) -> String:
	if s.outcome == "bad_rent": return "租约到期 · 未能付清租金"
	if s.campaign.expelled: return "村庄已自由 · 建筑商人开放公共工程"
	if s.campaign.rent_paid: return "租金已付 · 已查明 %d / 3 条线索路线" % s.village.chains.size()
	return "第 %d 天收租 · %d / %d 金币" % [DUE, mini(s.gold,RENT), RENT]

static func settle(s: RefCounted) -> bool:
	if s.campaign.rent_paid or s.day < DUE: return true
	if s.gold < RENT:
		s.outcome = "bad_rent"
		return false
	s.gold -= RENT
	s.campaign.rent_paid = true
	return true

static func ready(s: RefCounted) -> bool:
	if not s.outcome.is_empty() or not s.campaign.rent_paid or s.campaign.expelled: return false
	for chain: Dictionary in s.Village.CHAINS:
		if not s.village.chains.has(chain.id): return false
	return true

static func complete(s: RefCounted, index: int) -> bool:
	if not s.outcome.is_empty() or index < 0 or index >= ERRANDS.size(): return false
	var task: Dictionary = ERRANDS[index]
	if s.campaign.errands.has(index): return s._deny("这件委托已经完成。")
	if s.inventory[task.key] < task.count: return s._deny("请带来%s ×%d。" % [s.item_name(task.key),task.count])
	s._checkpoint(task.title)
	s.inventory[task.key] -= task.count
	s.campaign.errands.append(index)
	s.Village._bond(s,s.Village.PEOPLE[index].id,4)
	s.Village.add_card(s,task.card)
	s.Village.mail(s,s.Village.PEOPLE[index].name,task.relic,task.result,"evidence")
	return s._done("取得%s，已归入线索册。" % task.relic)
