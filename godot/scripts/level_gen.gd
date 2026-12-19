class_name LevelGen
extends RefCounted
## Procedural levels from hand-made chunks (port of genLevel/CH in the prototype).
## Chunk ops are recorded in local tile coords, randomly mirrored, then stamped left to right.
## Tiles: # solid · = one-way shelf · G hot grill · < > conveyor · C breakable crate · D gate bars.
## The floor top is row FL; the rat jumps about 5 tiles, so steps stay at 4 or less.

const FL := 23
const LR := 26
const MW := 600
const DOT := 46
const CODE := {"#": 35, ".": 46, "=": 61, "G": 71, "D": 68, "<": 60, ">": 62, "C": 67}

# name: [first level it can appear, themes allowed (empty = all)]
const CHUNKS := {
	"patrol": [1, []], "stairs": [1, []], "traps": [1, []], "pit": [1, []], "crates": [2, []],
	"grill": [2, ["cocina", "mercado"]], "shaft": [3, []], "fan": [3, []], "roach": [4, []], "tunnel": [4, []],
	"wind": [6, []], "conveyor": [6, ["almacen", "mercado"]], "cook": [7, []], "steam": [8, ["callejon", "cocina", "alcantarillas", "azotea"]],
}

var _ops: Array = []
var _g := PackedByteArray()
var _objs: Array = []
var _diff := 0.0


func _t(x: int, y: int, w: int, h: int, c := "#") -> void:
	_ops.append([x, y, w, h, c])


func _o(k: String, o: Dictionary) -> void:
	_ops.append([k, o])


