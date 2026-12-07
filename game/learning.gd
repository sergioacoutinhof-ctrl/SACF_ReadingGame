extends Control

signal prompt_requested(clip: AudioStream)
signal letter_collected
signal word_completed
signal returned_to_characters

const INK := Color("254956")
const LESSON := [
	{
		"word": "SOL",
		"image": preload("res://assets/word_images/sun.svg"),
		"voice": preload("res://assets/audio/learning/demo.wav"),
		"letters": "LT",
		"given": 2,
		"model": true,
		"hint": "Toque no L para completar SOL.",
	},
	{
		"word": "BOLA",
		"image": preload("res://assets/word_images/ball.svg"),
		"voice": preload("res://assets/audio/learning/bola.wav"),
		"letters": "OBAL",
		"given": 0,
		"model": true,
		"hint": "Copie o modelo, uma letra de cada vez.",
	},
	{
		"word": "PATO",
		"image": preload("res://assets/word_images/duck.svg"),
		"voice": preload("res://assets/audio/learning/pato.wav"),
		"letters": "TOIA",
		"given": 1,
		"model": false,
		"hint": "A primeira letra já está no lugar. Escolha a próxima.",
	},
	{
		"word": "GATO",
		"image": preload("res://assets/word_images/cat.svg"),
		"voice": preload("res://assets/audio/learning/gato.wav"),
		"letters": "AOGIT",
		"given": 0,
		"model": false,
		"hint": "Ouça a palavra e escolha as letras na ordem.",
	},
]

@onready var progress: Label = %Progress
@onready var heading: Label = %Title
@onready var guide: TextureRect = %Guide
@onready var picture: TextureRect = %Picture
@onready var replay: Button = %Replay
@onready var hint: Label = %Hint
@onready var model: Label = %Model
@onready var slots: HBoxContainer = %Slots
@onready var letters: HBoxContainer = %Letters
@onready var feedback: Label = %Feedback
@onready var next: Button = %Next
@onready var again: Button = %Again
@onready var card_panel: PanelContainer = %Card
@onready var header: BoxContainer = %Header
@onready var exercise: BoxContainer = %Exercise
@onready var footer: BoxContainer = %Footer

var portrait := false
var step_index := 0
var word := ""
var filled := 0
var finished := false
var slot_labels: Array[Label] = []
var slot_style: StyleBoxFlat
var active_style: StyleBoxFlat
var filled_style: StyleBoxFlat


func _ready() -> void:
	var palette := Theme.new()
	palette.default_font = preload("res://assets/fonts/Fredoka.ttf")
	palette.default_font_size = 25
	palette.set_color("font_color", "Label", INK)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		palette.set_color(state, "Button", INK)
	palette.set_color("font_disabled_color", "Button", Color("60766e"))
	palette.set_stylebox("normal", "Button", _box(Color("d7eee3"), Color("83b9aa"), 16))
	palette.set_stylebox("hover", "Button", _box(Color("bfe5d6"), Color("599988"), 16))
	palette.set_stylebox("pressed", "Button", _box(Color("fff0b6"), Color("bb8a2a"), 16))
	palette.set_stylebox("disabled", "Button", _box(Color("edf1eb"), Color("d9e2d9"), 16))
	palette.set_stylebox("focus", "Button", _box(Color.TRANSPARENT, Color("6b4a9a"), 16, 3))
	theme = palette
	var card := _box(Color("fffdf3"), Color.WHITE, 30, 3)
	card.set_content_margin_all(30)
	card_panel.add_theme_stylebox_override("panel", card)
	%Illustration.add_theme_stylebox_override("panel", _box(Color("e2f3e9"), Color("c5e2d4"), 24))
	slot_style = _box(Color("f7f5ed"), Color("c5d2c8"), 14)
	active_style = _box(Color("fff0b6"), Color("bb8a2a"), 14, 3)
	filled_style = _box(Color("d7eee3"), Color("83b9aa"), 14)
	replay.pressed.connect(_play_prompt)
	next.pressed.connect(_advance)
	again.pressed.connect(func(): _show_step(1))


