class_name DialogueLine
extends Resource
## One thing an NPC can say (D-152), with the conditions for saying it. An NPC says the last
## line in its list whose conditions all hold. See docs/design/systems/exploration.md.

## What they say. " // " breaks pages (D-146).
@export_multiline var text: String = ""
## System Prompts after the dialog closes: the System's scan of them (D-145).
@export var scans: PackedStringArray = []
## A world flag that must be set ("" = none), e.g. "stage_cleared:greenhollow_trail". Time
## passing is told this way too: an authored time skip sets a flag (D-181).
@export var flag: String = ""
## The hero's total level at least this.
@export var min_total_level: int = 0