## Builds one chunk into _ops and returns its width in tiles.
func _chunk(k: String, r: RandomNumberGenerator, d: float, th: Dictionary) -> int:
	match k:
		"patrol":
			var w := 18 + int(r.randf() * 4)
			_t(2, 19, 6, 1, "="); _o("burger", {"x": 4, "y": 18})
			_t(10, 22, 2, 1, "C"); _t(10, 21, 1, 1, "C")
			_o("worker", {"x": 14, "y": FL})
			if d > 0.3: _o("trap", {"x": 7, "y": FL})
			_o("burger", {"x": w - 3, "y": 22}); _o("lamp", {"x": w >> 1, "y": 4, "swing": r.randf() < 0.4})
			return w
		"stairs":
			_t(1, 19, 5, 1, "="); _t(6, 16, 5, 1, "="); _t(11, 13, 5, 1, "=")
			_o("burger", {"x": 13, "y": 12}); _o("burger", {"x": 8, "y": 22}); _o("trap", {"x": 4, "y": FL})
			if d > 0.1: _o("roach", {"x": 12, "y": 13})
			_o("lamp", {"x": 9, "y": 4, "swing": true})
			return 18
		"traps":
			for i in (3 if d > 0.3 else 2): _o("trap", {"x": 3 + i * 5, "y": FL})
			_t(2, 20, 3, 1, "="); _t(10, 20, 3, 1, "=")
			_o("burger", {"x": 5, "y": 20}); _o("burger", {"x": 11, "y": 19}); _o("lamp", {"x": 7, "y": 4, "flick": true})
			return 16
		"pit":
			var pw := 3 + int(r.randf() * (2 + d * 2))
			_t(4, FL, pw, LR - FL, "."); _o("burger", {"x": 4 + (pw >> 1), "y": 19})
			if d > 0.25: _t(5 + pw, 20, 3, 1, "=")
			_o("lamp", {"x": 4 + (pw >> 1), "y": 4, "flick": r.randf() < 0.3})
			return 10 + pw
		"crates":
			_t(3, 21, 2, 2); _t(9, 19, 3, 4); _o("burger", {"x": 10, "y": 18})
			_t(15, 22, 2, 1, "C"); _t(16, 21, 1, 1, "C")
			if d > 0.2: _o("trap", {"x": 13, "y": FL})
			_o("lamp", {"x": 10, "y": 4})
			return 20
		"grill":
			_t(4, FL, 8, 1, "G"); _t(3, 19, 3, 1, "="); _t(7, 16, 3, 1, "="); _t(11, 19, 3, 1, "=")
			_o("burger", {"x": 8, "y": 15}); _o("burger", {"x": 6, "y": 21}); _o("lamp", {"x": 8, "y": 4})
			return 16
		"shaft":
			var t := 6 if th.out else 2
			_t(2, t, 2, 20 - t); _t(7, t, 2, 20 - t)
			_o("burger", {"x": 5, "y": 13}); _o("burger", {"x": 5, "y": t + 3})
			if th.out: _o("burger", {"x": 3, "y": t - 1})
			_o("burger", {"x": 5, "y": 22}); _o("lamp", {"x": 10, "y": 4})
			return 11
		"fan":
			_o("fan", {"x": 3, "y": FL, "top": 5, "cyc": d > 0.2, "ow": 2})
			_t(7, 8, 6, 1, "="); _o("burger", {"x": 9, "y": 7}); _o("burger", {"x": 11, "y": 7}); _o("burger", {"x": 4, "y": 14})
			if d > 0.35: _o("roach", {"x": 8, "y": 8})
			_o("lamp", {"x": 10, "y": 3})
			return 15
		"roach":
			_t(1, 19, 6, 1, "="); _t(8, 16, 6, 1, "="); _t(15, 19, 5, 1, "=")
			_o("roach", {"x": 3, "y": 19}); _o("roach", {"x": 10, "y": 16}); _o("burger", {"x": 11, "y": 15}); _o("burger", {"x": 17, "y": 18})
			if d > 0.5: _o("worker", {"x": 12, "y": FL})
			_o("lamp", {"x": 11, "y": 4, "swing": true})
			return 20
		"tunnel":
			var t := 4 if th.out else 2
			_t(3, t, 12, 21 - t); _o("trap", {"x": 8, "y": FL})
			_o("burger", {"x": 5, "y": 22}); _o("burger", {"x": 11, "y": 22}); _o("burger", {"x": 1, "y": 20})
			_o("lamp", {"x": 1, "y": 4}); _o("lamp", {"x": 16, "y": 4, "flick": true})
			return 18
		"wind":
			_t(1, 19, 3, 1, "="); _t(4, 15, 4, 1, "="); _t(10, 15, 4, 1, "="); _t(16, 15, 3, 1, "="); _t(20, 13, 2, 3)
			_o("blower", {"x": 20, "y": 13, "h": 3, "dir": -1, "len": 19, "ow": 2})
			_o("burger", {"x": 12, "y": 14}); _o("burger", {"x": 17, "y": 14})
			if d > 0.4: _o("worker", {"x": 9, "y": FL})
			_o("lamp", {"x": 7, "y": 4})
			return 22
		"conveyor":
			_t(2, 19, 7, 1, ">"); _t(11, 16, 7, 1, "<")
			_o("burger", {"x": 6, "y": 18}); _o("burger", {"x": 13, "y": 15}); _o("trap", {"x": 10, "y": FL})
			_t(18, 20, 2, 1, "="); _o("lamp", {"x": 9, "y": 4, "swing": true})
			return 20
		"cook":
			_t(6, 19, 7, 4); _o("cook", {"x": 9, "y": 19}); _o("burger", {"x": 11, "y": 18})
			_t(1, 16, 4, 1, "="); _o("burger", {"x": 2, "y": 15}); _t(2, 20, 3, 1, "="); _t(14, 20, 2, 1, "=")
			_o("lamp", {"x": 9, "y": 4})
			return 17
		"steam":
			for i in 3: _o("steam", {"x": 3 + i * 5, "y": FL, "ph": i * 50})
			_t(5, 18, 2, 1, "="); _t(10, 18, 2, 1, "=")
			_o("burger", {"x": 3, "y": 20}); _o("burger", {"x": 13, "y": 19}); _o("burger", {"x": 8, "y": 21})
			_o("lamp", {"x": 8, "y": 4, "flick": true})
			return 17
	return 10


