extends Control
## Boot scene controller: routes QA scenarios cleanly or opens Lobby when ready.

const QA_ROUTES: Dictionary = {
	"models": "res://scenes/qa/model_gallery.tscn",
	"battle": "res://scenes/battle.tscn",
	"battle-spell": "res://scenes/battle.tscn",
	"battle-perf": "res://scenes/battle.tscn",
}


func _ready() -> void:
	if QA != null and QA.active:
		call_deferred("_route_qa")
		return
	call_deferred("_advance")


func _route_qa() -> void:
	var target: String = str(QA_ROUTES.get(QA.scenario, ""))
	if target != "" and ResourceLoader.exists(target):
		Router.go(target)
	elif ResourceLoader.exists(str(Router.SCENES.get("lobby", ""))):
		Router.go("lobby")


func _advance() -> void:
	if ResourceLoader.exists(str(Router.SCENES.get("lobby", ""))):
		Router.go("lobby")
