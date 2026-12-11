extends Node3D

@export var tufts = 6000
@export var patches = 90
@export var patch_radius_min = 0.6
@export var patch_radius_max = 1.8
@export var area_min = Vector2(-15.6, -15.6)
@export var area_max = Vector2(15.6, 31.4)
@export var keep_out = [
	Rect2(-16.3, 7.5, 16.6, 13.1),
	Rect2(-12.3, 2.8, 8.6, 5.4),
	Rect2(8.7, -15.7, 6.6, 5.4),
	Rect2(6.8, -13.3, 1.4, 1.4),
	Rect2(5.2, 21.6, 5.6, 4.8),
	Rect2(1.5, 4.8, 3.0, 2.4),
	Rect2(0.4, -4.8, 4.0, 3.4),
]


func _ready():
	var mesh = make_tuft()
	var multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	var centers = []
	for k in patches:
		centers.append([Vector2(randf_range(area_min.x, area_max.x), randf_range(area_min.y, area_max.y)), randf_range(patch_radius_min, patch_radius_max)])
	var spots = []
	var tries = 0
	while spots.size() < tufts and tries < tufts * 3:
		tries += 1
		var patch = centers[randi() % centers.size()]
		var offset = Vector2.from_angle(randf() * TAU) * patch[1] * sqrt(randf())
		var spot = patch[0] + offset
		if spot.x < area_min.x or spot.x > area_max.x or spot.y < area_min.y or spot.y > area_max.y:
			continue
		var blocked = false
		for rect in keep_out:
			if rect.has_point(spot):
				blocked = true
				break
		if not blocked:
			spots.append(spot)
	multimesh.instance_count = spots.size()
	for i in spots.size():
		var size = randf_range(0.6, 1.1)
		var tuft_basis = Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, size * randf_range(0.7, 1.1), size))
		multimesh.set_instance_transform(i, Transform3D(tuft_basis, Vector3(spots[i].x, 0.0, spots[i].y)))
		var shade = randf_range(0.75, 1.15)
		multimesh.set_instance_color(i, Color(0.25 * shade, 0.5 * shade, 0.2 * shade))
	var instance = MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func make_tuft():
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var angle = k * TAU / 5.0 + randf_range(-0.3, 0.3)
		var side = Vector3(cos(angle), 0.0, sin(angle)) * 0.04
		var lean = Vector3(-sin(angle), 0.0, cos(angle)) * randf_range(0.02, 0.07)
		var tip = lean + Vector3(0.0, randf_range(0.1, 0.2), 0.0)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(-side)
		tool.add_vertex(side)
		tool.add_vertex(tip)
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.9
	tool.set_material(material)
	return tool.commit()