func _fill(x: int, y: int, w: int, h: int, c: String) -> void:
	var code: int = CODE[c]
	for j in range(maxi(y, 0), mini(y + h, LR)):
		for k in range(maxi(x, 0), mini(x + w, MW)):
			_g[j * MW + k] = code


func _put(k: String, o: Dictionary) -> void:
	var e := o.duplicate()
	e["k"] = k
	e["d"] = _diff
	_objs.append(e)


## Level 0: the hand-made tutorial. One lesson per stretch, each announced by a sign (see main.TUT), in the order
## a new player needs them: move, jump, hold to jump higher, run over a pit, trap, worker, wall climb, crate, gate.
func tutorial() -> Dictionary:
	_g = PackedByteArray()
	_g.resize(MW * LR)
	_g.fill(DOT)
	_objs = []
	_diff = 0.0
	_fill(0, FL, MW, LR - FL, "#")
	_fill(0, 0, MW, 2, "#")
	_fill(0, 0, 1, LR, "#")
	_put("spawn", {"x": 2, "y": FL})
	_put("sign", {"x": 5, "t": "move"}); _put("lamp", {"x": 7, "y": 4})
	_put("burger", {"x": 9, "y": 22}); _put("burger", {"x": 11, "y": 22})
	_put("sign", {"x": 15, "t": "jump"})  # a 2-tile step: a tap clears it
	_fill(19, 21, 3, 2, "#"); _put("burger", {"x": 20, "y": 20})
	_put("sign", {"x": 25, "t": "high"}); _put("lamp", {"x": 30, "y": 4})  # a 5-tile ledge: only a held jump reaches it
	_fill(29, 18, 4, 5, "#"); _put("burger", {"x": 30, "y": 17}); _put("burger", {"x": 31, "y": 17})
	_put("sign", {"x": 37, "t": "run"})  # 8 tiles: too far walking (~6), easy running (~10)
	_fill(41, FL, 8, LR - FL, "."); _put("burger", {"x": 44, "y": 19}); _put("lamp", {"x": 44, "y": 4, "flick": true})
	_put("sign", {"x": 53, "t": "trap"}); _put("trap", {"x": 57, "y": FL}); _put("burger", {"x": 61, "y": 22})
	_fill(65, 22, 1, 1, "#"); _fill(88, 22, 1, 1, "#")  # curbs keep the worker in his stretch
	_put("sign", {"x": 67, "t": "worker"}); _put("lamp", {"x": 79, "y": 4})
	_put("worker", {"x": 80, "y": FL})
	_fill(70, 19, 4, 1, "="); _put("burger", {"x": 71, "y": 18}); _put("burger", {"x": 84, "y": 22})
	_put("sign", {"x": 91, "t": "wall"}); _put("lamp", {"x": 97, "y": 4})  # a shaft: in from below, climb, out below
	_fill(94, 2, 2, 18, "#"); _fill(99, 2, 2, 18, "#")
	_put("burger", {"x": 97, "y": 22}); _put("burger", {"x": 97, "y": 13}); _put("burger", {"x": 97, "y": 6})
	_put("sign", {"x": 102, "t": "crate"}); _fill(105, 20, 3, 3, "#"); _fill(108, 22, 2, 1, "C")  # walk off the box onto the crates: the fall breaks them, and here they always hold a burger
	_put("sign", {"x": 113, "t": "gate"}); _put("lamp", {"x": 116, "y": 4})
	_fill(118, 2, 1, FL - 2, "D")
	_put("gate", {"x": 118, "top": 2, "need": 9})
	_put("end", {"x": 121})
	_fill(124, 0, 1, LR, "#")
	var w := 125
	var out := PackedByteArray()
	out.resize(w * LR)
	for y in LR:
		for k in w:
			out[y * w + k] = _g[y * MW + k]
	return {"g": out, "w": w, "objs": _objs}


