@tool
extends EditorPlugin

class Notices extends EditorExportPlugin:
	func _get_name() -> String:
		return "GameNotices"

	func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		var source := "res://assets/ui/OFL.txt"
		add_file(source,FileAccess.get_file_as_bytes(source),false)

	func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
		if path.begins_with("res://addons/pack/"): skip()

func _enter_tree() -> void:
	if OS.has_feature("editor") and "--apk" in OS.get_cmdline_user_args():
		package.call_deferred()

func package() -> void:
	await get_tree().process_frame
	var fs := EditorInterface.get_resource_filesystem()
	while fs.is_scanning():
		await get_tree().process_frame
	var android := EditorExportPlatformAndroid.new()
	var config := ConfigFile.new()
	if config.load("res://export_presets.cfg")!=OK:
		get_tree().quit(1)
		return
	var preset := android.create_preset()
	var options := "preset.2.options"
	for key in config.get_section_keys(options):
		preset.set(key,config.get_value(options,key))
	preset.set("package/signed",false)
	var path := ProjectSettings.globalize_path("res://../android/unsigned.apk")
	var notices := Notices.new()
	add_export_plugin(notices)
	var result := android.export_project(preset,true,path,0)
	remove_export_plugin(notices)
	print("디버그 템플릿 패키징 ",error_string(result))
	get_tree().quit(result)