func set_portrait(enabled: bool) -> void:
	if portrait == enabled:
		return
	portrait = enabled
	header.vertical = portrait
	exercise.vertical = portrait
	footer.vertical = portrait
	%Body.add_theme_constant_override("separation", 12 if portrait else 20)
	header.add_theme_constant_override("separation", 8 if portrait else 20)
	exercise.add_theme_constant_override("separation", 12 if portrait else 35)
	footer.add_theme_constant_override("separation", 8 if portrait else 12)
	%Activity.add_theme_constant_override("separation", 10 if portrait else 15)
	%Activity.size_flags_vertical = SIZE_EXPAND_FILL if portrait else SIZE_FILL
	%Illustration.custom_minimum_size = Vector2(0, 150) if portrait else Vector2(345, 0)
	guide.custom_minimum_size = Vector2(82, 126) if portrait else Vector2(108, 188)
	picture.custom_minimum_size = Vector2(126, 126) if portrait else Vector2(175, 175)
	replay.custom_minimum_size = Vector2(0, 64) if portrait else Vector2(235, 62)
	again.custom_minimum_size = Vector2(0, 64) if portrait else Vector2(230, 64)
	next.custom_minimum_size = Vector2(0, 64) if portrait else Vector2(240, 64)
	feedback.custom_minimum_size.y = 42 if portrait else 64
	var alignment := HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
	for label: Label in [progress, heading, hint, model, feedback]:
		label.horizontal_alignment = alignment
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	heading.add_theme_font_size_override("font_size", 35 if portrait else 41)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER if portrait else BoxContainer.ALIGNMENT_BEGIN
	letters.alignment = slots.alignment
	letters.add_theme_constant_override("separation", 8 if portrait else 12)
	var card_style := card_panel.get_theme_stylebox("panel") as StyleBoxFlat
	card_style.set_content_margin_all(18 if portrait else 30)
	card_panel.position = Vector2(16, 22) if portrait else Vector2(95, 38)
	_resize_tiles()
	card_panel.set_deferred("size", Vector2(448, 722) if portrait else Vector2(1090, 580))


func begin(character: Texture2D) -> void:
	guide.texture = character
	show()
	_show_step(0)


func _show_step(index: int) -> void:
	step_index = index
	finished = false
	var card: Dictionary = LESSON[index]
	word = card["word"]
	filled = card["given"]
	progress.text = "Aprender · Demonstração" if index == 0 else "Aprender · Palavra %d de %d" % [index, LESSON.size() - 1]
	heading.text = "Vamos praticar" if index == 0 else "Monte a palavra"
	hint.text = card["hint"]
	picture.texture = card["image"]
	model.text = "Modelo: " + word
	model.visible = card["model"]
	replay.show()
	slots.show()
	letters.show()
	feedback.text = ""
	next.hide()
	again.hide()
	_clear(slots)
	_clear(letters)
	slot_labels.clear()
	for position_index in word.length():
		var tile := PanelContainer.new()
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tile.add_child(label)
		slots.add_child(tile)
		slot_labels.append(label)
	_refresh_slots()
	for letter in card["letters"]:
		var choice := Button.new()
		choice.text = letter
		choice.pressed.connect(_choose.bind(choice))
		letters.add_child(choice)
	_resize_tiles()
	(letters.get_child(0) as Button).grab_focus()
	_play_prompt()


func _resize_tiles() -> void:
	for label in slot_labels:
		(label.get_parent() as PanelContainer).custom_minimum_size = Vector2(76, 80) if portrait else Vector2(76, 76)
		label.add_theme_font_size_override("font_size", 54 if portrait else 46)
	for choice: Button in letters.get_children():
		choice.custom_minimum_size = Vector2(74, 86) if portrait else Vector2(83, 76)
		choice.add_theme_font_size_override("font_size", 52 if portrait else 42)


func _refresh_slots() -> void:
	for index in slot_labels.size():
		var label := slot_labels[index]
		label.text = word.substr(index, 1) if index < filled else ""
		var tile := label.get_parent() as PanelContainer
		var style := filled_style if index < filled else slot_style
		if index == filled:
			style = active_style
		tile.add_theme_stylebox_override("panel", style)


func _choose(choice: Button) -> void:
	if finished or filled >= word.length() or choice.disabled:
		return
	if choice.text != word.substr(filled, 1):
		feedback.text = "Tente outra letra."
		return
	filled += 1
	choice.disabled = true
	_refresh_slots()
	if filled < word.length():
		letter_collected.emit()
		feedback.text = "Você colocou o %s!" % choice.text
		for option: Button in letters.get_children():
			if not option.disabled:
				option.grab_focus()
				break
		return
	word_completed.emit()
	hint.text = ""
	feedback.text = "Você completou %s!" % word
	letters.hide()
	next.text = "Próxima palavra"
	if step_index == 0:
		next.text = "Começar"
	elif step_index == LESSON.size() - 1:
		next.text = "Concluir"
	next.show()
	next.grab_focus()


func _advance() -> void:
	if finished:
		returned_to_characters.emit()
	elif filled == word.length():
		if step_index < LESSON.size() - 1:
			_show_step(step_index + 1)
		else:
			_show_finish()


func _show_finish() -> void:
	finished = true
	progress.text = "Aprender · Fase concluída"
	heading.text = "Você montou três palavras!"
	picture.texture = preload("res://assets/word_images/sparkle.svg")
	hint.text = "BOLA  ·  PATO  ·  GATO"
	feedback.text = ""
	model.hide()
	slots.hide()
	letters.hide()
	replay.hide()
	again.show()
	next.text = "Personagens"
	next.grab_focus()


func _play_prompt() -> void:
	if not finished:
		prompt_requested.emit(LESSON[step_index]["voice"])


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _box(fill: Color, border: Color, radius: int, width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
