extends RefCounted

const Campaign = preload("res://scripts/campaign.gd")

static func journal(game: Control) -> void:
	var s: RefCounted = game.state
	game.modal_title.text = "村庄线索册"
	game._label(Campaign.summary(s),Rect2(0,0,805,36),game.modal_body,21)
	for i: int in range(s.Village.CHAINS.size()):
		var route: Dictionary = s.Village.CHAINS[i]
		var y := 48 + i*98
		var names: Array[String] = []
		for card: String in route.cards:
			names.append(("已获 " if s.village.cards.has(card) else "待寻 ")+s.Village.CARDS[card])
		game._label(route.name,Rect2(0,y,510,33),game.modal_body,21)
		game._label("  ·  ".join(names),Rect2(0,y+35,535,31),game.modal_body,16)
		game._button("翻阅路线  →" if not s.village.chains.has(route.id) else "已查明  ✓",Rect2(572,y+7,225,56),show_route.bind(game,i),game.modal_body)
	game._button("赠礼换线索",Rect2(0,354,235,53),func() -> void: game._menu("gifts"),game.modal_body)
	game._button("我的调查记录",Rect2(251,354,235,53),archive.bind(game),game.modal_body)
	var button: Button = game._button("召集村民公开证据" if not s.campaign.expelled else "已驱逐收购团",Rect2(502,354,295,53),assembly.bind(game),game.modal_body)
	button.disabled = not Campaign.ready(s)
	game._label("付清租金并查明三条路线，即可召集村民。调查没有截止日期。",Rect2(0,422,800,50),game.modal_body,17)

static func page(game: Control, title: String, menu: String) -> void:
	game._clear_modal()
	game.shade.show()
	game.village_map.paused = true
	game.current_menu = menu
	game.modal_title.text = title

static func archive(game: Control) -> void:
	page(game,"田野手记","investigate")
	var scroll := ScrollContainer.new()
	game.modal_body.add_child(scroll)
	scroll.size = Vector2(802,379)
	var list := VBoxContainer.new()
	scroll.add_child(list)
	var entries: Array = game.state.archive.duplicate()
	entries.reverse()
	if entries.is_empty(): entries.append("手记第一页还空着。到河岸、矿洞或村口走一趟吧。")
	for entry: String in entries:
		var label := Label.new()
		list.add_child(label)
		label.custom_minimum_size.x = 765
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = entry
	game._button("返回线索册",Rect2(0,402,797,52),func() -> void: game._menu("investigate"),game.modal_body)

static func show_route(game: Control, i: int) -> void:
	var s: RefCounted = game.state
	var route: Dictionary = s.Village.CHAINS[i]
	page(game,route.name,"investigate")
	var source: String = ["找阿禾，把两条鲜鱼送到她的小屋。","找小林，带两块矿石核对工棚里的录音。","给梅姨带两把小麦核账，或帮王伯修好田界。"][i]
	game._label("现场记录   /   "+Campaign.PLACES[i],Rect2(0,0,785,40),game.modal_body,24)
	game._label(s.Village.CARDS[route.cards[0]]+("   ·   已归档" if s.village.cards.has(route.cards[0]) else "   ·   待调查"),Rect2(0,46,535,47),game.modal_body,19)
	var field: Button = game._button("前往"+Campaign.PLACES[i]+"调查 · 4 AP",Rect2(537,44,260,49),game._investigate.bind(i),game.modal_body)
	field.disabled = s.investigated.has(i) or s.ap < s.cost("investigate") or not s.outcome.is_empty()
	game._label("人证与物证   /   "+Campaign.WITNESSES[i],Rect2(0,118,794,42),game.modal_body,22)
	game._wrapped(source+"\n"+s.Village.CARDS[route.cards[1]]+("   ·   已归档" if s.village.cards.has(route.cards[1]) else "   ·   待取得"),Rect2(0,175,797,84),game.modal_body,19)
	var linked: bool = s.village.chains.has(route.id)
	game._wrapped(route.text if linked else "两件原始材料齐备后，可以对照日期、署名和地名，写下结论。",Rect2(0,272,794,69),game.modal_body,19)
	game._button("返回线索册",Rect2(0,382,365,56),func() -> void: game._menu("investigate"),game.modal_body)
	var link: Button = game._button("已写入结论" if linked else "比对材料 · 写下结论",Rect2(390,382,407,56),func() -> void:
		if s.Village.connect_chain(s,i):
			game._sound()
			game._autosave()
			show_route(game,i),game.modal_body)
	link.disabled = linked or not s.village.cards.has(route.cards[0]) or not s.village.cards.has(route.cards[1]) or not s.outcome.is_empty()

static func assembly(game: Control) -> void:
	page(game,"村口的公开听证","expose")
	game._wrapped("三组原件铺在长桌上。该由谁把村民的共同决定带出去？",Rect2(0,0,800,91),game.modal_body,22)
	var choices := ["请小林刊出原件与采访","请监管员当众核验文书","全村联署，撤销收购协议"]
	for i: int in range(choices.size()):
		game._button(choices[i],Rect2(0,120+i*78,797,57),game._expose.bind(i),game.modal_body)
	game._button("返回线索册",Rect2(0,388,797,52),func() -> void: game._menu("investigate"),game.modal_body)

static func errand(game: Control, index: int) -> void:
	var s: RefCounted = game.state
	var task: Dictionary = Campaign.ERRANDS[index]
	var finished: bool = s.campaign.errands.has(index)
	page(game,task.title,"neighbor")
	game._label(s.Village.PEOPLE[index].name,Rect2(0,0,795,48),game.modal_body,24)
	game._wrapped(task.result if finished else task.note,Rect2(0,74,795,125),game.modal_body,22)
	game._label("任务物品   "+task.relic,Rect2(0,216,795,49),game.modal_body,21)
	game._label("带来 %s ×%d   /   持有 %d"%[s.item_name(task.key),task.count,s.inventory[task.key]],Rect2(0,277,795,45),game.modal_body,18)
	game._button("返回对话",Rect2(0,378,350,57),func() -> void: game._open_person(index),game.modal_body)
	var hand_in: Button = game._button("已归入线索册" if finished else "交付物资 · 收下物证",Rect2(375,378,422,57),func() -> void:
		if Campaign.complete(s,index):
			game._sound()
			game._autosave()
			errand(game,index),game.modal_body)
	hand_in.disabled = finished or s.inventory[task.key]<task.count or not s.outcome.is_empty()
