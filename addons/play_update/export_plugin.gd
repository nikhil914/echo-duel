@tool
extends EditorExportPlugin
## Only Gradle exports take libraries, so the GitHub APK is built without any of this.

const AAR: String = "play_update/bin/play_update.aar"
## Keep in step with android/build.gradle.kts.
const APP_UPDATE: String = "com.google.android.play:app-update:2.1.0"


func _get_name() -> String:
	return "PlayUpdate"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray([AAR])


func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray([APP_UPDATE])
