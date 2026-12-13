class_name TerrainPalette
extends RefCounted
## Colours for terrain characters (Terrain), shared by the map and by battle, which is drawn in
## the colours of the ground the fight started on (D-131). Placeholder art (D-021).

const COLORS := {
	".": Color(0.36, 0.56, 0.27),
	"\"": Color(0.18, 0.4, 0.18),
	"=": Color(0.62, 0.52, 0.33),
	"^": Color(0.47, 0.44, 0.42),
	"~": Color(0.2, 0.36, 0.68),
	"#": Color(0.26, 0.24, 0.27),
	"_": Color(0.6, 0.55, 0.45),
	":": Color(0.33, 0.31, 0.31),
	"*": Color(0.015, 0.012, 0.035),
	"+": Color(0.2, 0.19, 0.26),
}
## Terrain under a roof of rock or stone: battles there get a ceiling, not a sky.
const ENCLOSED := [":", "#"]


static func color(t: String) -> Color:
	return COLORS.get(t, Color.MAGENTA)
