extends Node

## Run state shared by every scene: gold, owned words and the encounter.
## A run starts again from the menu, so nothing here survives the process.

signal gold_changed(gold: int)
signal words_changed

var gold := 0
var owned_word_ids: Array[int] = []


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
