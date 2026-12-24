extends Node
## GameState — Autoload qui gère l'état global du jeu
## Contient le deck, les stats du joueur, la progression, etc.

signal state_changed

# Stats du joueur
var hp: int = 50
var max_hp: int = 50
var gold: int = 20

# Deck du joueur
var deck: Array = []

# Progression
var level: int = 1
var stage: int = 0

# État du combat courant
var foe: Dictionary = {}
var hand: Array = []
var draw_pile: Array = []
var discard_pile: Array = []
var energy: int = 3
var shield: int = 0
var turn: int = 1
var sign: String = "r"  # Posture du monstre (r/p/s)
var current_monster_card: Dictionary = {}
var first_attack_done: bool = false
var last_played_type: String = ""

# Mode courant
var mode: String = "start"  # start, map, fight, event, shop, loot, reward, victory, defeat

# Log de combat
var log_entries: Array = []

# Map du donjon
var map_nodes: Array = []

# Événement courant
var current_event: Dictionary = {}
var shop_items: Array = []
var loot_options: Array = []

# Récompenses en attente
var pending_reward: bool = false


func _ready() -> void:
	start_new_game()


func start_new_game() -> void:
	hp = 50
	max_hp = 50
	gold = 20
	deck = GameData.BASE_CARDS.duplicate(true)
	level = 1
	stage = 0
	mode = "map"
	log_entries.clear()
	map_nodes = generate_dungeon_map()
	state_changed.emit()


func generate_dungeon_map() -> Array:
	var rows: Array = []
	for lvl in range(5, 0, -1):
		var row_nodes: Array = []
		var node_count: int = 1 if lvl == 5 else (2 if lvl == 1 else 2 + randi() % 2)
		for i in node_count:
			var node_type: String = "fight"
			if lvl == 5:
				node_type = "boss"
			elif lvl == 4 and i == 0:
				node_type = "elite"
			else:
				var types: Array = ["fight", "fight", "event", "shop", "fountain"]
				node_type = types[randi() % types.size()]
			row_nodes.append({"type": node_type, "visited": false, "available": false})
		rows.append({"level": lvl, "nodes": row_nodes})
	# Premier niveau disponible
	if rows.size() > 0:
		for n in rows[rows.size() - 1]["nodes"]:
			n["available"] = true
	return rows


func add_log(msg: String, type: String = "net") -> void:
	log_entries.append({"msg": msg, "type": type})
	if log_entries.size() > 15:
		log_entries.pop_front()
	state_changed.emit()


func shuffle_array(arr: Array) -> Array:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = randi() % (i + 1)
		var temp = arr[i]
		arr[i] = arr[j]
		arr[j] = temp
	return arr


func get_advantage(card_type: String) -> String:
	if GameData.BEATS[card_type] == sign:
		return "win"
	if GameData.BEATS[sign] == card_type:
		return "lose"
	return "net"


func draw_cards(n: int) -> void:
	for i in n:
		if draw_pile.is_empty():
			draw_pile = shuffle_array(discard_pile.duplicate())
			discard_pile.clear()
		if not draw_pile.is_empty():
			hand.append(draw_pile.pop_back())


func select_map_node(row_idx: int, node_idx: int) -> void:
	var row: Dictionary = map_nodes[row_idx]
	var node: Dictionary = row["nodes"][node_idx]
	if not node["available"]:
		return
	node["visited"] = true
	node["available"] = false
	match node["type"]:
		"fight", "elite", "boss":
			start_fight(node["type"] != "fight")
		"event":
			start_event()
		"fountain":
			use_fountain()
		"shop":
			start_shop()
	state_changed.emit()


func progress_map() -> void:
	for row in map_nodes:
		for n in row["nodes"]:
			n["available"] = false
	for i in range(map_nodes.size() - 1, -1, -1):
		var row: Dictionary = map_nodes[i]
		var has_unvisited: bool = false
		for n in row["nodes"]:
			if not n["visited"]:
				has_unvisited = true
				break
		if has_unvisited:
			for n in row["nodes"]:
				if not n["visited"]:
					n["available"] = true
			break


