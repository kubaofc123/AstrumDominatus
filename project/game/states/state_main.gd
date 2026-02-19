class_name StateMain
extends Node

#=============================== VARIABLES ===============================

#================ PUBLIC ================

var latest_status_dict : Dictionary

#================ PRIVATE ================

@export_group("Setup")
@export var directory_scan_time : float = 1.0
@export_group("Internal")
@export var directory_watcher : DirectoryWatcher = null
@export var save_file_read_timer : Timer = null
@export var status_refresh_timer : Timer = null

var _file_status_label_shown : bool = false
var _valid_save_file_path : String

#=============================== FUNCTIONS ===============================

#================ PUBLIC ================

#================ PRIVATE ================

func _ready() -> void:
	assert(directory_watcher)
	assert(save_file_read_timer)
	assert(status_refresh_timer)
	
	# Signals
	directory_watcher.files_modified.connect(_on_directory_watcher_filed_modified)
	Global.main.backend_connection.signal_planet_status_response.connect(_on_planet_status_response)
	Global.main.backend_connection.signal_successful_operation_response.connect(_on_successful_operation_response)
	Global.main.backend_connection.signal_connection_error.connect(_on_connection_error)
	status_refresh_timer.timeout.connect(_on_status_refresh_timer_timeout)
	
	# Directory Watcher setup
	directory_watcher.scan_delay = directory_scan_time
	
	# Fetch latest status
	Global.main.backend_connection.get_planet_status()
	await Global.main.backend_connection.signal_planet_status_response
	anim_player_status.play(&"a_status")


func _create_save_info_text(p_dictionary : Dictionary) -> void:
	# Translate difficulty from int to string
	var __dict : Dictionary = p_dictionary.duplicate()
	var __difficulty_string : String = "Unknown"
	match __dict["difficulty"]:
		1:
			__difficulty_string = "Normal"
		2:
			__difficulty_string = "Hard"
		3:
			__difficulty_string = "Very Hard"
		4:
			__difficulty_string = "Extreme"
	
	__dict["difficulty"] = __difficulty_string
			
	var __string : String = "Army : {army}\nOperation Days : {operation_days}\nDifficulty : {difficulty}\nVictories : {victories}\nDefeats : {defeats}\n{attacking}"
	label_save_info.text = __string.format(__dict)
	
#=============================== CALLBACKS ===============================
	
func _on_directory_watcher_filed_modified(p_files : PackedStringArray) -> void:
	print("Files modified: ", p_files)
	
	# Check if save file was among modified files
	var __idx : int = p_files.find(_valid_save_file_path)
	if __idx == -1:
		return
	
	if not save_file_read_timer.timeout.is_connected(_on_save_file_read_timer_timeout.bind(p_files[__idx])):
		save_file_read_timer.timeout.connect(_on_save_file_read_timer_timeout.bind(p_files[__idx]), ConnectFlags.CONNECT_ONE_SHOT)
	save_file_read_timer.start(directory_scan_time + 1.0)
	

func _on_save_file_read_timer_timeout(p_file_path : String) -> void:
	print("Loaded save was modified")
	
	var __save_file_data_dict : Dictionary
	Global.main.load_save_file(p_file_path, __save_file_data_dict)
	
	# If save got modified but all data is the same, don't refresh UI
	if __save_file_data_dict == Global.main.loaded_astrum_dominatus_data_dictionary:
		return
	
	# Detect if there was a new victory
	var __victory_detected : bool = false
	var __failure_detected : bool = false
	if __save_file_data_dict["operation_days"] > Global.main.loaded_astrum_dominatus_data_dictionary["operation_days"]:
		if __save_file_data_dict["victories"] > Global.main.loaded_astrum_dominatus_data_dictionary["victories"]:
			__victory_detected = true
		else:
			__failure_detected = true
	
	# Update UI
	_create_save_info_text(__save_file_data_dict)
	anim_player_save_info.play("a_save_info")
	
	# Update loaded data
	Global.main.update_astrum_data_file(p_file_path, __save_file_data_dict)
	
	if __failure_detected:
		var __popup_widget_class : PackedScene = EngineScriptLibrary.utility.load_asset(mission_popup_widget_class_uid)
		assert(__popup_widget_class)
		var __popup_widget_node : MissionPopupWidget = __popup_widget_class.instantiate()
		__popup_widget_node.set_failure_text()
		mission_popup_container.add_child(__popup_widget_node)
	
	# Send victory notification to backend
	if __victory_detected:
		Global.main.backend_connection.submit_successful_operation_result(__save_file_data_dict["difficulty"])


func _on_planet_status_response(p_data : Dictionary) -> void:
	if not p_data.has("planet_data"):
		return
	
	progress_bar.max_value = float(p_data["planet_data"]["max_value"])
	progress_bar.value = float(p_data["planet_data"]["value"])
	
	var __planet_control_percent_string : String = str((float(p_data["planet_data"]["value"]) / float(p_data["planet_data"]["max_value"])) * 100.0).pad_decimals(2)
	label_faction_control_percent.text = "Imperial Control at {0}%".format([__planet_control_percent_string])


func _on_successful_operation_response(p_data : Dictionary) -> void:
	if not p_data.has("planet_data"):
		return
		
	progress_bar.max_value = float(p_data["planet_data"]["max_value"])
	progress_bar.value = float(p_data["planet_data"]["value"])
	
	var __planet_control_percent_string : String = str((float(p_data["planet_data"]["value"]) / float(p_data["planet_data"]["max_value"])) * 100.0).pad_decimals(2)
	label_faction_control_percent.text = "Imperial Control at {0}%".format([__planet_control_percent_string])
		
	# Show popup
	var __progress_percent : float = (float(p_data["contribution_points"]) / float(p_data["planet_data"]["max_value"])) * 100.0
	var __popup_widget_class : PackedScene = EngineScriptLibrary.utility.load_asset(mission_popup_widget_class_uid)
	assert(__popup_widget_class)
	var __popup_widget_node : MissionPopupWidget = __popup_widget_class.instantiate()
	__popup_widget_node.set_victory_text(__progress_percent)
	mission_popup_container.add_child(__popup_widget_node)


# TODO: Change color
func _on_connection_error() -> void:
	label_connection_status.text = "Connection Error"

	
func _on_status_refresh_timer_timeout() -> void:
	Global.main.backend_connection.get_galaxy_status()
	
########################## END OF FILE ##########################
