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
var selected_player: PlayersStats = null


func _ready() -> void:
	load_progress()


func reset_run(book: Bookstats = null) -> void:
	gold = 0
	owned_word_ids.clear()

	if selected_player != null:
		selected_player = selected_player.duplicate(true)
		selected_player.gold = 0
		selected_player.pv = selected_player.pv_max

		if book == null:
			book = selected_player.book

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

	if selected_player != null:
		selected_player.gold = gold

	gold_changed.emit(gold)

func spend(amount: int) -> bool:
	if amount < 0 or amount > gold:
		return false

	gold -= amount

	if selected_player != null:
		selected_player.gold = gold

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
	## Session only: state lives in memory, nothing is written to disk.
	pass


func load_progress() -> void:
	## Session only: a fresh session starts with no saved state.
	pass


func delete_save() -> void:
	## Forget the state in memory.
	tutorial_done = false
	run_active = false
	run_encounter = 0
	run_health = 0
	gold = 0
	owned_word_ids.clear()
