extends Control
## Main — Point d'entrée, gère le routing entre les différentes vues

var current_view: Control = null

# Sprites pixel art (chargés au démarrage)
var sprites: Dictionary = {}

# Couleurs du thème
const COLOR_BG := Color("0d0d1a")
const COLOR_PANEL := Color("1a1a2e")
const COLOR_GOLD := Color("d9b45b")
const COLOR_GOLD_BRIGHT := Color("f4c542")
const COLOR_RED := Color("c93545")
const COLOR_BLUE := Color("4aa8e8")
const COLOR_GREEN := Color("4a9e4a")
const COLOR_TEXT := Color("e8e8f0")
const COLOR_TEXT_DIM := Color("888888")
const COLOR_BORDER := Color("2d2d4a")


func _ready() -> void:
	# Charger les sprites pixel art
	_load_sprites()
	
	# Fond sombre
	var bg := ColorRect.new()
	bg.color = COLOR_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Écouter les changements d'état
	GameState.state_changed.connect(_on_state_changed)
	
	# Afficher la vue initiale
	_show_current_view()


func _load_sprites() -> void:
	sprites["type_r"] = load("res://assets/sprites/type_rock.svg")
	sprites["type_p"] = load("res://assets/sprites/type_paper.svg")
	sprites["type_s"] = load("res://assets/sprites/type_scissors.svg")
	sprites["goblin"] = load("res://assets/sprites/monster_goblin.svg")
	sprites["vorthax"] = load("res://assets/sprites/boss_vorthax.svg")
	sprites["malachite"] = load("res://assets/sprites/boss_malachite.svg")
	sprites["nyx"] = load("res://assets/sprites/boss_nyx.svg")


func _get_sprite(key: String) -> Texture2D:
	return sprites.get(key, null)


func _make_sprite_rect(key: String, size: int = 64) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _get_sprite(key)
	tr.custom_minimum_size = Vector2(size, size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return tr


func _on_state_changed() -> void:
	_show_current_view()


func _show_current_view() -> void:
	# Nettoyer la vue actuelle
	if current_view:
		current_view.queue_free()
		current_view = null
	
	match GameState.mode:
		"start":
			current_view = _build_start_view()
		"map":
			current_view = _build_map_view()
		"fight":
			current_view = _build_battle_view()
		"event":
			current_view = _build_event_view()
		"shop":
			current_view = _build_shop_view()
		"loot":
			current_view = _build_loot_view()
		"reward":
			current_view = _build_reward_view()
		"victory":
			current_view = _build_victory_view()
		"defeat":
			current_view = _build_defeat_view()
		_:
			current_view = _build_start_view()
	
	if current_view:
		add_child(current_view)


# ============ VUES ============

func _build_start_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var title := Label.new()
	title.text = "⚔️ Les Trois Arcanes ⚔️"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	
	var subtitle := Label.new()
	subtitle.text = "Un roguelike de cartes pierre-papier-ciseaux"
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(subtitle)
	
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	v.add_child(spacer)
	
	var btn := Button.new()
	btn.text = "Commencer l'aventure"
	btn.add_theme_font_size_override("font_size", 20)
	btn.custom_minimum_size = Vector2(300, 60)
	btn.pressed.connect(func(): GameState.start_new_game())
	_style_button(btn, COLOR_GOLD, Color("1a1a2e"))
	v.add_child(btn)
	
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(v)
	return center


func _build_map_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 10)
	
	# Header
	v.add_child(_build_header())
	
	# Level track
	v.add_child(_build_level_track())
	
	# Titre niveau
	var lvl_label := Label.new()
	lvl_label.text = "Niveau %d / 5" % GameState.level
	lvl_label.add_theme_font_size_override("font_size", 24)
	lvl_label.add_theme_color_override("font_color", COLOR_GOLD)
	lvl_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lvl_label)
	
	# Carte du donjon (scrollable)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var map_container := VBoxContainer.new()
	map_container.alignment = BoxContainer.ALIGNMENT_CENTER
	
	# Afficher les lignes de la map de bas en haut
	for i in range(GameState.map_nodes.size() - 1, -1, -1):
		var row: Dictionary = GameState.map_nodes[i]
		var row_hbox := HBoxContainer.new()
		row_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		row_hbox.add_theme_constant_override("separation", 60)
		for j in row["nodes"].size():
			var node: Dictionary = row["nodes"][j]
			row_hbox.add_child(_build_map_node(node, i, j))
		map_container.add_child(row_hbox)
		if i > 0:
			var connector := ColorRect.new()
			connector.color = COLOR_BORDER
			connector.custom_minimum_size = Vector2(2, 30)
			connector.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			map_container.add_child(connector)
	scroll.add_child(map_container)
	v.add_child(scroll)
	
	# Log
	v.add_child(_build_log())
	
	return v


