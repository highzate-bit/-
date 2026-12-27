extends RefCounted
# World-space paper debris. No independent clock, RNG or gameplay writes.
const INK := Color("#0a1924")
const JADE := Color("#8ec6c0")
const PAPER := Color("#efe9d7")
const OCHRE := Color("#e2b074")
const LIFE := [.34, .46, .68, .82]
const PIECES := [4, 6, 10, 14]
const SPAN := [27., 38., 56., 77.]
const SKIM_LIFE := .14
var _folds: Array[Dictionary] = []
var _strokes: Array[Dictionary] = []

func reset() -> void:
	_folds.clear()
	_strokes.clear()

func tick(d: float) -> void:
	for i in range(_folds.size()-1, -1, -1):
		var e := _folds[i]
		e.age += d
		if e.age >= e.life: _folds.remove_at(i)
	for i in range(_strokes.size()-1, -1, -1):
		var e := _strokes[i]
		e.age += d
		if e.age >= SKIM_LIFE: _strokes.remove_at(i)

func shatter(p: Vector2, rank: int, defeated: bool = true) -> void:
	rank = clampi(rank, 0, 3)
	# A new formation must not displace a boss's last fold.
	if _folds.size() >= 8:
		var slot := 0
		for i in range(1, _folds.size()):
			if _folds[i].rank < _folds[slot].rank: slot = i
		if _folds[slot].rank > rank: return
		_folds.remove_at(slot)
	_folds.append({p=p, rank=rank, age=0., life=LIFE[rank], defeated=defeated,
		seed=fposmod(p.x*.27 + p.y*.17, TAU)})

func skim(p: Vector2, pilot: Vector2) -> void:
	# Only the first glint of a dense cluster. Keep its world position fixed.
	if not _strokes.is_empty() and _strokes.back().age < .036: return
	var normal := pilot.direction_to(p)
	if normal.is_zero_approx(): return
	if _strokes.size() >= 3: _strokes.pop_front()
	_strokes.append({p=pilot + normal*19., n=normal, age=0.})

func paint(b) -> void:
	var low: bool = b.visual_fx_low
	var pilot: Vector2 = b.pilot
	for e in _folds:
		var u: float = e.age / e.life
		if e.defeated:
			_break_apart(b, e, u, low, pilot)
		else:
			_depart(b, e, u, low)
	for e in _strokes:
		var u: float = e.age / SKIM_LIFE
		var n: Vector2 = e.n
		var tangent := n.orthogonal()
		var p: Vector2 = e.p + n*(6.*u)
		var reach := tangent*(7. + 5.*u)
		# Skip the whole glint if the moving core approaches either end.
		var nearest := Geometry2D.get_closest_point_to_segment(pilot, p-reach, p+reach)
		if nearest.distance_squared_to(pilot) < 15.*15.: continue
		var fade := (1.-u)*.88
		b.draw_line(p-reach, p+reach, Color(JADE, fade), 1.1, true)
		if not low:
			var q := p + n*2.5
			b.draw_line(q-tangent*4., q+tangent*2., Color(PAPER, fade), .85, true)

func _break_apart(c: Control, e: Dictionary, u: float, low: bool, pilot: Vector2) -> void:
	var p: Vector2 = e.p
	var rank: int = e.rank
	var spread: float = SPAN[rank]
	var seed: float = e.seed
	var fade := 1. - smoothstep(.08, .99, u)
	if fade < .01: return
	var push := 1. - pow(1.-u, 3.)
	# A dry cut opens out across the silhouette, not a luminous blast.
	if u < .48:
		var slash := Vector2.from_angle(.16*sin(seed))
		var span := slash * spread * (.45 + .94*push)
		var a := 1. - u/.48
		c.draw_line(p-span, p+span, Color(INK, a*.78), a*(3.+rank), true)
		c.draw_line(p-span*.9, p+span*.72, Color(PAPER, a*.86), 1., true)
		if not low and rank >= 1:
			c.draw_line(p-span*.36+Vector2(0,3), p+span, Color(OCHRE, a*.7), 1., true)
	var count: int = PIECES[rank]
	if low: count /= 2
	for j in count:
		var phase := seed + j*2.4
		var dir := Vector2.from_angle(seed + j*TAU/count + .19*sin(phase))
		var d := spread * (.21 + .8*push) * (.86 + .17*sin(phase*1.8))
		var q := p + dir*Vector2(1., .62)*d
		q.y += u*u*(7.+rank*4.)
		if q.distance_squared_to(pilot) < 32.*32.: continue
		var axis := dir.rotated(.19 + u*1.8*cos(phase))
		var half := (4.8 + rank*1.46 + sin(phase))*(1.-.51*u)
		var tip := q + axis*half
		var tail := q - axis*half
		var vein := axis.orthogonal()*half*(.22 + .27*absf(cos(phase+u*5.)))
		var tint := OCHRE if rank >= 1 and j%5 == 0 else (PAPER if j%2 else JADE)
		# Two non-degenerate triangular faces sharing a crease.
		c.draw_colored_polygon(PackedVector2Array([tail, q+vein, tip]), Color(tint, fade*.88))
		if not low:
			c.draw_colored_polygon(PackedVector2Array([tail, tip, q-vein*.68]), Color(INK, fade*.87))
			if j%2 == 0 and u < .38:
				c.draw_line(q-dir*half, q-dir*half*2.6, Color(JADE, .5*(1.-u/.38)), .8, true)

func _depart(c: Control, e: Dictionary, u: float, low: bool) -> void:
	# Surviving a timer leaves lifting brush marks instead of a kill burst.
	var spread: float = SPAN[e.rank]
	var center: Vector2 = e.p - Vector2(0, u*spread*.71)
	for j in (2 if low else 3):
		var scale := 1. - .21*j
		var p := center + Vector2(0, j*7.)
		var end := Vector2(spread*(.35+.32*u)*scale, 5.+7.*u)
		var tint := Color(JADE, scale*(1.-u)*.69)
		c.draw_line(p, p-end, tint, 1.25, true)
		c.draw_line(p, p+Vector2(end.x,-end.y), tint, 1.25, true)
