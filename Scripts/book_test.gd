extends Control

## A reusable 2-page book. Flip with Next/Previous.
## Set `page_texts` to show custom text on each page (one entry per page).

@export var page_count: int = 4  # must be even
@export var page_texts: Array[String] = []

const PAGE_W := 320
const PAGE_H := 440

var current_spread := 0
var animating := false
var max_spread: int:
	get:
		return page_count / 2

var parchment: Texture2D

@onready var left_page: TextureRect = $Book/LeftPage
@onready var right_page: TextureRect = $Book/RightPage
@onready var flipper: TextureRect = $Book/Flipper
@onready var next_btn: Button = $UI/NextButton
@onready var prev_btn: Button = $UI/PrevButton
@onready var status: Label = $UI/Status

func _ready() -> void:
	#var file := FileAccess.open("res://Assets/Images/UI/parchment.jpg", FileAccess.READ)
	#if file != null:
		#var bytes := file.get_buffer(file.get_length())
		#file.close()
		#var img := Image.new()
		#img.load_jpg_from_buffer(bytes)
		#if img.get_width() > 0:
			#parchment = ImageTexture.create_from_image(img)
	#for p in [left_page, right_page, flipper]:
		#p.texture = parchment
		## Let mouse clicks pass through to the buttons.
		#p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	#mouse_filter = Control.MOUSE_FILTER_IGNORE
	#$Background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	#$Book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_pages()
	next_btn.pressed.connect(_on_next)
	prev_btn.pressed.connect(_on_prev)

func _update_pages() -> void:
	var i := current_spread * 2
	_set_page(left_page, i + 1)
	_set_page(right_page, i + 2)
	status.text = "Pages %d-%d of %d" % [i + 1, i + 2, page_count]
	prev_btn.disabled = current_spread == 0 or animating
	next_btn.disabled = current_spread >= max_spread - 1 or animating

func _set_page(rect: TextureRect, num: int) -> void:
	rect.modulate = Color.WHITE
	var label_text := "Page %d" % num
	if num - 1 < page_texts.size() and page_texts[num - 1] != "":
		label_text = page_texts[num - 1]
	rect.get_node("PageLabel").text = label_text

func _on_next() -> void:
	if animating or current_spread >= max_spread - 1:
		return
	animating = true
	_update_pages()
	var i := current_spread * 2
	flipper.position = Vector2(PAGE_W, 0)
	flipper.size = Vector2(PAGE_W, PAGE_H)
	flipper.pivot_offset = Vector2(0, PAGE_H / 2.0)
	flipper.modulate = Color.WHITE
	flipper.get_node("PageLabel").text = _page_label(i + 2)
	flipper.flip_h = false
	flipper.scale.x = 1.0
	flipper.visible = true
	right_page.visible = false

	var tw := create_tween()
	tw.tween_property(flipper, "scale:x", 0.0, 0.15)
	tw.tween_callback(func() -> void:
		flipper.get_node("PageLabel").text = _page_label(i + 3)
		flipper.flip_h = true
	)
	tw.tween_property(flipper, "scale:x", -1.0, 0.15)
	tw.tween_callback(func() -> void:
		flipper.visible = false
		flipper.flip_h = false
		flipper.scale.x = 1.0
		right_page.visible = true
		current_spread += 1
		animating = false
		_update_pages()
	)

func _on_prev() -> void:
	if animating or current_spread <= 0:
		return
	animating = true
	_update_pages()
	var i := current_spread * 2
	flipper.position = Vector2(0, 0)
	flipper.size = Vector2(PAGE_W, PAGE_H)
	flipper.pivot_offset = Vector2(PAGE_W, PAGE_H / 2.0)
	flipper.modulate = Color.WHITE
	flipper.get_node("PageLabel").text = _page_label(i + 1)
	flipper.flip_h = false
	flipper.scale.x = 1.0
	flipper.visible = true
	left_page.visible = false

	var tw := create_tween()
	tw.tween_property(flipper, "scale:x", 0.0, 0.15)
	tw.tween_callback(func() -> void:
		flipper.get_node("PageLabel").text = _page_label(i)
		flipper.flip_h = true
	)
	tw.tween_property(flipper, "scale:x", -1.0, 0.15)
	tw.tween_callback(func() -> void:
		flipper.visible = false
		flipper.flip_h = false
		flipper.scale.x = 1.0
		left_page.visible = true
		current_spread -= 1
		animating = false
		_update_pages()
	)

func _page_label(num: int) -> String:
	if num - 1 < page_texts.size() and page_texts[num - 1] != "":
		return page_texts[num - 1]
	return "Page %d" % num
