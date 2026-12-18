extends CanvasLayer

signal offline_chosen
signal host_chosen(player_name: String, port: int)
signal join_chosen(player_name: String, address: String, port: int)
signal start_chosen
signal back_chosen

const Lineup = preload("res://src/core/lineup.gd")
const SETTINGS_PATH := "user://settings.cfg"
const TEAM_LABELS := {"blue": "Azul", "red": "Vermelho"}

var default_port := 24600
var name_edit: LineEdit
var address_edit: LineEdit
var choices: VBoxContainer
var lobby: VBoxContainer
var players_label: Label
var start_button: Button
var status_label: Label
var host_info: Label


func _ready() -> void:
	var root := CenterContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = "GREYBOX STRIKE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	box.add_child(title)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Seu nome"
	name_edit.max_length = 16
	box.add_child(name_edit)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 8)
	box.add_child(choices)
	_button(choices, "Jogar offline (contra bots)", func(): _save(); offline_chosen.emit())
	_button(choices, "Hospedar partida", func(): _save(); host_chosen.emit(name_edit.text, default_port))
	var join_row := HBoxContainer.new()
	choices.add_child(join_row)
	address_edit = LineEdit.new()
	address_edit.placeholder_text = "IP do host (ex.: 192.168.0.10)"
	address_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address_edit.text_submitted.connect(func(_t): _join())
	join_row.add_child(address_edit)
	_button(join_row, "Entrar", _join)
	lobby = VBoxContainer.new()
	lobby.add_theme_constant_override("separation", 8)
	lobby.visible = false
	box.add_child(lobby)
	host_info = Label.new()
	host_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	lobby.add_child(host_info)
	players_label = Label.new()
	lobby.add_child(players_label)
	start_button = _button(lobby, "Iniciar partida", func(): start_chosen.emit())
	_button(lobby, "Voltar", func(): back_chosen.emit())
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.modulate = Color(1, 0.85, 0.5)
	box.add_child(status_label)
	_load()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _join() -> void:
	var target := parse_address(address_edit.text, default_port)
	if target[0] == "":
		show_status("Digite o IP do host.")
		return
	_save()
	join_chosen.emit(name_edit.text, target[0], target[1])


static func parse_address(text: String, fallback_port: int) -> Array:
	var t := text.strip_edges()
	var colon := t.rfind(":")
	if colon > 0 and t.substr(colon + 1).is_valid_int():
		return [t.substr(0, colon), int(t.substr(colon + 1))]
	return [t, fallback_port]


func show_status(text: String) -> void:
	status_label.text = text


func show_lobby(as_host: bool, info: String) -> void:
	choices.visible = false
	name_edit.editable = false
	lobby.visible = true
	start_button.visible = as_host
	host_info.text = info
	status_label.text = ""


func show_choices() -> void:
	choices.visible = true
	name_edit.editable = true
	lobby.visible = false


func set_players(list: Array) -> void:
	var lines := ["Jogadores (%d de %d) — os bots completam os times:" % [list.size(), Lineup.MAX_HUMANS]]
	for i in list.size():
		lines.append("   %s  ·  %s" % [list[i].name, TEAM_LABELS[Lineup.team_for(i)]])
	players_label.text = "\n".join(lines)


static func local_addresses() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


func _load() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	name_edit.text = cfg.get_value("player", "name", "")
	address_edit.text = cfg.get_value("player", "address", "")


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", name_edit.text)
	cfg.set_value("player", "address", address_edit.text)
	cfg.save(SETTINGS_PATH)
