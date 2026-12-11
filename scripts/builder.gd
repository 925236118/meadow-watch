extends RefCounted
## The purchase ledger lives inside village so the day's undo snapshots include it.
const SITES := {
	"home":"田园小屋", "coop":"鸡舍", "pond":"河岸", "mine":"矿洞", "forest":"木材林",
	"shop":"杂货铺", "post":"村庄邮局", "board":"公告栏", "tavern":"酒馆", "village":"全村建设"
}
# Each row gives a stable id, display name, fixed contract price, daily output and quantity.
const WORKS := {
	"home":[["pantry","香草菜圃",160,"0",1],["press","果酱外卖窗",230,"gold",12],["oven","蓄热面包炉",360,"meal",1]],
	"coop":[["nest","暖巢",160,"egg",1],["feedbed","饲料麦田",230,"5",1],["coopstand","鸡舍货亭",360,"gold",18]],
	"pond":[["trap","竹编鱼笼",160,"fish",1],["reeds","河苇手作棚",230,"gold",12],["hatchery","育鱼湾",360,"fish",2]],
	"mine":[["cart","运矿轨车",160,"ore",1],["timbers","枕木工棚",230,"wood",2],["kiln","矿石焙炉",360,"gold",18]],
	"forest":[["saw","木匠锯台",160,"wood",2],["weave","柳编棚",230,"gold",12],["millwork","木料堆场",360,"wood",4]],
	"shop":[["seedbin","散种货柜",160,"seeds",1],["stall","集市摊位",230,"gold",12],["wholesale","粮食批发行",360,"5",2]],
	"post":[["parcel","种子邮包柜",160,"seeds",1],["route","邮车驿站",230,"gold",12],["crate","木箱回收处",360,"wood",4]],
	"board":[["swap","种子交换箱",160,"seeds",1],["notices","委托发布栏",230,"gold",12],["fair","公社集市架",360,"gold",18]],
	"tavern":[["cellar","麦芽地窖",160,"5",1],["table","窗边客座",230,"gold",12],["stove","旅人灶台",360,"meal",1]],
	"village":[["garden","野花步道",1200,"",0],["lanterns","全村灯会",2400,"",0],
		["glasshouse","玻璃育苗房",650,"seeds",3],["mill","共享磨坊",950,"gold",45],["monument","麦穗钟楼",12000,"",0]]
}
const DECOR := [["flowers","花木匠作",700,"",0],["lamps","琥珀庭灯",1100,"",0]]
const DESCRIPTIONS := {
	"flowers":"在这里安置盛开的花箱。", "lamps":"给这里装上暖色庭灯。",
	"garden":"在村中小径旁种下连绵花带。", "lanterns":"沿村道挂起节日灯串。",
	"monument":"竖起麦穗钟楼，完成村庄建设的毕业纪念。"
}

static func plans(site: String) -> Array:
	if not WORKS.has(site): return []
	return WORKS[site] if site=="village" else WORKS[site]+DECOR

static func has_work(s: RefCounted, site: String, work: String) -> bool:
	return s.village.get("construction",[]).has(site+"/"+work)

static func description(s: RefCounted, plan: Array) -> String:
	if DESCRIPTIONS.has(plan[0]): return DESCRIPTIONS[plan[0]]
	var item: String
	match plan[3]:
		"seeds": item="当季种子"
		"gold": item="金币"
		_: item=s.item_name(plan[3])
	return "每天清晨收到%s ×%d。"%[item,plan[4]]

static func locked_reason(s: RefCounted, site: String, work: String) -> String:
	if site!="village": return ""
	if work in ["glasshouse","mill","monument"] and not s.campaign.expelled:
		return "驱逐黎明工业后开放"
	if work=="monument":
		for required: String in ["garden","lanterns","glasshouse","mill"]:
			if not has_work(s,"village",required): return "先完成其余四项全村建设"
	return ""

static func purchase(s: RefCounted, site: String, work: String) -> bool:
	if not s.outcome.is_empty(): return false
	for plan: Array in plans(site):
		if plan[0]!=work: continue
		if has_work(s,site,work): return s._deny("这里已经建好了。")
		var lock: String=locked_reason(s,site,work)
		if not lock.is_empty(): return s._deny(lock)
		var price: int=plan[2]
		if s.gold<price: return s._deny("还差 %d 金币，攒够后再来签约。"%(price-s.gold))
		s._checkpoint("建造"+str(plan[1]))
		s.gold-=price
		if not s.village.has("construction"): s.village["construction"]=[]
		s.village.construction.append(site+"/"+work)
		if site=="village" and work=="monument":
			s.story.emit("麦穗钟声","最后一束麦穗嵌入钟面，村里的人们在花径尽头聚齐。钟声传过水面，也传进你第一天租下的农舍。\n\n村庄建设毕业。明天，你仍然可以照常下田。")
		return s._done("%s · %s已竣工。"%[SITES[site],plan[1]])
	return false

static func produce(s: RefCounted) -> void:
	if s.village.get("construction",[]).is_empty(): return
	for site: String in WORKS:
		for plan: Array in WORKS[site]:
			if plan[4]==0 or not has_work(s,site,plan[0]): continue
			match plan[3]:
				"gold": s.gold+=int(plan[4])
				"seeds": s.seeds[(s.day-1)%s.CROPS.size()]+=int(plan[4])
				_: s.inventory[plan[3]]+=int(plan[4])

static func valid(value: Variant) -> bool:
	if not value is Array or value.size()>50: return false
	var seen := {}
	for key: Variant in value:
		if not key is String or seen.has(key): return false
		var parts: PackedStringArray=key.split("/")
		if parts.size()!=2: return false
		var recognized:=false
		for plan: Array in plans(parts[0]):
			if plan[0]==parts[1]:
				recognized=true
				break
		if not recognized: return false
		seen[key]=true
	return true