func _build_battle_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	
	v.add_child(_build_header())
	v.add_child(_build_level_track())
	
	# Arène de combat
	var arena := HBoxContainer.new()
	arena.alignment = BoxContainer.ALIGNMENT_CENTER
	arena.add_theme_constant_override("separation", 40)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	# Monstre (gauche)
	var foe_box := VBoxContainer.new()
	foe_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var foe_name_lower: String = GameState.foe.get("name", "").to_lower()
	var foe_sprite_key: String = ""
	if foe_name_lower.contains("gobelin"):
		foe_sprite_key = "goblin"
	elif foe_name_lower.contains("vorthax"):
		foe_sprite_key = "vorthax"
	elif foe_name_lower.contains("malachite"):
		foe_sprite_key = "malachite"
	elif foe_name_lower.contains("nyx"):
		foe_sprite_key = "nyx"
	if foe_sprite_key != "" and _get_sprite(foe_sprite_key) != null:
		foe_box.add_child(_make_sprite_rect(foe_sprite_key, 96))
	else:
		var foe_icon := Label.new()
		foe_icon.text = GameState.foe.get("icon", "👹")
		foe_icon.add_theme_font_size_override("font_size", 64)
		foe_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		foe_box.add_child(foe_icon)
	var foe_name := Label.new()
	foe_name.text = GameState.foe.get("name", "") + (" 👑" if GameState.foe.get("boss", false) else "")
	foe_name.add_theme_font_size_override("font_size", 18)
	foe_name.add_theme_color_override("font_color", Color("f87171"))
	foe_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foe_box.add_child(foe_name)
	foe_box.add_child(_build_hp_bar(GameState.foe.get("hp", 0), GameState.foe.get("max_hp", 1)))
	if GameState.foe.get("shield", 0) > 0:
		foe_box.add_child(_build_shield_bar(GameState.foe.get("shield", 0), GameState.foe.get("max_hp", 1)))
	foe_box.add_child(_build_monster_card())
	var posture := Label.new()
	posture.text = "%s %s" % [GameData.TYPES[GameState.sign]["icon"], GameData.TYPES[GameState.sign]["name"]]
	posture.add_theme_font_size_override("font_size", 16)
	posture.add_theme_color_override("font_color", GameData.TYPES[GameState.sign]["color"])
	posture.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foe_box.add_child(posture)
	arena.add_child(foe_box)
	
	# VS
	var vs := Label.new()
	vs.text = "⚔️"
	vs.add_theme_font_size_override("font_size", 32)
	vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arena.add_child(vs)
	
	# Toi (droite)
	var player_box := VBoxContainer.new()
	player_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var p_icon := Label.new()
	p_icon.text = "🧙"
	p_icon.add_theme_font_size_override("font_size", 64)
	p_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_box.add_child(p_icon)
	var p_name := Label.new()
	p_name.text = "Toi"
	p_name.add_theme_font_size_override("font_size", 18)
	p_name.add_theme_color_override("font_color", COLOR_BLUE)
	p_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_box.add_child(p_name)
	player_box.add_child(_build_hp_bar(GameState.hp, GameState.max_hp))
	if GameState.shield > 0:
		player_box.add_child(_build_shield_bar(GameState.shield, GameState.max_hp))
	player_box.add_child(_build_energy_display())
	arena.add_child(player_box)
	
	v.add_child(arena)
	
	# Message
	var msg := Label.new()
	msg.text = "Tour %d — À toi de jouer" % GameState.turn
	msg.add_theme_font_size_override("font_size", 16)
	msg.add_theme_color_override("font_color", COLOR_BLUE)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(msg)
	
	v.add_child(_build_log())
	
	# Main du joueur
	var hand_label := Label.new()
	hand_label.text = "Ta main"
	hand_label.add_theme_font_size_override("font_size", 18)
	hand_label.add_theme_color_override("font_color", COLOR_GOLD)
	hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hand_label)
	
	var hand_container := HBoxContainer.new()
	hand_container.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_container.add_theme_constant_override("separation", 10)
	for i in GameState.hand.size():
		var card: Dictionary = GameState.hand[i]
		var card_btn := _build_card_button(card, i, card["c"] <= GameState.energy)
		hand_container.add_child(card_btn)
	v.add_child(hand_container)
	
	# Bouton fin de tour
	var end_btn := Button.new()
	end_btn.text = "Finir le tour"
	end_btn.add_theme_font_size_override("font_size", 18)
	end_btn.custom_minimum_size = Vector2(200, 50)
	end_btn.pressed.connect(GameState.end_turn)
	_style_button(end_btn, COLOR_RED, Color.WHITE)
	var end_center := CenterContainer.new()
	end_center.add_child(end_btn)
	v.add_child(end_center)
	
	return v