func use_fountain() -> void:
	var heal: int = mini(18, max_hp - hp)
	hp += heal
	add_log("+%d PV" % heal, "win")
	progress_map()
	mode = "map"
	state_changed.emit()


func start_event() -> void:
	current_event = GameData.EVENTS[randi() % GameData.EVENTS.size()]
	mode = "event"
	state_changed.emit()


func choose_event_option(idx: int) -> void:
	var opt: Dictionary = current_event["options"][idx]
	match opt["action"]:
		"sacrifice":
			hp -= 8
			pending_reward = true
		"chest":
			if randi() % 2 == 0:
				gold += 40
				add_log("+40 or !", "win")
			else:
				hp -= 10
				add_log("Piège ! −10 PV", "lose")
		"drink":
			if randi() % 2 == 0:
				hp = mini(max_hp, hp + 15)
				add_log("+15 PV !", "win")
			else:
				hp -= 5
				add_log("−5 PV...", "lose")
		"filiale":
			gold += 10
			add_log("+10 or !", "win")
	if pending_reward:
		loot_options = shuffle_array(GameData.LOOT.duplicate()).slice(0, 3)
		mode = "loot"
		pending_reward = false
	else:
		progress_map()
		mode = "map"
	state_changed.emit()


func start_shop() -> void:
	shop_items = []
	var shuffled: Array = shuffle_array(GameData.LOOT.duplicate())
	for i in 3:
		var item: Dictionary = shuffled[i].duplicate()
		item["price"] = 35
		shop_items.append(item)
	mode = "shop"
	state_changed.emit()


func buy_item(idx: int) -> void:
	if idx >= shop_items.size():
		return
	var item: Dictionary = shop_items[idx]
	if gold < item["price"]:
		return
	gold -= item["price"]
	deck.append({
		"n": item["n"], "t": item["t"], "c": item["c"],
		"d": item.get("d", 0), "b": item.get("b", 0),
		"w": item.get("w", 0), "k": item.get("k", 0)
	})
	shop_items.remove_at(idx)
	add_log("Acheté : %s" % item["n"], "win")
	state_changed.emit()


func leave_shop() -> void:
	progress_map()
	mode = "map"
	state_changed.emit()


func start_fight(is_elite: bool = false) -> void:
	var level_cards: Array = GameData.MONSTER_CARDS[level]
	var monster_names: Array = []
	for c in level_cards:
		if not monster_names.has(c["monster"]):
			monster_names.append(c["monster"])
	var chosen: String = monster_names[randi() % monster_names.size()]
	
	if is_elite and level < 5:
		var higher_cards: Array = GameData.MONSTER_CARDS[level + 1]
		var higher_names: Array = []
		for c in higher_cards:
			if not higher_names.has(c["monster"]):
				higher_names.append(c["monster"])
		chosen = higher_names[randi() % higher_names.size()]
	
	var source_cards: Array = []
	for c in level_cards:
		if c["monster"] == chosen:
			source_cards.append(c)
	if source_cards.is_empty():
		var fallback_level: int = mini(level + 1, 5)
		for c in GameData.MONSTER_CARDS[fallback_level]:
			if c["monster"] == chosen:
				source_cards.append(c)
	
	var base: Dictionary = source_cards[0]
	foe = {
		"name": chosen,
		"icon": base["icon"],
		"hp": base["hp"] + (15 if is_elite else 0),
		"max_hp": base["hp"] + (15 if is_elite else 0),
		"atk": base["atk"] + (3 if is_elite else 0),
		"boss": base.get("boss", false),
		"elite": is_elite,
		"shield": 0,
		"deck": shuffle_array(source_cards.duplicate()),
		"disc": []
	}
	
	draw_pile = shuffle_array(deck.duplicate())
	discard_pile.clear()
	hand.clear()
	energy = 3
	shield = 0
	last_played_type = ""
	mode = "fight"
	log_entries.clear()
	turn = 1
	current_monster_card = {}
	first_attack_done = false
	
	add_log("%s apparaît !" % foe["name"], "net")
	monster_draw_card()
	apply_start_effects()
	draw_cards(5)
	state_changed.emit()


