class_name CharacterData
extends Resource
## Ресурс персонажа: имя, модель/сцена, цвета, причёска, одежда и аксессуары.

@export var character_id: String = "igor"
@export var display_name: String = "Игорь"
@export var subtitle: String = ""
@export var model_scene: PackedScene
@export var model_note: String = "Процедурная гуманоидная модель (Skeleton3D + BoneAttachment3D)"
@export var height_scale: float = 1.0
@export var shoulder_scale: float = 1.0
@export var skin_color: Color = Color("d49a7b")
@export var hair_color: Color = Color("3a2a20")
@export var top_color: Color = Color("26384a")
@export var bottom_color: Color = Color("32465e")
@export var accent_color: Color = Color("d18b3f")
@export var shoe_color: Color = Color("e6e1d6")
@export var hair_style: String = "short"
@export var outfit_style: String = "bomber"
@export var accessories: PackedStringArray = PackedStringArray()
@export var is_hero: bool = true
@export var emote_names: PackedStringArray = PackedStringArray(["joy", "sad", "angry", "surprise", "laugh", "greet", "dance", "bow"])


func has_accessory(name: String) -> bool:
	return accessories.has(name)
