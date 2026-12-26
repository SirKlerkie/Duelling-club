class_name CopyButton
extends Button
## Copies text for pasting in Discord and says whether it worked.
## Browsers only allow copying during a tap, and the game hears about a tap a moment later.
## So the page (see tools/build_web.sh) gets the text when the finger goes down and copies when it goes up.

const PATIENCE := 1.5

var content := ""
var _page: JavaScriptObject
var _waiting := 0.0


static func create(label: String, copied_text: String) -> CopyButton:
	var b := CopyButton.new()
	UiStyle.dress_button(b, label, true)
	b.content = copied_text
	return b


func _ready() -> void:
	set_process(false)
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("wizardDuels")
	button_down.connect(func() -> void:
		if _page:
			_page.prepareCopy(content))
	pressed.connect(_copy)


func _copy() -> void:
	if _page == null:
		DisplayServer.clipboard_set(content)
		text = "COPIED!"
		return
	_page.copyNow()
	_waiting = PATIENCE
	set_process(true)


func _process(delta: float) -> void:
	_waiting -= delta
	var result := str(_page.copyResult)
	if result == "copied":
		text = "COPIED!"
	elif result == "refused" or _waiting <= 0.0:
		text = "YOUR BROWSER BLOCKED COPYING"
		add_theme_font_size_override(&"font_size", 24)
	else:
		return
	set_process(false)