func apply_start_effects() -> void:
	if current_monster_card.is_empty():
		return
	var e: Dictionary = current_monster_card["effect"]
	if e["t"] == "startshield":
		foe["shield"] += 5
		add_log("%s commence avec 5 bouclier !" % foe["name"], "net")


func monster_draw_card() -> void:
	if foe["deck"].is_empty():
		foe["deck"] = shuffle_array(foe["disc"].duplicate())
		foe["disc"].clear()
	if not foe["deck"].is_empty():
		current_monster_card = foe["deck"].pop_back()
		sign = current_monster_card["type"]
		add_log("%s pioche : %s — %s" % [foe["name"], GameData.TYPES[sign]["name"], current_monster_card["effect"]["d"]], "net")


func play_card(idx: int) -> void:
	if mode != "fight" or idx >= hand.size():
		return
	var card: Dictionary = hand[idx]
	if card["c"] > energy:
		return
	
	var adv: String = get_advantage(card["t"])
	var combo: bool = adv != "lose" and card["t"] == "s" and last_played_type == "s"
	
	energy -= card["c"]
	hand.remove_at(idx)
	discard_pile.append(card)
	
	var dmg: int = card.get("d", 0) + (card.get("k", 0) if combo else 0)
	if adv == "win":
		dmg += 2
	if adv == "lose":
		dmg -= 2
	dmg = maxi(0, dmg)
	
	var e: Dictionary = current_monster_card["effect"]
	
	if e["t"] == "armor":
		var reduction: int = 3 if foe["name"].contains("Golem") else (4 if foe["name"].contains("Colosse") else (5 if foe["name"].contains("Vorthax") else 2))
		dmg = maxi(1, dmg - reduction)
	
	var remaining: int = dmg
	if foe["shield"] > 0:
		var absorbed: int = mini(foe["shield"], remaining)
		foe["shield"] -= absorbed
		remaining -= absorbed
	foe["hp"] -= remaining
	
	var msg: String = ""
	if adv == "win":
		msg += "Avantage ! +2 dégâts. "
	elif adv == "lose":
		msg += "Contré ! −2 dégâts. "
	else:
		msg += "Neutre. "
	if combo:
		msg += "Combo ! "
	msg += "%d dégâts." % dmg
	
	if adv == "lose":
		hp -= 2
		msg += " Tu subis 2 dégâts."
		if e["t"] == "steal":
			var steal_amt: int = 10 if foe["name"].contains("Vorthax") else 5
			if gold >= steal_amt:
				gold -= steal_amt
				msg += " Il vole %d or !" % steal_amt
		if e["t"] == "counterattack":
			hp -= 5
			msg += " Contre-attaque : −5 PV !"
	
	if adv != "lose":
		if card.get("b", 0) > 0:
			shield += card["b"]
			msg += " +%d bouclier." % card["b"]
		if card.get("w", 0) > 0:
			draw_cards(card["w"])
			msg += " Pioche %d." % card["w"]
	
	if e["t"] == "reflect":
		var reflect_dmg: int = 3 if foe["name"].contains("Golem") else (5 if foe["name"].contains("Colosse") else (6 if foe["name"].contains("Vorthax") else 2))
		hp -= reflect_dmg
		msg += " Renvoi : −%d PV." % reflect_dmg
	if e["t"] == "thorns":
		var thorn_dmg: int = 4 if foe["boss"] else (3 if foe["name"].contains("Colosse") else 2)
		hp -= thorn_dmg
		msg += " Épines : −%d PV." % thorn_dmg
	
	add_log(msg, adv)
	
	if hp <= 0:
		end_game(false)
		return
	if foe["hp"] <= 0:
		win_fight()
		return
	
	last_played_type = card["t"]
	first_attack_done = true
	state_changed.emit()


