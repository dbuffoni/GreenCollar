class_name HordeBody
extends Resource
## Un corpo dell'orda già pronto: mesh ridotte, pose cotte in texture, mani. Lo prepara tools/anims/bake_staff.gd.
@export var key := ""                      # impronta delle tabelle con cui è stato cotto
@export var mesh: ArrayMesh
@export var shadow: ArrayMesh
@export var bones: ImageTexture
@export var clips := {}                    # clip -> [prima riga, durata s, loop, velocità m/s, sporgenza, sporgenza bassa]
@export var rest := PackedVector3Array()   # per osso: articolazione a riposo, nel modello (serve ai tagli)
@export var hand := PackedFloat32Array()   # per riga: mano destra (12 numeri) nel modello