func _build_event_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = COLOR_PANEL
	panel_style.border_color = COLOR_GOLD
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(25)
	panel.add_theme_stylebox_override("panel", panel_style)
	
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 15)
	
	var icon := Label.new()
	icon.text = GameState.current_event.get("icon", "❔")
	icon.add_theme_font_size_override("font_size", 48)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(icon)
	
	var title := Label.new()
	title.text = GameState.current_event.get("title", "")
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(title)
	
	var text := Label.new()
	text.text = GameState.current_event.get("text", "")
	text.add_theme_font_size_override("font_size", 16)
	text.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(text)
	
	for i in GameState.current_event["options"].size():
		var opt: Dictionary = GameState.current_event["options"][i]
		var btn := Button.new()
		btn.text = opt["label"]
		btn.custom_minimum_size = Vector2(0, 50)
		btn.pressed.connect(func(): GameState.choose_event_option(i))
		_style_button(btn, COLOR_BORDER, COLOR_TEXT)
		inner.add_child(btn)
	
	panel.add_child(inner)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(panel)
	v.add_child(center)
	return v


func _build_shop_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 15)
	
	v.add_child(_build_header())
	
	var title := Label.new()
	title.text = "💰 Boutique"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COLOR_GREEN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	
	var gold_label := Label.new()
	gold_label.text = "Tu as %d or — Cartes à 35 or" % GameState.gold
	gold_label.add_theme_font_size_override("font_size", 16)
	gold_label.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(gold_label)
	
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 20)
	for i in GameState.shop_items.size():
		var item: Dictionary = GameState.shop_items[i]
		var card_vbox := VBoxContainer.new()
		card_vbox.add_child(_build_card_display(item))
		var buy_btn := Button.new()
		buy_btn.text = "%d or" % item["price"]
		buy_btn.disabled = GameState.gold < item["price"]
		buy_btn.pressed.connect(func(): GameState.buy_item(i))
		_style_button(buy_btn, COLOR_GREEN, Color.WHITE)
		card_vbox.add_child(buy_btn)
		cards_row.add_child(card_vbox)
	v.add_child(cards_row)
	
	var leave_btn := Button.new()
	leave_btn.text = "Quitter"
	leave_btn.custom_minimum_size = Vector2(150, 50)
	leave_btn.pressed.connect(GameState.leave_shop)
	_style_button(leave_btn, COLOR_BORDER, COLOR_TEXT)
	var leave_center := CenterContainer.new()
	leave_center.add_child(leave_btn)
	v.add_child(leave_center)
	
	return v


func _build_loot_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 20)
	
	var title := Label.new()
	title.text = "🎁 Choisis ta récompense"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 20)
	for i in GameState.loot_options.size():
		var card: Dictionary = GameState.loot_options[i]
		var card_btn := _build_card_button(card, i, true)
		card_btn.pressed.connect(func(): GameState.take_loot(i))
		cards_row.add_child(card_btn)
	v.add_child(cards_row)
	
	var skip_btn := Button.new()
	skip_btn.text = "Passer"
	skip_btn.custom_minimum_size = Vector2(150, 50)
	skip_btn.pressed.connect(func(): GameState.take_loot(-1))
	_style_button(skip_btn, COLOR_BORDER, COLOR_TEXT)
	var skip_center := CenterContainer.new()
	skip_center.add_child(skip_btn)
	v.add_child(skip_center)
	
	return v