## Returns {g: PackedByteArray (w*LR, row-major), w, objs}.
func generate(n: int, seed_: int) -> Dictionary:
	if n == 0:
		return tutorial()
	var tk := Themes.of_level(n)
	var th: Dictionary = Themes.T[tk]
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	_g = PackedByteArray()
	_g.resize(MW * LR)
	_g.fill(DOT)
	_objs = []
	_diff = clampf((n - 1) / 20.0, 0.0, 1.0)
	var diff := _diff
	_fill(0, FL, MW, LR - FL, "#")
	if not th.out:
		_fill(0, 0, MW, 2, "#")
	_fill(0, 0, 1, LR, "#")
	_put("spawn", {"x": 2, "y": FL})
	_put("lamp", {"x": 5, "y": 4})
	var top := 0 if th.out else 2
	var x := 9
	if n % 5 != 0:
		var pool: Array = []
		for k in CHUNKS:
			var allowed: Array = CHUNKS[k][1]
			if CHUNKS[k][0] <= n and (allowed.is_empty() or allowed.has(tk)):
				pool.append(k)
		var last := ""
		var per := 7 + mini(7, n >> 1)
		for c in per:
			var k: String = pool[int(r.randf() * pool.size())]
			while k == last and pool.size() > 1:
				k = pool[int(r.randf() * pool.size())]
			last = k
			_ops = []
			var w := _chunk(k, r, diff, th)
			var m := r.randf() < 0.5
			for op in _ops:
				if op[0] is int:
					var tx: int = op[0]
					var c2: String = op[4]
					if m:
						tx = w - tx - op[2]
						c2 = "<" if c2 == ">" else (">" if c2 == "<" else c2)
					_fill(x + tx, op[1], op[2], op[3], c2)
				else:
					var o: Dictionary = op[1].duplicate()
					if m:
						o.x = w - o.x - o.get("ow", 1)
						if o.has("dir"):
							o.dir = -o.dir
					o.x += x
					_put(op[0], o)
			x += w + 1
		var nb := 0
		for o in _objs:
			if o.k == "burger":
				nb += 1
		_fill(x + 4, top, 1, FL - top, "D")
		_put("gate", {"x": x + 4, "top": top, "need": maxi(1, ceili(nb * (0.5 + 0.2 * diff)))})
		_put("lamp", {"x": x + 2, "y": 4})
		_put("end", {"x": x + 7})
		x += 12
	else:
		var a := x
		var b: Dictionary = BOSSES_FOR(n)
		_put("agate", {"x": a + 1, "top": top})
		_fill(a + 4, 19, 4, 1, "="); _fill(a + 23, 19, 4, 1, "=")
		_put("boss", {"x": a + 20, "y": FL, "ax0": a + 2, "ax1": a + 29, "name": b.name, "kind": b.kind, "hp": 2 + int(n / 10.0)})
		_fill(a + 29, top, 1, FL - top, "D")
		_put("gate", {"x": a + 29, "top": top, "need": 0, "boss": true})
		_put("lamp", {"x": a + 8, "y": 4, "swing": true}); _put("lamp", {"x": a + 15, "y": 4}); _put("lamp", {"x": a + 22, "y": 4, "swing": true})
		_put("end", {"x": a + 32})
		x += 44
	_fill(x, 0, 1, LR, "#")
	var w := x + 1
	var out := PackedByteArray()
	out.resize(w * LR)
	for y in LR:
		for k in w:
			out[y * w + k] = _g[y * MW + k]
	# self-check: every burger sits in open air, every level has an end
	for o in _objs:
		if o.k == "burger":
			assert(out[o.y * w + o.x] == DOT or out[o.y * w + o.x] == CODE["="], "burger inside a wall")
	assert(_objs.any(func(o): return o.k == "end"), "level without an end")
	return {"g": out, "w": w, "objs": _objs}


static func BOSSES_FOR(n: int) -> Dictionary:
	return Themes.BOSSES[(n / 5 - 1) % Themes.BOSSES.size()]
