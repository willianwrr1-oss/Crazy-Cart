extends Node
class_name Updater
## Consulta a última Release do repositório, baixa o APK e abre o instalador do Android.
signal status(text: String, has_update: bool)
const V := preload("res://scripts/version.gd")
var apk_url := ""
var remote_code := 0
var remote_name := ""
var busy := false
var api := HTTPRequest.new()
var dl := HTTPRequest.new()

func _ready() -> void:
	add_child(api); add_child(dl); api.timeout = 12.0; api.request_completed.connect(_on_api); dl.request_completed.connect(_on_dl)
	if FileAccess.file_exists("user://update.apk"): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://update.apk"))
func _activity(): return Engine.get_singleton("AndroidRuntime").getActivity()
## Classe Java incluída no build do GitHub (android_extra). Procurar uma classe que não existe derruba o app
## no Godot 4.4 (JavaClassWrapper não limpa a exceção), por isso a marca V.JAVA.
func _java():
	if not V.JAVA or not Engine.has_singleton("AndroidRuntime"): return null
	return JavaClassWrapper.wrap("com.willian.crazycart.CartUpdater")
func check() -> void:
	if busy: return
	status.emit(UI.L("Verificando..."), false)
	if api.request("https://api.github.com/repos/%s/releases/latest" % V.REPO, ["Accept: application/vnd.github+json", "User-Agent: CrazyCart"]) != OK: status.emit(UI.L("Não foi possível verificar."), false)
func _on_api(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 404: status.emit(UI.L("Ainda não há versão publicada no GitHub."), false); return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200: status.emit(UI.L("Sem resposta do GitHub (código %d).") % code, false); return
	var j = JSON.parse_string(body.get_string_from_utf8())
	if not j is Dictionary: status.emit(UI.L("Resposta inválida."), false); return
	var p := parse_release(j); remote_code = p.code; remote_name = p.name; apk_url = p.url
	if apk_url != "" and remote_code > V.CODE: status.emit(UI.L("Nova versão disponível: %s") % remote_name, true)
	else: status.emit(UI.L("Você está na versão mais recente (%s).") % V.NAME, false)
## Etiqueta no formato v1.2.0-<versionCode>.
static func parse_release(j: Dictionary) -> Dictionary:
	var tag := str(j.get("tag_name", "")); var o := {name = tag.get_slice("-", 0), code = int(tag.get_slice("-", 1)) if "-" in tag else 0, url = ""}
	for a in j.get("assets", []): if str(a.get("name", "")).ends_with(".apk"): o.url = str(a.browser_download_url)
	return o
func install() -> void:
	if busy or apk_url == "": return
	if not OS.has_feature("android") or not V.JAVA: OS.shell_open(apk_url); status.emit(UI.L("O download abriu no navegador. Toque no arquivo baixado para instalar."), true); return
	var j = _java()
	if j and not j.canInstall(_activity()): j.askPermission(_activity()); status.emit(UI.L("Permita instalar apps, volte e toque de novo."), true); return
	busy = true; dl.download_file = "user://update.apk"
	if dl.request(apk_url, ["User-Agent: CrazyCart"]) != OK: busy = false; status.emit(UI.L("Falha ao iniciar o download."), true)
func _process(_dt: float) -> void: if busy and dl.get_body_size() > 0: status.emit(UI.L("Baixando... %d%%") % (100 * dl.get_downloaded_bytes() / dl.get_body_size()), false)
func _on_dl(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200: status.emit(UI.L("Download falhou (código %d).") % code, true); return
	var path := ProjectSettings.globalize_path("user://update.apk"); var j = _java()
	if j:
		var msg := str(j.install(_activity(), path)); status.emit(UI.L("Confirme a instalação.") if msg == "" else msg, msg != "")