func end_turn() -> void:
	if mode != "fight":
		return
	
	var e: Dictionary = current_monster_card["effect"]
	var atk: int = foe["atk"]
	
	if e["t"] == "first" and not first_attack_done:
		atk += 8 if foe["name"].contains("Champion") else (5 if foe["name"].contains("Gobelin") else 3)
	if e["t"] == "rage" and foe["hp"] < foe["max_hp"] / 2:
		atk += 3
	if e["t"] == "enrage":
		atk += (turn - 1) * (3 if foe["boss"] else 2)
	if e["t"] == "berserk" and foe["hp"] < (30 if foe["boss"] else 20):
		atk *= 2
	if e["t"] == "charge" and not first_attack_done:
		atk += 5
	
	var total_dmg: int = 0
	if e["t"] == "double":
		var per_hit: int = atk / 2
		total_dmg = maxi(0, per_hit - shield) * 2
		hp -= total_dmg
		add_log("%s attaque deux fois : −%d PV !" % [foe["name"], total_dmg], "lose")
	else:
		var hit: int = maxi(0, atk - shield)
		if e["t"] == "pierce":
			hit = atk
		total_dmg = hit
		hp -= hit
		add_log("%s inflige %d dégâts !" % [foe["name"], hit], "lose")
	
	if e["t"] == "regen":
		var heal: int = 10 if foe["boss"] else (3 if foe["name"].contains("Hydre") else (5 if foe["name"].contains("Champion") else 4))
		foe["hp"] = mini(foe["max_hp"], foe["hp"] + heal)
		add_log("%s récupère %d PV !" % [foe["name"], heal], "net")
	if e["t"] == "shield":
		var shield_amt: int = 5 if foe["name"].contains("Golem") else 3
		foe["shield"] += shield_amt
		add_log("%s gagne %d bouclier !" % [foe["name"], shield_amt], "net")
	if e["t"] == "lava":
		var lava_dmg: int = 8 if foe["boss"] else 4
		hp -= lava_dmg
		add_log("Lava : −%d PV !" % lava_dmg, "lose")
	if e["t"] == "drain":
		var drain_amt: int = 8 if foe["boss"] else 4
		hp = maxi(0, hp - drain_amt)
		foe["hp"] = mini(foe["max_hp"], foe["hp"] + drain_amt)
		add_log("%s draine %d PV !" % [foe["name"], drain_amt], "lose")
	
	if hp <= 0:
		end_game(false)
		return
	
	foe["disc"].append(current_monster_card)
	monster_draw_card()
	apply_start_effects()
	
	discard_pile.append_array(hand)
	hand.clear()
	energy = 3
	shield = 0
	last_played_type = ""
	turn += 1
	first_attack_done = false
	
	if e["t"] == "nopick":
		add_log("Tu ne pioches pas ce tour !", "lose")
	else:
		draw_cards(5)
	state_changed.emit()


func win_fight() -> void:
	var e: Dictionary = current_monster_card["effect"]
	if e["t"] == "death":
		var death_dmg: int = 15 if foe["boss"] else 5
		hp -= death_dmg
		add_log("%s explose : −%d PV !" % [foe["name"], death_dmg], "lose")
		if hp <= 0:
			end_game(false)
			return
	
	mode = "reward"
	var gold_gain: int = 20 + randi() % 11 + (20 if foe["elite"] else 0)
	gold += gold_gain
	hp = mini(max_hp, hp + 5)
	add_log("Victoire ! +%d or, +5 PV" % gold_gain, "win")
	progress_map()
	state_changed.emit()


func end_game(won: bool) -> void:
	mode = "victory" if won else "defeat"
	state_changed.emit()


func next_level() -> void:
	if level >= 5:
		mode = "victory"
	else:
		level += 1
		stage = 0
		loot_options = shuffle_array(GameData.LOOT.duplicate()).slice(0, 3)
		mode = "loot"
	state_changed.emit()


func take_loot(idx: int) -> void:
	if idx >= 0 and idx < loot_options.size():
		deck.append(loot_options[idx])
	mode = "map"
	state_changed.emit()


func after_fight() -> void:
	var boss_beaten: bool = true
	for row in map_nodes:
		for n in row["nodes"]:
			if n["type"] == "boss" and not n["visited"]:
				boss_beaten = false
	if level >= 5 and boss_beaten:
		mode = "victory"
	else:
		mode = "map"
	state_changed.emit()
