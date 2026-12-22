class_name AppUpdater
extends RefCounted
## Finds and installs a newer version of the game. This base class never finds one; it
## stands in wherever no store can update the app, such as the GitHub APK and the editor.

signal changed
## The player backed out of the store's own dialog or cancelled the download.
signal declined

## Same order as UpdateState in addons/play_update.
enum State { NONE, AVAILABLE, DOWNLOADING, READY_TO_INSTALL, FAILED }

var state: State = State.NONE
## Version code of the newer version, 0 when there is none.
var version: int = 0
## True when the update takes over the screen until it is installed.
var immediate: bool = false


## Looks for a newer version. Changes nothing when the check fails.
func check() -> void:
	pass


func start() -> void:
	pass


## Installs a downloaded update. The app restarts.
func install() -> void:
	pass
