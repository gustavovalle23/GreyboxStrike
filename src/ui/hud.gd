extends CanvasLayer

const TEAM_NAMES := {"blue": "AZUL", "red": "VERMELHO", "": "NINGUÉM"}
const TEAM_COLORS := {"blue": Color(0.45, 0.65, 1.0), "red": Color(1.0, 0.45, 0.4), "": Color(0.9, 0.9, 0.9)}
const FEED_TIME := 5.0

var root: Control
var hp_label: Label
var ammo_label: Label
var score_label: Label
var timer_label: Label
var center_label: Label
var hint_label: Label
var feed: VBoxContainer
var cross: Array = []
var hit_marker: Label
var damage_flash: ColorRect
var board: PanelContainer
var board_text: Label
var center_left := 0.0
var hit_left := 0.0
var feed_items: Array = []


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	damage_flash = ColorRect.new()
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.color = Color(0.8, 0, 0, 0)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_flash)
	for i in 4:
		var r := ColorRect.new()
		r.color = Color(0.4, 1.0, 0.5, 0.9)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(r)
		cross.append(r)
	hit_marker = _label("×", 34, Control.PRESET_CENTER)
	hit_marker.modulate.a = 0.0
	hp_label = _label("", 30, Control.PRESET_BOTTOM_LEFT)
	hp_label.position += Vector2(30, -60)
	ammo_label = _label("", 30, Control.PRESET_BOTTOM_RIGHT)
	ammo_label.position += Vector2(-260, -60)
	score_label = _label("", 26, Control.PRESET_CENTER_TOP)
	score_label.position += Vector2(-200, 14)
	score_label.size.x = 400
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label = _label("", 20, Control.PRESET_CENTER_TOP)
	timer_label.position += Vector2(-100, 50)
	timer_label.size.x = 200
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label = _label("", 40, Control.PRESET_CENTER)
	center_label.position += Vector2(-400, -150)
	center_label.size.x = 800
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label = _label("", 16, Control.PRESET_BOTTOM_LEFT)
	hint_label.position += Vector2(30, -24)
	hint_label.modulate = Color(1, 1, 1, 0.6)
	feed = VBoxContainer.new()
	feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	feed.position += Vector2(-340, 20)
	feed.custom_minimum_size.x = 320
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(feed)
	board = PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_CENTER)
	board.position += Vector2(-300, -180)
	board.custom_minimum_size = Vector2(600, 360)
	board.visible = false
	root.add_child(board)
	board_text = Label.new()
	board_text.add_theme_font_size_override("font_size", 20)
	board.add_child(board_text)


func _label(text: String, size: int, preset: int) -> Label:
	var l := Label.new()
	l.text = text
	l.set_anchors_preset(preset)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


func message(text: String, team: String = "", duration: float = 3.0) -> void:
	center_label.text = text
	center_label.modulate = TEAM_COLORS.get(team, Color.WHITE)
	center_left = duration


func kill(killer, victim, zone: String) -> void:
	var tag := "  [cabeça]" if zone == "head" else ""
	_feed_line("%s  ▸  %s%s" % [killer.display_name, victim.display_name, tag], killer.team)


func grew(actor, new_size: float) -> void:
	_feed_line("%s cresceu  ▲ %.2f×" % [actor.display_name, new_size], actor.team)


func note(text: String) -> void:
	_feed_line(text, "")


func _feed_line(text: String, team: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.modulate = TEAM_COLORS[team]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	feed.add_child(l)
	feed_items.append({"node": l, "left": FEED_TIME})


func hit_confirmed(kill_shot: bool) -> void:
	hit_left = 0.25
	hit_marker.modulate = Color(1, 0.3, 0.3) if kill_shot else Color(1, 1, 1)


func damaged(amount: float) -> void:
	damage_flash.color.a = clampf(damage_flash.color.a + amount / 120.0, 0.0, 0.45)


func refresh(player, rules, actors: Array, show_board: bool, delta: float) -> void:
	hp_label.text = "+ %d" % ceili(player.health.hp)
	if player.size > 1.0:
		hp_label.text += "   ▲ %.2f×" % player.size
	hp_label.modulate = Color(1, 0.4, 0.4) if player.health.hp < 30 else Color.WHITE
	var w = player.weapon
	ammo_label.text = ("recarregando…" if w.is_reloading() else "%d / %d" % [w.ammo, w.reserve])
	score_label.text = "AZUL %d  ×  %d VERMELHO" % [rules.score.blue, rules.score.red]
	var t := ceili(rules.time_left) if rules.phase != "freeze" else ceili(rules.phase_timer)
	timer_label.text = "%d:%02d   rodada %d   vivos %d × %d" % [t / 60, t % 60, rules.round_number, rules.count("blue"), rules.count("red")]
	hint_label.text = "WASD mover · Shift andar · Ctrl agachar · R recarregar · Tab placar · Esc soltar o mouse"
	_layout_cross(player)
	center_left -= delta
	center_label.visible = center_left > 0.0
	hit_left -= delta
	hit_marker.modulate.a = clampf(hit_left / 0.25, 0.0, 1.0)
	hit_marker.position = root.size * 0.5 - hit_marker.size * 0.5
	damage_flash.color.a = maxf(0.0, damage_flash.color.a - delta * 0.8)
	for i in range(feed_items.size() - 1, -1, -1):
		feed_items[i].left -= delta
		if feed_items[i].left <= 0.0:
			feed_items[i].node.queue_free()
			feed_items.remove_at(i)
	board.visible = show_board
	if show_board:
		board_text.text = _board_text(actors, rules)


func _layout_cross(player) -> void:
	var c := root.size * 0.5
	var gap: float = 4.0 + player.current_spread() * 900.0
	var long := 10.0
	var thick := 2.0
	var show_cross: bool = player.is_alive()
	var rects := [
		Rect2(c.x - thick / 2, c.y - gap - long, thick, long),
		Rect2(c.x - thick / 2, c.y + gap, thick, long),
		Rect2(c.x - gap - long, c.y - thick / 2, long, thick),
		Rect2(c.x + gap, c.y - thick / 2, long, thick),
	]
	for i in 4:
		cross[i].position = rects[i].position
		cross[i].size = rects[i].size
		cross[i].visible = show_cross


func _board_text(actors: Array, rules) -> String:
	var lines := ["PLACAR — rodada %d\n" % rules.round_number]
	for team in ["blue", "red"]:
		lines.append("%s  (%d)" % [TEAM_NAMES[team], rules.score[team]])
		for a in actors:
			if a.team == team:
				var status := "" if a.is_alive() else "  ✝"
				lines.append("   %-12s  %2d abates  %2d mortes%s" % [a.display_name, a.kills, a.deaths, status])
		lines.append("")
	return "\n".join(lines)
