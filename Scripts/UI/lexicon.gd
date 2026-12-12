extends Control

const CATALOG_PATH := "res://Resources/Books/WordCatalog.tres"

@onready var book = $Book
@onready var back_btn: Button = $BackButton

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_btn.pressed.connect(_on_back)
	_populate_book()

func _populate_book() -> void:
	var catalog = load(CATALOG_PATH)
	var owned: Array = GameManager.owned_word_ids
	var texts: Array[String] = []
	var words = catalog.get("words") if catalog != null else null
	if words != null:
		for w in words:
			if owned.has(w.id):
				texts.append(w.name)
			else:
				texts.append("???")
	book.page_count = max(4, texts.size() if texts.size() % 2 == 0 else texts.size() + 1)
	book.page_texts = texts
	book._update_pages()

func _on_back() -> void:
	get_tree().change_scene_to_file("res://Scenes/UI/MainMenu.tscn")
