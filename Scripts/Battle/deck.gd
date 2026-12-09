class_name Deck
extends RefCounted

## The player's cards: hand, draw pile, action queue and cooldown pile.
## It holds data only. The battle director decides when a card is used.
## The hand holds a few cards. The rest wait in the draw pile.
## A used card waits in the cooldown pile, then goes back to the draw pile.

const FALLBACK_HAND_SIZE := 3
const DEFAULT_HAND_SIZE := 4
const FALLBACK_COOLDOWN := 2

## Emitted when a card enters or leaves the queue, or when the hand changes.
signal queue_changed

var hand: Array[ActionTile] = []
var queue: Array[ActionTile] = []
var cooldowns: Array[ActionTile] = []
## Cards that wait to enter the hand.
var draw_pile: Array[ActionTile] = []
## How many cards the hand can hold.
var hand_size: int = DEFAULT_HAND_SIZE


func clear() -> void:
	hand.clear()
	queue.clear()
	cooldowns.clear()
	draw_pile.clear()
	queue_changed.emit()


func setup(book: Bookstats, wanted_hand_size: int = DEFAULT_HAND_SIZE) -> void:
	## Builds the draw pile from the words of a book, then fills the hand.
	## A hand size of 0 or less uses DEFAULT_HAND_SIZE.
	clear()
	if wanted_hand_size <= 0:
		wanted_hand_size = DEFAULT_HAND_SIZE
	hand_size = maxi(wanted_hand_size, 1)
	var words: Array[WordStats] = []
	if book != null:
		words = book.get_words()
		words.shuffle()
	for word in words:
		var cooldown := word.cooldown
		if cooldown <= 0:
			cooldown = FALLBACK_COOLDOWN
		draw_pile.append(ActionTile.new(word.name, Color.RED, word.damage, word.range, cooldown))
	while draw_pile.size() < FALLBACK_HAND_SIZE:
		draw_pile.append(ActionTile.new("Attack " + str(draw_pile.size() + 1), Color.DODGER_BLUE, 1, 1, FALLBACK_COOLDOWN))
	draw_hand()


func draw_hand() -> void:
	## Moves cards from the draw pile to the hand until the hand is full.
	if draw_pile.is_empty():
		return
	while hand.size() < hand_size and not draw_pile.is_empty():
		hand.append(draw_pile.pop_front())
	queue_changed.emit()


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
	## A used card goes to the cooldown pile, or back to the draw pile.
	if tile == null:
		return
	if tile.cooldown_max > 0:
		tile.current_cooldown = tile.cooldown_max
		cooldowns.append(tile)
	else:
		draw_pile.append(tile)


func tick_cooldowns() -> void:
	## A card whose cooldown ends goes back to the draw pile.
	var i := cooldowns.size() - 1
	while i >= 0:
		var tile := cooldowns[i]
		tile.current_cooldown -= 1
		if tile.current_cooldown <= 0:
			tile.current_cooldown = 0
			draw_pile.append(tile)
			cooldowns.remove_at(i)
		i -= 1
