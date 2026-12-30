class_name HordeBody
extends Resource
## A horde body ready to use: reduced meshes, poses baked into a texture, hands. Made by tools/anims/bake_staff.gd.
@export var key := ""                      # fingerprint of the tables it was baked with
@export var mesh: ArrayMesh
@export var shadow: ArrayMesh
@export var bones: ImageTexture
@export var clips := {}                    # clip -> [first row, length s, loop, speed m/s, reach, low reach]
@export var rest := PackedVector3Array()   # per bone: joint at rest, in the model (needed by the cuts)
@export var hand := PackedFloat32Array()   # per row: right hand (12 numbers) in the model
