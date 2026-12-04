extends Control
## Boot scene controller: validates GameData, warms up, and routes to Lobby (or QA scenario).


func _ready() -> void:
	if QA != null and QA.active:
		return
	call_deferred("_advance")


func _advance() -> void:
	if ResourceLoader.exists(Router.SCENES["lobby"]):
		Router.go("lobby")
