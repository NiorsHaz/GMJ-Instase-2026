class_name Deck
extends RefCounted

## The player's cards: hand, action queue and cooldown pile.
## It holds data only. The battle director decides when a card is used.

const FALLBACK_HAND_SIZE := 3
const DEFAULT_HAND_SIZE := 4
const FALLBACK_COOLDOWN := 2

## Emitted when a card enters or leaves the queue, or when the hand changes.
signal queue_changed

var hand: Array[ActionTile] = []
var queue: Array[ActionTile] = []
var cooldowns: Array[ActionTile] = []


func clear() -> void:
	hand.clear()
	queue.clear()
	cooldowns.clear()
	queue_changed.emit()


func setup(book: Bookstats, hand_size: int = DEFAULT_HAND_SIZE) -> void:
	## Builds the hand from the words of a book.
	## A hand_size of 0 or less puts every word of the book in the hand.
	clear()
	var words: Array[WordStats] = []
	if book != null:
		words = book.get_words()
		words.shuffle()
		words = words.slice(0, hand_size if hand_size > 0 else words.size())
	for word in words:
		var cooldown := word.cooldown
		if cooldown <= 0:
			cooldown = FALLBACK_COOLDOWN
		hand.append(ActionTile.new(word.name, Color.RED, word.damage, word.range, cooldown))
	while hand.size() < FALLBACK_HAND_SIZE:
		hand.append(ActionTile.new("Attack " + str(hand.size() + 1), Color.DODGER_BLUE, 1, 1, FALLBACK_COOLDOWN))


func add_tile(tile: ActionTile) -> void:
	if tile != null:
		hand.append(tile)


func queue_tile(hand_index: int) -> bool:
	if hand_index < 0 or hand_index >= hand.size():
		return false
	var tile := hand[hand_index]
	hand.remove_at(hand_index)
	queue.append(tile)
	queue_changed.emit()
	return true


func unqueue_tile(queue_index: int) -> bool:
	if queue_index < 0 or queue_index >= queue.size():
		return false
	var tile := queue[queue_index]
	queue.remove_at(queue_index)
	hand.append(tile)
	queue_changed.emit()
	return true


func take_queue() -> Array[ActionTile]:
	## Hands the queued cards out and empties the queue.
	var tiles: Array[ActionTile] = queue.duplicate()
	queue.clear()
	queue_changed.emit()
	return tiles


func retire(tile: ActionTile) -> void:
	## A used card goes to cooldown, or back to the hand.
	if tile == null:
		return
	if tile.cooldown_max > 0:
		tile.current_cooldown = tile.cooldown_max
		cooldowns.append(tile)
	else:
		hand.append(tile)


func tick_cooldowns() -> void:
	var i := cooldowns.size() - 1
	while i >= 0:
		var tile := cooldowns[i]
		tile.current_cooldown -= 1
		if tile.current_cooldown <= 0:
			tile.current_cooldown = 0
			hand.append(tile)
			cooldowns.remove_at(i)
		i -= 1
