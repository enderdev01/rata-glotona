class_name Themes
extends RefCounted
## Level themes, boss roster and the endless-run order (every 5 levels: new theme, boss on the 5th).

const ORDER := ["cocina", "almacen", "callejon"]
const BOSSES := [{"name": "Chef Grasiento", "kind": 0}, {"name": "El Encargado", "kind": 1}, {"name": "Don Grasa", "kind": 2}]
const T := {
	"cocina": {"name": "La cocina", "sub": "Turno de noche en Don Grasa", "D": "#140c09", "M": "#6b3c22", "F": "#f2c483",
		"far": ["#0a1215", "#1d3d45", "#78aba3"], "mid": ["#0f1118", "#2a3450", "#8996bd"], "near": ["#140f10", "#46302a", "#a8806a"],
		"lamp": [255, 182, 92], "lamps": [[255, 182, 92], [255, 110, 70], [110, 230, 190], [255, 214, 120]], "beacon": [[110, 230, 160], [255, 90, 70]],
		"shafts": true, "motes": true, "smoke": true, "fans": true, "rain": false, "out": false, "car": false, "amb": [520, 0.1], "dark": [8, 14, 30], "da": 0.6},
	"almacen": {"name": "El almacén", "sub": "Sacos de harina, cajas y ratoneras", "D": "#120c08", "M": "#6a4220", "F": "#ecbd70",
		"far": ["#0b0e17", "#232c4c", "#7a8cc0"], "mid": ["#111016", "#38304a", "#9a8cb2"], "near": ["#15100b", "#4c3520", "#b48c5a"],
		"lamp": [255, 168, 70], "lamps": [[255, 168, 70], [120, 190, 255], [255, 200, 110]], "beacon": [[255, 80, 60], [255, 190, 60]],
		"shafts": true, "motes": true, "smoke": true, "fans": true, "rain": false, "out": false, "car": false, "amb": [420, 0.1], "dark": [12, 10, 32], "da": 0.64},
	"callejon": {"name": "El callejón", "sub": "Huele a lluvia y a papas fritas", "D": "#0a0d0d", "M": "#2b4a46", "F": "#9ed6c6",
		"far": ["#0b0a1a", "#2a2660", "#8d82d8"], "mid": ["#0c0f1a", "#263a58", "#7ca2c8"], "near": ["#0f0c13", "#3a2840", "#a07aa8"],
		"lamp": [255, 150, 80], "lamps": [[255, 150, 80], [255, 80, 170], [90, 220, 255]], "beacon": [[255, 60, 160], [80, 220, 255]],
		"shafts": false, "motes": false, "smoke": true, "fans": false, "rain": true, "out": true, "car": true, "amb": [2600, 0.06], "dark": [14, 8, 30], "da": 0.56},
}


static func of_level(n: int) -> String:
	return ORDER[int(floor((n - 1) / 5.0)) % 3]


static func c8(a: Array) -> Color:
	return Color8(a[0], a[1], a[2])