func _build_reward_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var icon := Label.new()
	icon.text = "🏆"
	icon.add_theme_font_size_override("font_size", 80)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(icon)
	
	var title := Label.new()
	title.text = "Victoire !"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	
	var stats := Label.new()
	stats.text = "❤️ %d/%d PV    💰 %d or" % [GameState.hp, GameState.max_hp, GameState.gold]
	stats.add_theme_font_size_override("font_size", 18)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stats)
	
	var btn := Button.new()
	btn.text = "Continuer"
	btn.custom_minimum_size = Vector2(200, 60)
	btn.pressed.connect(GameState.after_fight)
	_style_button(btn, COLOR_GOLD, Color("1a1a2e"))
	var center := CenterContainer.new()
	center.add_child(btn)
	v.add_child(center)
	
	return v


func _build_victory_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var icon := Label.new()
	icon.text = "👑"
	icon.add_theme_font_size_override("font_size", 80)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(icon)
	
	var title := Label.new()
	title.text = "Victoire !"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	
	var subtitle := Label.new()
	subtitle.text = "Tu as battu les Trois Arcanes !"
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(subtitle)
	
	var btn := Button.new()
	btn.text = "Nouvelle partie"
	btn.custom_minimum_size = Vector2(250, 60)
	btn.pressed.connect(GameState.start_new_game)
	_style_button(btn, COLOR_GOLD, Color("1a1a2e"))
	var center := CenterContainer.new()
	center.add_child(btn)
	v.add_child(center)
	
	return v


func _build_defeat_view() -> Control:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var icon := Label.new()
	icon.text = "💀"
	icon.add_theme_font_size_override("font_size", 80)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(icon)
	
	var title := Label.new()
	title.text = "Défaite"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", COLOR_RED)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	
	var subtitle := Label.new()
	subtitle.text = "Tu es tombé au niveau %d..." % GameState.level
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(subtitle)
	
	var btn := Button.new()
	btn.text = "Réessayer"
	btn.custom_minimum_size = Vector2(200, 60)
	btn.pressed.connect(GameState.start_new_game)
	_style_button(btn, COLOR_GOLD, Color("1a1a2e"))
	var center := CenterContainer.new()
	center.add_child(btn)
	v.add_child(center)
	
	return v


# ============ COMPOSANTS ============

func _build_header() -> Control:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, 60)
	
	var title := Label.new()
	title.text = "⚔️ Les Trois Arcanes"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(title)
	
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 20)
	stats.add_child(_make_stat("❤️", "%d/%d" % [GameState.hp, GameState.max_hp]))
	stats.add_child(_make_stat("💰", str(GameState.gold)))
	stats.add_child(_make_stat("🃏", str(GameState.deck.size())))
	h.add_child(stats)
	return h


func _make_stat(icon: String, value: String) -> Label:
	var l := Label.new()
	l.text = "%s %s" % [icon, value]
	l.add_theme_font_size_override("font_size", 16)
	return l


func _build_level_track() -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	for i in range(1, 6):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(36, 36)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(18)
		if i < GameState.level:
			style.bg_color = COLOR_GREEN
			style.border_color = COLOR_GREEN
		elif i == GameState.level:
			style.bg_color = COLOR_GOLD
			style.border_color = COLOR_GOLD_BRIGHT
		else:
			style.bg_color = COLOR_PANEL
			style.border_color = COLOR_BORDER
		style.set_border_width_all(2)
		pip.add_theme_stylebox_override("panel", style)
		var lbl := Label.new()
		lbl.text = "👑" if i == 5 else str(i)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		if i <= GameState.level:
			lbl.add_theme_color_override("font_color", Color("1a1a2e") if i == GameState.level else Color.WHITE)
		pip.add_child(lbl)
		h.add_child(pip)
	return h


func _build_map_node(node: Dictionary, row_idx: int, node_idx: int) -> Control:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(70, 70)
	
	var icons := {"fight": "⚔️", "event": "❔", "shop": "💰", "fountain": "⛲", "elite": "💀", "boss": "👑"}
	var labels := {"fight": "Combat", "event": "Événement", "shop": "Boutique", "fountain": "Fontaine", "elite": "Élite", "boss": "Boss"}
	
	var icon := str(icons.get(node["type"], "?"))
	var label := str(labels.get(node["type"], ""))
	btn.text = "%s\n%s" % [icon, label]
	
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(35)
	style.set_border_width_all(3)
	
	if node["visited"]:
		style.bg_color = Color(COLOR_GREEN, 0.3)
		style.border_color = COLOR_GREEN
		btn.disabled = true
	elif node["available"]:
		style.bg_color = COLOR_PANEL
		match node["type"]:
			"fight": style.border_color = COLOR_RED
			"event": style.border_color = Color("f4c542")
			"shop": style.border_color = COLOR_GREEN
			"fountain": style.border_color = COLOR_BLUE
			"elite": style.border_color = Color("ff8c00")
			"boss": style.border_color = Color("8b0000")
			_: style.border_color = COLOR_GOLD
		btn.pressed.connect(func(): GameState.select_map_node(row_idx, node_idx))
	else:
		style.bg_color = Color(COLOR_PANEL, 0.3)
		style.border_color = COLOR_BORDER
		btn.disabled = true
	
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_stylebox_override("disabled", style)
	btn.add_theme_font_size_override("font_size", 12)
	return btn


