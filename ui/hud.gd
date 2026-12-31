extends CanvasLayer

@onready var interact: RichTextLabel = $Interact
@onready var warning: RichTextLabel = $Warning
@onready var fade_black: ColorRect = $FadeBlack

func _ready():
	interact.hide()
	warning.hide()

func fade_to_black() -> void:
	fade_black.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween = create_tween()
	tween.tween_property(fade_black, "modulate:a", 1.0, 0.5) # 0.5 seconds
	await tween.finished

func fade_from_black() -> void:
	var tween = create_tween()
	tween.tween_property(fade_black, "modulate:a", 0.0, 0.5)
	await tween.finished
	fade_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
