extends NavigationRegion3D

var ready_for_zombies = false


func _ready():
	var nav_mesh = NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_BOTH
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav_mesh.geometry_source_group_name = &"nav_geo"
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 1.75
	nav_mesh.agent_max_climb = 0.25
	nav_mesh.agent_max_slope = 40.0
	navigation_mesh = nav_mesh
	bake_finished.connect(_on_bake_finished)
	await get_tree().physics_frame
	await get_tree().physics_frame
	bake_navigation_mesh(true)


func rebake():
	await get_tree().physics_frame
	if is_baking():
		await bake_finished
	bake_navigation_mesh(true)


func _on_bake_finished():
	ready_for_zombies = true