func _build_hp_bar(current: int, max_val: int) -> Control:
	var container := VBoxContainer.new()
	container.custom_minimum_size = Vector2(180, 0)
	
	var bar_bg := ColorRect.new()
	bar_bg.color = Color("1a0a0a")
	bar_bg.custom_minimum_size = Vector2(180, 20)
	
	var fill := ColorRect.new()
	var pct: float = clamp(float(current) / float(max_val), 0.0, 1.0)
	fill.color = COLOR_RED
	fill.size = Vector2(180 * pct, 20)
	fill.position = Vector2.ZERO
	bar_bg.add_child(fill)
	
	var lbl := Label.new()
	lbl.text = "%d / %d" % [maxi(0, current), max_val]
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	bar_bg.add_child(lbl)
	
	container.add_child(bar_bg)
	return container


func _build_shield_bar(shield: int, max_val: int) -> Control:
	var container := VBoxContainer.new()
	container.custom_minimum_size = Vector2(180, 0)
	
	var bar_bg := ColorRect.new()
	bar_bg.color = Color("0a1a2a")
	bar_bg.custom_minimum_size = Vector2(180, 12)
	
	var fill := ColorRect.new()
	var pct: float = clamp(float(shield) / float(max_val), 0.0, 1.0)
	fill.color = COLOR_BLUE
	fill.size = Vector2(180 * pct, 12)
	bar_bg.add_child(fill)
	
	var lbl := Label.new()
	lbl.text = "🛡️ %d" % shield
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	bar_bg.add_child(lbl)
	
	container.add_child(bar_bg)
	return container


func _build_energy_display() -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 5)
	for i in 3:
		var orb := Panel.new()
		orb.custom_minimum_size = Vector2(24, 24)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(12)
		if i < GameState.energy:
			style.bg_color = COLOR_BLUE
			style.border_color = COLOR_BLUE
		else:
			style.bg_color = COLOR_PANEL
			style.border_color = COLOR_BORDER
		style.set_border_width_all(2)
		orb.add_theme_stylebox_override("panel", style)
		h.add_child(orb)
	var lbl := Label.new()
	lbl.text = "%d/3" % GameState.energy
	lbl.add_theme_font_size_override("font_size", 14)
	h.add_child(lbl)
	return h


func _build_monster_card() -> Control:
	if GameState.current_monster_card.is_empty():
		return Control.new()
	var c: Dictionary = GameState.current_monster_card
	var t: Dictionary = GameData.TYPES[c["type"]]
	
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(160, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = t["color"]
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	
	var type_key: String = "type_" + c["type"]
	if _get_sprite(type_key) != null:
		var type_sprite := _make_sprite_rect(type_key, 48)
		type_sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(type_sprite)
	else:
		var icon := Label.new()
		icon.text = t["icon"]
		icon.add_theme_font_size_override("font_size", 32)
		icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(icon)
	
	var type_lbl := Label.new()
	type_lbl.text = t["name"]
	type_lbl.add_theme_font_size_override("font_size", 12)
	type_lbl.add_theme_color_override("font_color", t["color"])
	type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(type_lbl)
	
	var dmg := Label.new()
	dmg.text = "⚔️ %d dégâts" % GameState.foe.get("atk", 0)
	dmg.add_theme_font_size_override("font_size", 13)
	dmg.add_theme_color_override("font_color", Color("f87171"))
	dmg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dmg)
	
	var effect := Label.new()
	effect.text = c["effect"]["d"]
	effect.add_theme_font_size_override("font_size", 11)
	effect.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(effect)
	
	panel.add_child(v)
	return panel


