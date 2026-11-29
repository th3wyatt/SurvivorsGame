extends GutTest


func test_add_and_pick_single_item():
	var table := WeightedTable.new()
	table.add_item("sword", 10)

	assert_eq(table.weight_sum, 10)
	assert_eq(table.pick_item(), "sword")


func test_remove_item_updates_weight_sum():
	var table := WeightedTable.new()
	table.add_item("sword", 10)
	table.add_item("axe", 5)

	table.remove_item("sword")

	assert_eq(table.weight_sum, 5)
	assert_eq(table.items.size(), 1)
	assert_eq(table.pick_item(), "axe")


func test_pick_item_respects_exclude_list():
	var table := WeightedTable.new()
	table.add_item("sword", 100)
	table.add_item("anvil", 1)

	for i in 10:
		assert_eq(table.pick_item(["sword"]), "anvil")
