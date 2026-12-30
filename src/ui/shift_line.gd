class_name ShiftLine
extends Control
## The whole shift on one line: work, exits, overtime. The current stretch fills up as time goes by.
const OPEN := 30.0                 # the last stretch has no end: this is only how long it looks
var t := 0.0
var on := false                    # false while barricading: nothing has started


func set_to(time: float, started: bool) -> void:
	if absf(time - t) > 0.2 or started != on:
		t = time
		on = started
		queue_redraw()


func _draw() -> void:
	var total := OPEN
	for g in Balance.STAGES:
		total += g.secs if g.secs != INF else 0.0
	var now := Balance.stage_at(t) if on else -1
	var gap := 4.0
	var x := 0.0
	for i in Balance.STAGES.size():
		var g := Balance.STAGES[i]
		var secs: float = OPEN if g.secs == INF else g.secs
		var wide := (size.x + gap) * secs / total - gap
		var col := Ui.GREEN if g.exit else (Ui.BLUE if g.up == 0 else Ui.AMBER)
		draw_rect(Rect2(x, 0, wide, size.y), Color(col, 0.22))
		if i < now or i == now and g.secs == INF:
			draw_rect(Rect2(x, 0, wide, size.y), Color(col, 0.55 if i < now else 1.0))
		elif i == now:
			draw_rect(Rect2(x, 0, wide * clampf((t - Balance.starts_at(i)) / secs, 0.0, 1.0), size.y), col)
		x += wide + gap
