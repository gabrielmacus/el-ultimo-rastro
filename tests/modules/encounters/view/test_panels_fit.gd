extends GutTest
## El cartel de cada rival entra entero en la pantalla, y no tapa el de al lado.

const SCREEN := 1280.0


func test_every_panel_is_whole_on_the_screen() -> void:
	var scene: PackedScene = load("res://modules/encounters/view/foe_panel.tscn")
	for spots: Array in [[900.0], [740.0, 1090.0], [700.0, 900.0, 1100.0]]:
		var last := 0.0
		for center: float in spots:
			var panel: FoePanel = scene.instantiate()
			add_child_autofree(panel)
			var wide := 300.0 if spots.size() == 1 else (spots[1] as float) - (spots[0] as float) - 12
			panel.stand_over(center, wide, spots.size() == 1)
			var right := panel.box.position.x + panel.box.size.x * panel.box.scale.x
			assert_gt(panel.box.position.x, last)
			assert_lt(right, SCREEN)
			last = right
