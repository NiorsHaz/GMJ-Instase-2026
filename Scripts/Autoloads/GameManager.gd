extends Node

## Run state shared by every scene: gold, owned words and the encounter.
## It is also the save: tutorial progress and the run live in a small file,
## so a player who comes back does not start the tutorial again.

signal gold_changed(gold: int)
signal words_changed

const SAVE_PATH := "user://run_save.cfg"

var gold := 0
var owned_word_ids: Array[int] = []
var tutorial_done := false
## True while a run is in progress and can be continued.
var run_active := false
var run_encounter := 0
var run_health := 0


func _ready() -> void:
	load_progress()


func reset_run(book: Bookstats = null) -> void:
	## Starts a new run. The book goes back to its starting words, because a
	## bought word lives in the book resource, which outlives a scene reload.
	gold = 0
	owned_word_ids.clear()
	if book != null:
		book.reset_words()
		owned_word_ids = book.word_ids.duplicate()
	gold_changed.emit(gold)
	words_changed.emit()


func begin_run(book: Bookstats = null) -> void:
	## A new run from the first fight. It replaces any saved run.
	reset_run(book)
	run_active = true
	run_encounter = 0
	run_health = 0
	save_progress()


func continue_run(book: Bookstats = null) -> bool:
	## Puts the saved words back into the book. False if there is no run to continue.
	if not run_active:
		return false
	if book != null:
		book.reset_words()
		for word_id in owned_word_ids:
			if not book.word_ids.has(word_id):
				book.word_ids.append(word_id)
	gold_changed.emit(gold)
	words_changed.emit()
	return true


func end_run() -> void:
	## The run is over (win or loss), so the next one starts from the beginning.
	run_active = false
	run_encounter = 0
	run_health = 0
	save_progress()


func finish_tutorial() -> void:
	tutorial_done = true
	save_progress()


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold)


func spend(amount: int) -> bool:
	if amount > gold:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true


func owns(word_id: int) -> bool:
	return word_id in owned_word_ids


func own(word: WordStats, book: Bookstats) -> void:
	## Gives a word to the player: it joins the run and the player's book.
	if word == null or owns(word.id):
		return
	owned_word_ids.append(word.id)
	if book != null and not book.word_ids.has(word.id):
		book.word_ids.append(word.id)
	words_changed.emit()


# ---------------------------------------------------------------
# SAVE
# ---------------------------------------------------------------
func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "tutorial_done", tutorial_done)
	config.set_value("run", "active", run_active)
	config.set_value("run", "gold", gold)
	config.set_value("run", "encounter", run_encounter)
	config.set_value("run", "health", run_health)
	config.set_value("run", "words", owned_word_ids)
	config.save(SAVE_PATH)


func load_progress() -> void:
	## Reads the save file. A missing or broken file means a fresh start.
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	tutorial_done = bool(config.get_value("progress", "tutorial_done", false))
	run_active = bool(config.get_value("run", "active", false))
	gold = int(config.get_value("run", "gold", 0))
	run_encounter = int(config.get_value("run", "encounter", 0))
	run_health = int(config.get_value("run", "health", 0))
	owned_word_ids.clear()
	for word_id in config.get_value("run", "words", []):
		owned_word_ids.append(int(word_id))


func delete_save() -> void:
	## Only for tests: forget the save file and the state in memory.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	tutorial_done = false
	run_active = false
	run_encounter = 0
	run_health = 0
	gold = 0
	owned_word_ids.clear()
