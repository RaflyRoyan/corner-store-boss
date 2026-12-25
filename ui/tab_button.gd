class_name TabButton
extends BigButton
## Tab daftar belanja. Tanda panah berarti ada yang bisa dibeli; tanda seru
## berarti ada saran karena toko penuh.

var marked := false
var advised := false

var _beat := 0.0
var _badge := ShopArt.Part.new(_paint_badge)


func _init(title: String) -> void:
	super()
	text = title
	size_flags_horizontal = SIZE_EXPAND_FILL
	theme_type_variation = "Tab"
	add_child(_badge)
	_badge.hide()
	resized.connect(func() -> void: _badge.position = Vector2(size.x - 26, 24))
	set_process(false)


func select(value: bool) -> void:
	Parts.set_variation(self, "TabOn" if value else "Tab")


func mark(affordable: bool, advice: bool) -> void:
	if marked == affordable and advised == advice:
		return
	marked = affordable
	advised = advice
	_badge.visible = marked or advised
	_badge.scale = Vector2.ONE
	_badge.queue_redraw()
	set_process(advised)


func _process(delta: float) -> void:
	_beat += delta
	_badge.scale = Vector2.ONE * (1.0 + 0.16 * sin(_beat * 7.0))


func _paint_badge(ci: ShopBrush) -> void:
	ShopArt.oval(ci, Vector2.ZERO, Vector2(17, 17), ShopTheme.RED if advised else ShopTheme.YELLOW, 3.0)
	if advised:
		ShopArt.text(ci, "!", Vector2.ZERO, 28, ShopTheme.CREAM)
	else:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -10), Vector2(9, 1), Vector2(4, 1), Vector2(4, 9),
				Vector2(-4, 9), Vector2(-4, 1), Vector2(-9, 1)]), ShopTheme.GREEN)