func _build_card_button(card: Dictionary, idx: int, playable: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(140, 200)
	
	var t: Dictionary = GameData.TYPES[card["t"]]
	
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = t["color"]
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_stylebox_override("disabled", style)
	btn.disabled = not playable
	
	# Contenu de la carte
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Coût
	var cost := Label.new()
	cost.text = str(card["c"])
	cost.add_theme_font_size_override("font_size", 16)
	cost.add_theme_color_override("font_color", COLOR_GOLD)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(cost)
	
	# Icône
	var type_key: String = "type_" + card["t"]
	if _get_sprite(type_key) != null:
		var card_sprite := _make_sprite_rect(type_key, 48)
		card_sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(card_sprite)
	else:
		var icon := Label.new()
		icon.text = t["icon"]
		icon.add_theme_font_size_override("font_size", 40)
		icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(icon)
	
	# Nom
	var name_lbl := Label.new()
	name_lbl.text = card["n"]
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name_lbl)
	
	# Type
	var type_lbl := Label.new()
	type_lbl.text = t["name"]
	type_lbl.add_theme_font_size_override("font_size", 10)
	type_lbl.add_theme_color_override("font_color", t["color"])
	type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(type_lbl)
	
	# Stats
	var stats := ""
	if card.get("d", 0) > 0: stats += "⚔️%d " % card["d"]
	if card.get("b", 0) > 0: stats += "🛡️+%d " % card["b"]
	if card.get("w", 0) > 0: stats += "📖%d " % card["w"]
	if card.get("k", 0) > 0: stats += "⚡+%d" % card["k"]
	var stats_lbl := Label.new()
	stats_lbl.text = stats.strip_edges()
	stats_lbl.add_theme_font_size_override("font_size", 11)
	stats_lbl.add_theme_color_override("font_color", COLOR_TEXT_DIM)
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stats_lbl)
	
	# Badge avantage
	if GameState.mode == "fight":
		var adv: String = GameState.get_advantage(card["t"])
		var adv_lbl := Label.new()
		match adv:
			"win":
				adv_lbl.text = "+2"
				adv_lbl.add_theme_color_override("font_color", COLOR_GREEN)
			"lose":
				adv_lbl.text = "−2"
				adv_lbl.add_theme_color_override("font_color", COLOR_RED)
			_:
				adv_lbl.text = "0"
				adv_lbl.add_theme_color_override("font_color", COLOR_TEXT_DIM)
		adv_lbl.add_theme_font_size_override("font_size", 12)
		adv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(adv_lbl)
	
	btn.add_child(v)
	
	if playable and GameState.mode == "fight":
		btn.pressed.connect(func(): GameState.play_card(idx))
	
	return btn


func _build_card_display(card: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(140, 200)
	var t: Dictionary = GameData.TYPES[card["t"]]
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = t["color"]
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	
	var cost := Label.new()
	cost.text = str(card["c"])
	cost.add_theme_color_override("font_color", COLOR_GOLD)
	v.add_child(cost)
	
	var icon := Label.new()
	var type_key: String = "type_" + card["t"]
	if _get_sprite(type_key) != null:
		var card_sprite := _make_sprite_rect(type_key, 48)
		card_sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(card_sprite)
	else:
		icon.text = t["icon"]
		icon.add_theme_font_size_override("font_size", 40)
		icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(icon)
	
	var name_lbl := Label.new()
	name_lbl.text = card["n"]
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name_lbl)
	
	var type_lbl := Label.new()
	type_lbl.text = t["name"]
	type_lbl.add_theme_font_size_override("font_size", 10)
	type_lbl.add_theme_color_override("font_color", t["color"])
	type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(type_lbl)
	
	panel.add_child(v)
	return panel


func _build_log() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 100)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0a0a15")
	style.border_color = COLOR_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	
	var scroll := ScrollContainer.new()
	var v := VBoxContainer.new()
	for entry in GameState.log_entries:
		var lbl := Label.new()
		lbl.text = entry["msg"]
		lbl.add_theme_font_size_override("font_size", 12)
		match entry["type"]:
			"win": lbl.add_theme_color_override("font_color", COLOR_GREEN)
			"lose": lbl.add_theme_color_override("font_color", COLOR_RED)
			_: lbl.add_theme_color_override("font_color", COLOR_TEXT_DIM)
		v.add_child(lbl)
	scroll.add_child(v)
	panel.add_child(scroll)
	return panel


func _style_button(btn: Button, bg: Color, fg: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_stylebox_override("disabled", style)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
