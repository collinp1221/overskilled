class_name BraceTier
extends Resource
## Parameters for one difficulty tier of Brace Drill (D-161, on a beat since D-162).

## Tempo of the sparring construct's stomps.
@export var bpm: float = 90.0
## Beats a blow is shown before it lands (its approach ring, D-163): in beats, so the rings
## pulse with the stomps and shorten as the tempo rises.
@export var warning_beats: float = 2.0
## Phrases the construct picks from, one character per half-beat (D-162):
## "x" a tap, "h" a heavy blow and "s" a sweep, each held one half-beat more per "-" after it,
## "." a rest. A phrase starts on a bar's first beat and fills whole bars (D-164): write them 8
## characters (one 4-beat bar) long, rests included.
@export var phrases: PackedStringArray = PackedStringArray(["x...x..."])
## Extra whole beats of rest after a phrase (then padded to the bar's end).
@export var rest_beats: int = 0
## The shapes a phrase's blows form on screen: "line", "jump" (a zigzag), "triangle".
@export var shapes: PackedStringArray = PackedStringArray(["jump"])
## Pixels between consecutive blows in a shape, and how far the next phrase may move.
@export var spacing: float = 150.0
@export var phrase_jump: float = 260.0


static func make(p_bpm: float, p_phrases: Array, p_shapes: Array,
		p_rest: int = 0, p_spacing: float = 150.0) -> BraceTier:
	var t := BraceTier.new()
	t.bpm = p_bpm
	t.phrases = PackedStringArray(p_phrases)
	t.shapes = PackedStringArray(p_shapes)
	t.rest_beats = p_rest
	t.spacing = p_spacing
	return t


func beat_length() -> float:
	return 60.0 / bpm
