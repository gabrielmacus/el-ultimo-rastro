extends GutTest
## Qué pose se ve de alguien que duerme y se levanta.

var _rest: RestSheet


func before_each() -> void:
	_rest = RestSheet.new()
	_rest.beds = [PackedInt32Array([0, 1, 2, 5]), PackedInt32Array([3, 4, 5])]


func test_each_one_sleeps_in_its_own_way() -> void:
	assert_eq(_rest.asleep(0), 0)
	assert_eq(_rest.asleep(1), 3)
	assert_eq(_rest.asleep(2), 0)


func test_restless_it_moves_its_head() -> void:
	assert_eq(_rest.stirring(0), 1)
	assert_eq(_rest.stirring(1), 4)


func test_it_gets_up_pose_by_pose() -> void:
	assert_eq(_rest.rising(0, 1.0), 1, "primero abre los ojos")
	assert_eq(_rest.rising(0, 0.5), 2)
	assert_eq(_rest.rising(0, 0.01), 5)
	assert_eq(_rest.rising(1, 1.0), 4)
	assert_eq(_rest.rising(1, 0.2), 5)


func test_stunned_it_stays_half_up() -> void:
	assert_eq(_rest.stunned(0), 5)
	assert_eq(_rest.stunned(1), 5)


func test_every_sleeper_has_all_its_poses() -> void:
	for path: String in ["res://modules/ruins/view/taken_rest.tres", "res://modules/ruins/view/guardian_rest.tres"]:
		if not ResourceLoader.exists(path):
			continue
		var sheet: RestSheet = load(path)
		for bed in sheet.beds:
			assert_gt(bed.size(), 1, path)
			for pose in bed:
				assert_lt(pose, sheet.columns, path)
