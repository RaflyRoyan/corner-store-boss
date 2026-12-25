class_name SafeArea
extends RefCounted
## Jarak aman dari kamera depan dan bilah navigasi, dalam satuan viewport.


## `safe` dan `window` dalam piksel layar; `view` adalah ukuran viewport setelah diregangkan.
static func margins(safe: Rect2, window: Rect2, view: Vector2) -> Dictionary:
	if not safe.has_area() or not window.has_area():
		return {"left": 0, "top": 0, "right": 0, "bottom": 0}
	var unit := view / window.size
	var before := (safe.position - window.position) * unit
	var after := (window.end - safe.end) * unit
	return {
		"left": maxi(0, ceili(before.x)), "top": maxi(0, ceili(before.y)),
		"right": maxi(0, ceili(after.x)), "bottom": maxi(0, ceili(after.y)),
	}


## Di komputer, area aman menghitung taskbar dan bukan jendela, jadi diabaikan.
static func current(view: Vector2) -> Dictionary:
	if not OS.has_feature("mobile"):
		return margins(Rect2(), Rect2(), view)
	return margins(Rect2(DisplayServer.get_display_safe_area()),
			Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size()), view)
