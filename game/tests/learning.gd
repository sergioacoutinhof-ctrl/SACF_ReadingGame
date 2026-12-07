extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var learning = game.learning
	var prompts: Array[AudioStream] = []
	learning.prompt_requested.connect(func(clip: AudioStream): prompts.append(clip))
	var starting_cursor: int = game.content.cursor
	game.content.profile_path = "user://tests/learning-%d.json" % OS.get_process_id()
	assert(game.content.set_pin("173824"))
	assert(game.selected_activity == game.PLAY, "A Corrida continua selecionada ao abrir o jogo.")
	game._handle_press(_screen_position(game._activity_rect(game.LEARN).get_center()))
	game._handle_press(_screen_position(game._character_rect(1).get_center()))
	await process_frame
	assert(game.mode == game.LEARN and learning.visible)
	assert(learning.guide.texture == game.sprites[1])
	assert(learning.word == "SOL" and learning.filled == 2)
	assert(learning.model.visible and learning.slot_labels[2].text.is_empty())
	assert(prompts.size() == 1 and prompts[0].get_length() > 0.0)

	# A demonstração e o botão de áudio respondem ao fluxo real de toque do Godot.
	_touch(learning.replay)
	assert(prompts.size() == 2 and prompts[0] == prompts[1])
	assert(game.sound.prompt.stream == prompts[1])
	_touch(_letter_button(learning.letters, "T"))
	assert(learning.filled == 2 and not learning.next.visible)
	assert(learning.feedback.text == "Tente outra letra.")
	_touch(_letter_button(learning.letters, "L"))
	assert(learning.filled == 3 and learning.next.text == "Começar")
	await process_frame
	_touch(learning.next)
	await process_frame

	assert(learning.word == "BOLA" and learning.filled == 0 and learning.model.visible)
	var first_choice: Button = learning.letters.get_child(0)
	game._process(90.0)
	assert(learning.word == "BOLA" and learning.filled == 0 and learning.letters.get_child(0) == first_choice)
	assert(game.no_response_count == 0 and game.wrong_choice_count == 0)

	game._request_parent()
	assert(game.parents.is_open and not learning.visible and not game.sound.prompt.playing)
	game.parents._cancel_pin()
	assert(learning.visible and learning.word == "BOLA" and learning.filled == 0)
	_complete_word(learning, "BOLA")
	await process_frame
	_touch(learning.next)
	await process_frame

	assert(learning.word == "PATO" and learning.filled == 1 and not learning.model.visible)
	assert(learning.slot_labels[0].text == "P" and learning.slot_labels[1].text.is_empty())
	_complete_word(learning, "ATO")
	await process_frame
	_touch(learning.next)
	await process_frame

	assert(learning.word == "GATO" and learning.filled == 0 and not learning.model.visible)
	for label: Label in learning.slot_labels:
		assert(label.text.is_empty())
	_complete_word(learning, "GATO")
	assert(learning.next.text == "Concluir")
	await process_frame
	_touch(learning.next)
	await process_frame

	assert(learning.finished and learning.again.visible and not learning.replay.visible)
	assert(game.content.cursor == starting_cursor, "O modo Aprender não deve consumir palavras da Corrida.")
	assert(prompts.size() == 5)
	_touch(learning.again)
	await process_frame
	assert(learning.word == "BOLA" and not learning.finished)
	game._return_from_learning()
	game._handle_press(_screen_position(game._activity_rect(game.PLAY).get_center()))
	game._handle_press(_screen_position(game._character_rect(1).get_center()))
	assert(game.mode == game.PLAY and not learning.visible and game.words.size() == 6)
	DirAccess.remove_absolute(game.content.profile_path)
	game.free()
	print("LEARNING_OK: demonstração, toque, áudio, pistas decrescentes, ausência de cronômetro, pausa e retorno à corrida")
	quit()


func _complete_word(learning: Control, answer: String) -> void:
	for letter in answer:
		_touch(_letter_button(learning.letters, letter))
	assert(learning.filled == learning.word.length() and learning.next.visible)


func _letter_button(row: HBoxContainer, letter: String) -> Button:
	for choice: Button in row.get_children():
		if choice.text == letter:
			return choice
	return null


func _screen_position(design: Vector2) -> Vector2:
	var size := root.get_visible_rect().size
	var reference := Vector2(1280, 720)
	var factor := minf(size.x / reference.x, size.y / reference.y)
	return (size - reference * factor) / 2.0 + design * factor


func _touch(button: Button) -> void:
	assert(button != null and button.is_visible_in_tree())
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = pressed
		touch.position = button.get_global_rect().get_center()
		root.push_input(touch, true)
