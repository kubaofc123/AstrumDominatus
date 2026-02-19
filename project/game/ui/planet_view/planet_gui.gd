class_name PlanetGui
extends Control

#=============================== VARIABLES ===============================

#================ PUBLIC ================

signal signal_button_update_status_pressed()

#================ PRIVATE ================

@export_group("Setup")
@export var color_standard : Color
@export var color_bad : Color
@export var mission_popup_widget_class_uid : StringName
@export_group("Internal")
@export var mission_popup_container : VBoxContainer = null
@export var anim_player_save : AnimationPlayer = null
@export var anim_player_save_info : AnimationPlayer = null
@export var anim_player_status : AnimationPlayer = null
@export var file_dialog : FileDialog = null
@export var button_load_save_file : AstrumButton = null
@export var button_update_status : AstrumButton = null
@export var label_connection_status : Label = null
@export var label_save_file_status_value : Label = null
@export var label_save_file_name_value : Label = null
@export var label_save_info : Label = null
@export var label_faction_control_percent : Label = null
@export var progress_bar : ProgressBar = null

var _file_status_label_shown : bool = false
var _valid_save_file_path : String

#=============================== FUNCTIONS ===============================

#================ PUBLIC ================

#================ PRIVATE ================

func _ready() -> void:
	assert(mission_popup_container)
	assert(!mission_popup_widget_class_uid.is_empty())
	assert(anim_player_save)
	assert(anim_player_save_info)
	assert(anim_player_status)
	assert(file_dialog)
	assert(button_load_save_file)
	assert(button_update_status)
	assert(label_save_file_status_value)
	assert(label_save_file_name_value)
	assert(label_save_info)
	assert(label_faction_control_percent)
	assert(progress_bar)
	
	# Signals
	anim_player_save.animation_finished.connect(_on_anim_player_save_animation_finished)
	button_load_save_file.signal_pressed.connect(_on_button_load_save_file_pressed)
	button_update_status.signal_pressed.connect(_on_button_update_status_pressed)
	file_dialog.file_selected.connect(_on_file_dialog_file_selected)
	
	# Clear mission popup container
	for a in mission_popup_container.get_children():
		a.queue_free()
	
#=============================== CALLBACKS ===============================

func _on_anim_player_save_animation_finished(p_anim_name : StringName) -> void:
	match p_anim_name:
		"a_save_file_status":
			if not _file_status_label_shown:
				anim_player_save.play("a_save_file_status_value")
				_file_status_label_shown = true
		_:
			pass


func _on_button_load_save_file_pressed() -> void:
	file_dialog.visible = true


# TODO: Convert to signal
func _on_button_update_status_pressed() -> void:
	signal_button_update_status_pressed.emit()
	Global.main.backend_connection.get_planet_status()


func _on_file_dialog_file_selected(p_path : String) -> void:
	var __result : Main.ESaveFileValidity = Global.main.is_valid_save_file(p_path)
	var __loop_count : int = 0
	while __result == Main.ESaveFileValidity.SAVE_LOCKED and __loop_count < 10:
		__loop_count += 1
		await get_tree().create_timer(1.0).timeout
		__result = Global.main.is_valid_save_file(p_path)
		
########################## END OF FILE ##########################
