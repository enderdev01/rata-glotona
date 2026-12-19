class_name Level
extends RefCounted
## A loaded level: tile grid, object lists, and its pre-rendered art (port of loadLevel in the prototype).

const TS := 12
const FL := 23
const LR := 26
const WMAX := 640  # widest play area (about 21:9); background textures are built this wide
const H := 270
const C_DOT := 46
const C_HASH := 35
const C_EQ := 61
const C_G := 71
const C_D := 68
const C_LT := 60
const C_GT := 62
const C_C := 67

var n := 1
var i := 0
var tk := "cocina"
var th: Dictionary
var w := 0
var h := LR
var g := PackedByteArray()
var seed_ := 0
var pw := 0
var ph := 0
var end_x := 0.0
var spawn := Vector2(36, FL * TS)
var eaten := 0
var kills := 0
var heal := 0
var total := 0
var time := 0
var rp: Px.Ramp
var rf: Px.Ramp
var rm: Px.Ramp
var rn: Px.Ramp

var objs: Array = []  # raw generator objects (actors are created by the game)
var burgers: Array = []
var traps: Array = []
var lamps: Array = []
var fans: Array = []
var blowers: Array = []
var steams: Array = []
var gates: Array = []
var agate = null
var boss_def = null
var hot: Array = []
var belts: Array = []
var crates: Array = []
var pits: Array = []  # [{x0, x1}] open floor spans, in px
var decals: Array = []
var signs: Array = []  # tutorial signs: {x, t}
var shots: Array = []
var drops: Array = []
var fires: Array = []
var waves: Array = []
var workers: Array = []
var cooks: Array = []
var roaches: Array = []
var boss = null

var tiles: ImageTexture
var layers: Array = []  # [{tex, f, lights}]
var fg: ImageTexture
var mist: Array = []
var shafts: Array = []
var bga: Array = []
var bgp: Array = []
var moths: Array = []
var car = null


static func is_s(c: int) -> bool:
	return c == C_HASH or c == C_G or c == C_D or c == C_LT or c == C_GT or c == C_C


func tile(x: int, y: int) -> int:
	if x < 0 or x >= w:
		return C_HASH
	if y < 0:
		var c0 := g[x]
		return c0 if is_s(c0) else C_DOT  # solid columns continue above the map: no climbing over a gate
	if y >= h:
		return g[(h - 1) * w + x]  # the bottom row continues below, so pits are open
	return g[y * w + x]


func set_tile(x: int, y: int, c: int) -> void:
	g[y * w + x] = c


