extends Node

const API := "https://api.github.com/repos/pehab/MeiAnymen/releases/latest"
const ASSET := "MeiAnymen.apk"
const RELEASE_PREFIX := "https://github.com/pehab/MeiAnymen/releases/download/"
const DOWNLOAD := "user://updates/mei-anymen-update.apk"
const TEMP_DOWNLOAD := "user://updates/mei-anymen-update.part"

var status: Label
var button: Button
var network: HTTPRequest
var state := "idle"
var message := ""
var remote_tag := ""
var remote_size := 0
var remote_sha256 := ""


func _ready() -> void:
	network = HTTPRequest.new()
	network.timeout = 20
	network.request_completed.connect(_finished_request)
	add_child(network)


func attach_controls(container: VBoxContainer, make_button: Callable) -> void:
	button = make_button.call("Nach Update suchen", _on_button)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(status)
	_refresh()


func _on_button() -> void:
	match state:
		"available":
			_start_download()
		"downloaded":
			_install()
		"idle":
			_start_check()


func _start_check() -> void:
	state = "checking"
	message = "Suche nach neuer Version …"
	_refresh()
	network.timeout = 20
	network.body_size_limit = 1048576
	network.download_file = ""
	var result := network.request(API, ["Accept: application/vnd.github+json"])
	if result != OK:
		_error("Updates sind gerade nicht erreichbar.")


func _start_download() -> void:
	if not Engine.has_singleton("MeiAnymenUpdater"):
		_error("Der Android-Installer ist in diesem Build nicht verfügbar.")
		return
	if DirAccess.make_dir_recursive_absolute("user://updates") != OK:
		_error("Der Update-Ordner konnte nicht angelegt werden.", "available")
		return
	DirAccess.remove_absolute(TEMP_DOWNLOAD)
	state = "downloading"
	message = "Lade " + remote_tag + " …"
	_refresh()
	network.timeout = 180
	network.body_size_limit = remote_size
	network.download_file = TEMP_DOWNLOAD
	if network.request(RELEASE_PREFIX + remote_tag + "/" + ASSET) != OK:
		_error("Download konnte nicht gestartet werden.", "available")


func _finished_request(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if state == "checking":
		if result == HTTPRequest.RESULT_SUCCESS and code == 404:
			_error("Derzeit ist kein Update veröffentlicht.")
		elif result != HTTPRequest.RESULT_SUCCESS or code != 200:
			_error("Update-Suche fehlgeschlagen. Prüfe die Internetverbindung.")
		else:
			_accept_release(JSON.parse_string(body.get_string_from_utf8()))
	elif state == "downloading":
		var file := FileAccess.open(TEMP_DOWNLOAD, FileAccess.READ)
		var valid_size := file != null and file.get_length() == remote_size
		if file != null:
			file.close()
		var valid_digest := valid_size and (remote_sha256.is_empty() or FileAccess.get_sha256(TEMP_DOWNLOAD) == remote_sha256)
		if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not valid_digest:
			DirAccess.remove_absolute(TEMP_DOWNLOAD)
			_error("Download unvollständig. Bitte erneut versuchen.", "available")
			return
		DirAccess.remove_absolute(DOWNLOAD)
		if DirAccess.rename_absolute(TEMP_DOWNLOAD, DOWNLOAD) != OK:
			_error("Die APK konnte nicht gespeichert werden.", "available")
			return
		state = "downloaded"
		message = "Update heruntergeladen."
		_refresh()
		_install()


func _accept_release(release: Variant) -> void:
	if not release is Dictionary:
		_error("Die Release-Daten konnten nicht gelesen werden.")
		return
	var tag := str(release.get("tag_name", ""))
	var remote := _version(tag)
	var local := _version(str(ProjectSettings.get_setting("application/config/version")))
	if remote.is_empty() or local.is_empty():
		_error("Die Versionsnummer ist ungültig.")
		return
	if remote[0] < local[0] or (remote[0] == local[0] and remote[1] < local[1]) or (remote[0] == local[0] and remote[1] == local[1] and remote[2] <= local[2]):
		_error("Du hast die aktuelle Version.")
		return
	var assets: Variant = release.get("assets", [])
	if assets is Array:
		for asset: Variant in assets:
			if not asset is Dictionary or asset.get("name") != ASSET:
				continue
			var size_bytes := int(asset.get("size", 0))
			var digest := str(asset.get("digest", ""))
			if size_bytes <= 0 or size_bytes > 200 * 1024 * 1024:
				continue
			remote_size = size_bytes
			remote_tag = tag
			remote_sha256 = digest.substr(7).to_lower() if digest.begins_with("sha256:") else ""
			state = "available"
			message = "Neue Version " + tag.trim_prefix("v") + " ist verfügbar."
			_refresh()
			return
	_error("Dieses Release enthält keine passende Android-APK.")


func _version(value: String) -> Array[int]:
	var tokens := value.trim_prefix("v").split(".")
	var numbers: Array[int] = []
	if tokens.size() != 3:
		return numbers
	for token in tokens:
		if not token.is_valid_int() or token.to_int() < 0 or token != str(token.to_int()):
			return []
		numbers.append(token.to_int())
	return numbers


func _install() -> void:
	if not Engine.has_singleton("MeiAnymenUpdater"):
		_error("Android-Installer nicht verfügbar.")
		return
	var result: int = Engine.get_singleton("MeiAnymenUpdater").installUpdate()
	match result:
		0:
			message = "Bestätige die Installation in Android."
		1:
			message = "Erlaube Installationen für MeiAnymen. Kehre zurück und tippe erneut auf Installieren."
		2:
			message = "Diese APK passt nicht zur installierten App oder ist nicht neuer."
		_:
			message = "Android konnte den Installer nicht öffnen."
	_refresh()


func _error(text: String, next_state: String = "idle") -> void:
	state = next_state
	message = text
	_refresh()


func _refresh() -> void:
	if not is_instance_valid(button) or not is_instance_valid(status):
		return
	button.disabled = state in ["checking", "downloading"]
	match state:
		"available":
			button.text = "Update herunterladen"
		"downloaded":
			button.text = "Update installieren"
		_:
			button.text = "Nach Update suchen"
	status.text = message
	status.visible = not message.is_empty()
