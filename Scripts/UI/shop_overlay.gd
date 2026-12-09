class_name ShopOverlay
extends CanvasLayer

## A shop between two fights. It sells three words from the catalog for gold.
## A bought word goes into the run and into the player's book at once.

signal closed

const OFFER_COUNT := 3
const PANEL_SIZE := Vector2(1000, 440)
const CARD_SIZE := Vector2(280, 250)

const PANEL_COLOR := Color(0.1, 0.09, 0.08, 0.98)
const PANEL_BORDER := Color(0.72, 0.6, 0.38)
const INK := Color(0.94, 0.9, 0.81)
const GOLD := Color(0.95, 0.79, 0.35)
const CARD_COLOR := Color(0.17, 0.16, 0.14)
const CARD_BOUGHT := Color(0.11, 0.11, 0.1)

var catalog: WordDatabases
var book: Bookstats

var _offers: Array[WordStats] = []
var _buttons: Dictionary = {}
var _cards: Dictionary = {}
var _gold_label: Label
var _message: Label


static func open(parent: Node, p_catalog: WordDatabases, p_book: Bookstats) -> ShopOverlay:
	## Builds the shop, shows it, and returns it. Wait for `closed` before going on.
	var shop := ShopOverlay.new()
	shop.catalog = p_catalog
	shop.book = p_book
	shop.layer = 20
	parent.add_child(shop)
	return shop


func _ready() -> void:
	_pick_offers()
	_build()


# ---------------------------------------------------------------
# BUILD
# ---------------------------------------------------------------
func _build() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var panel := Panel.new()
	panel.position = (screen - PANEL_SIZE) / 2.0
	panel.size = PANEL_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = PANEL_BORDER
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var title := _label("WORDS FOR SALE", 30, GOLD)
	title.position = Vector2(18, 12)
	title.size = Vector2(PANEL_SIZE.x - 36, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)

	_gold_label = _label("", 22, INK)
	_gold_label.position = Vector2(18, 12)
	_gold_label.size = Vector2(200, 30)
	panel.add_child(_gold_label)

	var hint := _label("Each word goes into your book and into the next fight.", 16, INK)
	hint.position = Vector2(18, 52)
	hint.size = Vector2(PANEL_SIZE.x - 36, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(hint)

	var row := HBoxContainer.new()
	row.position = Vector2(18, 92)
	row.size = Vector2(PANEL_SIZE.x - 36, CARD_SIZE.y)
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(row)

	for word in _offers:
		var card := _make_card(word)
		row.add_child(card)
	if _offers.is_empty():
		var empty := _label("Nothing left to sell. The book has every word.", 20, INK)
		empty.size = Vector2(CARD_SIZE.x * 2.0, 30)
		row.add_child(empty)

	_message = _label("", 18, GOLD)
	_message.position = Vector2(18, PANEL_SIZE.y - 76)
	_message.size = Vector2(PANEL_SIZE.x - 36, 26)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(_message)

	var continue_button := Button.new()
	continue_button.text = "Continue"
	continue_button.custom_minimum_size = Vector2(180, 42)
	continue_button.position = Vector2(PANEL_SIZE.x - 198, PANEL_SIZE.y - 52)
	continue_button.pressed.connect(_on_continue)
	panel.add_child(continue_button)

	_refresh_gold()


func _make_card(word: WordStats) -> Panel:
	var card := Panel.new()
	card.custom_minimum_size = CARD_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.border_color = PANEL_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", style)

	var name_label := _label(word.name, 26, INK)
	name_label.position = Vector2(12, 12)
	name_label.size = Vector2(CARD_SIZE.x - 24, 32)
	card.add_child(name_label)

	var line := _label("Damage : %d\nRange : %d\nCooldown : %d" % [word.damage, word.range, word.cooldown], 18, INK)
	line.position = Vector2(12, 56)
	line.size = Vector2(CARD_SIZE.x - 24, 78)
	card.add_child(line)

	var desc := _label(word.desc, 14, Color(0.8, 0.76, 0.68))
	desc.position = Vector2(12, 140)
	desc.size = Vector2(CARD_SIZE.x - 24, 40)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(desc)

	var price := _label("%d gold" % word.buying_price, 20, GOLD)
	price.position = Vector2(12, 188)
	price.size = Vector2(CARD_SIZE.x - 24, 24)
	card.add_child(price)

	var buy := Button.new()
	buy.text = "Buy"
	buy.position = Vector2(12, 214)
	buy.size = Vector2(CARD_SIZE.x - 24, 28)
	buy.pressed.connect(_on_buy.bind(word))
	card.add_child(buy)

	_buttons[word.id] = buy
	_cards[word.id] = card
	return card


# ---------------------------------------------------------------
# BUYING
# ---------------------------------------------------------------
func _pick_offers() -> void:
	## Three words the player does not own yet, in a random order.
	_offers.clear()
	if catalog == null:
		push_warning("Shop : no word catalog.")
		return
	var pool: Array[WordStats] = []
	for word in catalog.find_all():
		if GameManager.owns(word.id):
			continue
		pool.append(word)
	pool.shuffle()
	for i in mini(OFFER_COUNT, pool.size()):
		_offers.append(pool[i])


func _on_buy(word: WordStats) -> void:
	if word == null:
		return
	if not GameManager.spend(word.buying_price):
		_message.text = "Not enough gold."
		return
	GameManager.own(word, book)
	_message.text = "%s is yours." % word.name
	var card: Panel = _cards.get(word.id)
	if card != null:
		var style := StyleBoxFlat.new()
		style.bg_color = CARD_BOUGHT
		style.border_color = Color(0.35, 0.33, 0.3)
		style.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", style)
	var buy: Button = _buttons.get(word.id)
	if buy != null:
		buy.text = "Bought"
		buy.disabled = true
	_refresh_gold()


func _refresh_gold() -> void:
	_gold_label.text = "Gold : %d" % GameManager.gold
	for id in _buttons:
		var buy: Button = _buttons[id]
		if buy == null or buy.disabled:
			continue
		var word := _find_offer(id)
		if word != null:
			buy.disabled = GameManager.gold < word.buying_price


func _find_offer(word_id: int) -> WordStats:
	for word in _offers:
		if word.id == word_id:
			return word
	return null


func _on_continue() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_continue()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------
# HELPERS
# ---------------------------------------------------------------
func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