func load_level(n_: int, s: int) -> void:
	n = n_
	seed_ = s
	tk = Themes.of_level(n)
	th = Themes.T[tk]
	i = Themes.ORDER.find(tk)
	var gen := LevelGen.new().generate(n, s)
	g = gen.g
	w = gen.w
	objs = gen.objs
	pw = w * TS
	ph = h * TS
	end_x = pw
	rp = Px.Ramp.new(th.D, th.M, th.F)
	rf = Px.Ramp.new(th.far[0], th.far[1], th.far[2])
	rm = Px.Ramp.new(th.mid[0], th.mid[1], th.mid[2])
	rn = Px.Ramp.new(th.near[0], th.near[1], th.near[2])
	for o in objs:
		var px: float = o.x * TS
		var py: float = o.get("y", 0) * TS
		match o.k:
			"spawn": spawn = Vector2(px, py)
			"burger": burgers.append({"x": px + 1, "y": py + 2, "ph": o.x * 0.7, "got": false})
			"trap": traps.append({"x": px, "y": py, "snap": 0})
			"lamp":
				var li := lamps.size()
				var lc: Array = th.lamps[1 + ((li >> 2) % (th.lamps.size() - 1)) if li % 4 == 3 else 0]
				lamps.append({"col": Themes.c8(lc), "ax": px + 6, "ay": 0.0 if th.out else 24.0, "y0": py + 6, "swing": o.get("swing", false), "flick": o.get("flick", false),
					"ph": o.x * 1.7, "len": 60.0, "lx": px + 6, "ly": py + 6, "ang": PI / 2, "off": false})
			"fan": fans.append({"x": px, "y": py, "w": 24, "top": o.top * TS, "cyc": o.cyc, "t": (o.x * 37) % 320, "on": true, "spin": 0.0, "inside": false})
			"blower":
				blowers.append({"x": px, "y": py, "h": o.h * TS, "dir": o.dir, "zx": px - o.len * TS if o.dir < 0 else px + 2 * TS, "zy": py - 2 * TS,
					"zw": o.len * TS, "zh": (o.h + 2) * TS, "t": (o.x * 53) % 260, "on": true, "spin": 0.0, "force": 0.9 + 0.4 * o.d})
			"steam": steams.append({"x": px, "y": py, "ph": o.ph + o.x * 3})
			"gate": gates.append({"tx": o.x, "x": px, "top": o.top, "need": o.need, "boss": o.get("boss", false), "open": false, "a": 0.0, "bump": -999})
			"agate": agate = {"tx": o.x, "x": px, "top": o.top, "open": true, "a": 1.0}
			"end": end_x = px
			"sign": signs.append({"x": px + 6, "t": o.t})
			"boss": boss_def = o
	for y in h:
		for x in w:
			var c := g[y * w + x]
			if c == C_C:
				crates.append({"tx": x, "ty": y, "broken": false})
			if is_s(tile(x, y - 1)):
				continue
			if c == C_G:
				hot.append({"x": x * TS, "y": y * TS})
			elif c == C_LT or c == C_GT:
				belts.append({"x": x * TS, "y": y * TS, "dir": 1 if c == C_GT else -1})
	var px0 := -1
	for x in w:
		var open := tile(x, FL) == C_DOT
		if open and px0 < 0:
			px0 = x
		elif not open and px0 >= 0:
			pits.append({"x0": px0 * TS, "x1": x * TS})
			px0 = -1
	for lp in lamps:
		var yy: float = lp.y0
		while yy < ph and not is_s(tile(int(lp.ax / TS), int(yy / TS))):
			yy += 3
		lp.len = yy - lp.y0
	total = burgers.size()
	tiles = ImageTexture.create_from_image(LevelArt.render_tiles(self))
	var bg := LevelArt.bg_layers(self)
	layers = bg.layers
	fg = bg.fg
	var r := RandomNumberGenerator.new()
	r.seed = s + 5
	for k in 10:
		mist.append({"x": r.randf() * pw, "y": ph * 0.45 + r.randf() * ph * 0.45, "rx": 60 + r.randf() * 90, "ry": 12 + r.randf() * 15, "sp": 0.06 + r.randf() * 0.15})
	if th.shafts:
		for k in 6:
			shafts.append({"x": r.randf() * (WMAX + (pw - WMAX) * 0.3), "w": 12 + r.randf() * 27, "sk": 45 + r.randf() * 75, "ph": r.randf() * 6})
	# background life: fans, smoke, blinking beacons, moths at lamps, a passing car
	var mw := WMAX + (pw - WMAX) * 0.4
	var fw := WMAX + (pw - WMAX) * 0.15
	if th.fans:
		var x := r.randf() * 200
		while x < mw:
			bga.append({"k": "fan", "x": x, "y": 40 + r.randf() * 90, "f": 0.4, "r": int(8 + r.randf() * 5), "sp": 0.06 + r.randf() * 0.12})
			x += 220 + r.randf() * 260
	if th.smoke:
		var x := r.randf() * 150
		while x < fw:
			bga.append({"k": "smoke", "x": x, "y": (110 + r.randf() * 70) if th.out else 56.0, "f": 0.15})
			x += 160 + r.randf() * 200
	var bx := r.randf() * 120
	while bx < mw:
		var bc: Array = th.beacon[int(r.randf() * th.beacon.size())]
		bga.append({"k": "beacon", "x": bx, "y": 30 + r.randf() * 150, "f": 0.4, "c": Themes.c8(bc), "ph": int(r.randf() * 60)})
		bx += 140 + r.randf() * 220
	for lp in lamps:
		moths.append({"lp": lp, "a": r.randf() * 6, "s": 0.05 + r.randf() * 0.05, "r": 8 + r.randf() * 10})
		moths.append({"lp": lp, "a": r.randf() * 6, "s": -0.04 - r.randf() * 0.05, "r": 6 + r.randf() * 8})
	if th.car:
		car = {"x": -70.0, "t": 120, "dir": 1}
