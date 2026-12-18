extends Node3D

var service = preload("res://service.gd").new()

func _ready():
	if "--smoke" in OS.get_cmdline_user_args():
		print("Station ready")
		get_tree().quit()
