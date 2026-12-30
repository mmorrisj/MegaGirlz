class_name StageInfo
extends Resource
## One stage on the stage select screen. To add a stage, make one of these
## in assets/stages/ and add it to the Stages list on scenes/main.tscn.

## Names the stage in code, e.g. to remember that it was cleared.
@export var id: StringName
## Shown under the picture, in PixelLabel's letters.
@export var title: String
## A 128x72 crop of the running game (see tools/capture_stage_picture.gd).
@export var picture: Texture2D
@export var scene: PackedScene
## The piece of the Heart won by clearing it. Its ClearBanner shows the same.
@export_enum("None:-1", "Left:0", "Right:1", "Bottom:2") var heart_piece: int = -1
## The song its Music node plays, built in the background at the title.
@export var song: ChiptuneSong
## The final stage: it isn't on stage select until every piece of the Heart is
## won back, and finishing it tells the ending. List it last.
@export var needs_whole_heart: bool = false
