extends Node3D
class_name OasisMain

# Resources and progression
var hearts: float = 0.0
var hearts_per_click: float = 1.0
var hearts_per_second: float = 0.0

# Upgrade settings
var tree_cost: float = 10.0
var unlocked_objects: int = 0

# References
@onready var hearts_label: Label = $UI/HeartsLabel
@onready var upgrade_button: Button = $UI/UpgradeButton
@onready var next_level_button: Button = $UI/NextLevelButton
@onready var spawn_points: Array[Node] = $Island/SpawnPoints.get_children()
@onready var camera_pivot: Node3D = $CameraPivot
@onready var sun: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer
@onready var music_player: AudioStreamPlayer = $MusicPlayer

# Nature object scenes (multiple variants for variety)
@export var nature_object_scenes: Array[PackedScene] = []
# Fallback single scene (kept for inspector compatibility)
@export var nature_object_scene: PackedScene
@export var next_level_path: String = "res://level2.tscn"
@export var is_level2: bool = false
@export var move_reward: float = 2.0

# Camera
var is_dragging: bool = false
var drag_moved: bool = false
var last_mouse_pos: Vector2 = Vector2.ZERO
var rotation_speed: float = 0.005

# Day/Night cycle
var day_time: float = 0.0
@export var day_cycle_seconds: float = 90.0
var day_sky_top: Color = Color(0.55, 0.78, 0.95)
var day_sky_horizon: Color = Color(1.0, 0.86, 0.82)
var night_sky_top: Color = Color(0.07, 0.1, 0.22)
var night_sky_horizon: Color = Color(0.2, 0.18, 0.35)

# Relocation (level 2 mechanic)
var selected_tree: Node3D = null
var selected_tree_origin: Vector3 = Vector3.ZERO
var selected_tree_point: Marker3D = null

# SFX
var sfx_click: AudioStreamWAV
var sfx_purchase: AudioStreamWAV
var sfx_move: AudioStreamWAV
var sfx_transition: AudioStreamWAV

func _ready() -> void:
	_ensure_tree_variants()
	_setup_audio()
	update_ui()
	upgrade_button.pressed.connect(_on_upgrade_button_pressed)
	next_level_button.pressed.connect(_on_next_level_button_pressed)
	next_level_button.visible = false
	_apply_day_night(0.0)
	# Place a few starter trees on level 1 for a nicer opening
	if not is_level2:
		_place_starter_trees(2)

func _process(delta: float) -> void:
	# Passive income
	if hearts_per_second > 0.0:
		hearts += hearts_per_second * delta
		update_ui()
	_update_day_night(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_dragging = true
				drag_moved = false
				last_mouse_pos = event.position
			else:
				var was_dragging: bool = is_dragging
				var did_drag: bool = drag_moved
				is_dragging = false
				drag_moved = false
				# Treat as a click (not a drag) for gameplay actions
				if was_dragging and not did_drag:
					_handle_click(event.position)
	elif event is InputEventMouseMotion and is_dragging:
		var rel: Vector2 = event.relative
		if rel.length() > 0.0:
			drag_moved = drag_moved or (event.position - last_mouse_pos).length() > 6.0
			camera_pivot.rotate_y(-rel.x * rotation_speed)

func _handle_click(screen_pos: Vector2) -> void:
	# Level 2: first try relocation interaction (gives hearts too)
	if is_level2 and _try_relocation_click(screen_pos):
		return
	# Default: click gives hearts
	add_hearts(hearts_per_click)
	_play_sfx(sfx_click, -6.0, 1.0)

func add_hearts(amount: float) -> void:
	hearts += amount
	update_ui()

func _on_upgrade_button_pressed() -> void:
	if hearts >= tree_cost and unlocked_objects < spawn_points.size():
		hearts -= tree_cost
		tree_cost = roundf(tree_cost * 1.5)
		hearts_per_second += 2.0
		spawn_nature_object()
		_play_sfx(sfx_purchase, -4.0, 0.9)
		update_ui()

func _on_next_level_button_pressed() -> void:
	if next_level_path == "":
		return
	_play_sfx(sfx_transition, -4.0, 1.0)
	# Small fade via tween on a temporary overlay
	var fade: ColorRect = ColorRect.new()
	fade.color = Color(1, 1, 1, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(fade)
	var t: Tween = create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.35)
	t.tween_callback(func() -> void:
		get_tree().change_scene_to_file(next_level_path)
	)

func spawn_nature_object() -> Marker3D:
	if unlocked_objects >= spawn_points.size():
		return null
	var scene: PackedScene = _pick_tree_scene()
	if scene == null:
		push_warning("No nature object scene assigned!")
		return null
	var spawn_point: Marker3D = spawn_points[unlocked_objects] as Marker3D
	var new_obj: Node3D = scene.instantiate() as Node3D
	spawn_point.add_child(new_obj)
	new_obj.position = Vector3.ZERO
	# Grow animation
	new_obj.scale = Vector3.ZERO
	var tween: Tween = create_tween()
	tween.tween_property(new_obj, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	unlocked_objects += 1
	return spawn_point

func _place_starter_trees(count: int) -> void:
	var n: int = mini(count, spawn_points.size())
	for i: int in range(n):
		spawn_nature_object()
	# Starter trees don't cost hearts but give a small passive base
	hearts_per_second = maxf(hearts_per_second, float(n) * 1.0)
	update_ui()

func _pick_tree_scene() -> PackedScene:
	if nature_object_scenes.size() > 0:
		var idx: int = randi() % nature_object_scenes.size()
		return nature_object_scenes[idx]
	return nature_object_scene

func _ensure_tree_variants() -> void:
	# If not wired in inspector, load defaults
	if nature_object_scenes.is_empty():
		var paths: Array[String] = [
			"res://trees/tree_green.tscn",
			"res://trees/tree_tall.tscn",
			"res://trees/tree_blossom.tscn",
			"res://trees/tree_autumn.tscn",
		]
		for p: String in paths:
			if ResourceLoader.exists(p):
				var scn: PackedScene = load(p) as PackedScene
				if scn != null:
					nature_object_scenes.append(scn)
	if nature_object_scenes.is_empty() and nature_object_scene == null:
		# last resort: old single tree
		if ResourceLoader.exists("res://tree.tscn"):
			nature_object_scene = load("res://tree.tscn") as PackedScene

func update_ui() -> void:
	hearts_label.text = "Сердца: " + str(int(floor(hearts))) + " (+" + str(snappedf(hearts_per_second, 0.1)) + "/сек)"
	if unlocked_objects >= spawn_points.size():
		upgrade_button.text = "Остров полностью развит!"
		upgrade_button.disabled = true
		next_level_button.visible = not is_level2
		if is_level2:
			next_level_button.visible = false
	else:
		upgrade_button.text = "Создать жизнь (" + str(int(tree_cost)) + " сердец)"
		upgrade_button.disabled = hearts < tree_cost
		next_level_button.visible = false
	if is_level2:
		# hint in label
		if selected_tree != null:
			hearts_label.text += "\nПеремести дерево: кликни по свободной точке"


# --- Level 2: relocation mechanic ---
func _try_relocation_click(screen_pos: Vector2) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)

	# 1) If carrying a tree, prefer placing it on a nearby free spawn point.
	if selected_tree != null:
		var free_point: Marker3D = _nearest_free_point_from_ray(from, dir)
		if free_point != null:
			_place_selected_tree_at(free_point)
			return true

	# 2) Try to pick a tree by proximity to the ray (trees have no collision shapes).
	var picked_point: Marker3D = _nearest_occupied_point_from_ray(from, dir)
	if picked_point != null:
		var tree: Node3D = _tree_on_point(picked_point)
		if tree != null:
			# Toggle: clicking the already-selected tree cancels selection
			if selected_tree == tree:
				_set_tree_highlight(selected_tree, false)
				selected_tree = null
				selected_tree_point = null
				update_ui()
				return true
			_select_tree(tree)
			return true

	# 3) Physics raycast fallback (e.g. if colliders exist)
	var to: Vector3 = from + dir * 200.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit.get("collider") as Object
		var tree2: Node3D = _find_tree_from_collider(collider)
		if tree2 != null:
			_select_tree(tree2)
			return true
		# If carrying and clicked ground near a free point
		if selected_tree != null:
			var hit_pos: Vector3 = hit.get("position", Vector3.ZERO) as Vector3
			var free_point2: Marker3D = _nearest_free_point_to_pos(hit_pos)
			if free_point2 != null:
				_place_selected_tree_at(free_point2)
				return true
	return false

func _find_tree_from_collider(collider: Object) -> Node3D:
	var node: Node = collider as Node
	# Walk up to find a node whose parent is a Marker3D under SpawnPoints
	while node != null:
		var parent_node: Node = node.get_parent()
		if parent_node is Marker3D and parent_node.get_parent() == $Island/SpawnPoints:
			return node as Node3D
		node = parent_node
	# Also allow clicking by proximity to a tree's area (trees have no collision shapes),
	# so fall back to proximity search handled elsewhere.
	return null

func _select_tree(tree: Node3D) -> void:
	# Deselect previous
	if selected_tree != null and is_instance_valid(selected_tree):
		_set_tree_highlight(selected_tree, false)
	selected_tree = tree
	selected_tree_point = tree.get_parent() as Marker3D
	selected_tree_origin = tree.global_position
	_set_tree_highlight(selected_tree, true)
	_play_sfx(sfx_click, -6.0, 1.2)
	update_ui()

func _place_selected_tree_at(target_point: Marker3D) -> void:
	if selected_tree == null or not is_instance_valid(selected_tree):
		selected_tree = null
		return
	var source_point: Marker3D = selected_tree_point
	if target_point == source_point:
		# Cancel selection
		_set_tree_highlight(selected_tree, false)
		selected_tree = null
		selected_tree_point = null
		update_ui()
		return
	# If target has a tree, swap
	var target_tree: Node3D = _tree_on_point(target_point)
	var moving_tree: Node3D = selected_tree
	_set_tree_highlight(moving_tree, false)

	if target_tree != null and source_point != null:
		_reparent_tree(target_tree, source_point)
	_reparent_tree(moving_tree, target_point)

	# Animate pop
	moving_tree.scale = Vector3.ONE * 0.7
	var tw: Tween = create_tween()
	tw.tween_property(moving_tree, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Reward
	add_hearts(move_reward)
	hearts_per_second += 0.2
	_play_sfx(sfx_move, -4.0, 1.0)

	selected_tree = null
	selected_tree_point = null
	update_ui()

func _tree_on_point(point: Marker3D) -> Node3D:
	for c: Node in point.get_children():
		if c is Node3D:
			return c as Node3D
	return null

func _nearest_occupied_point_from_ray(from: Vector3, dir: Vector3) -> Marker3D:
	# Find the occupied spawn point whose distance to the ray is smallest.
	var best: Marker3D = null
	var best_d: float = 1.5
	for n: Node in spawn_points:
		var p: Marker3D = n as Marker3D
		if p == null or _tree_on_point(p) == null:
			continue
		var v: Vector3 = p.global_position - from
		var t: float = v.dot(dir)
		if t < 0.0:
			continue
		var closest: Vector3 = from + dir * t
		var d: float = closest.distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best

func _nearest_free_point_to_pos(pos: Vector3) -> Marker3D:
	var best: Marker3D = null
	var best_d: float = 2.5
	for n: Node in spawn_points:
		var p: Marker3D = n as Marker3D
		if p == null:
			continue
		if _tree_on_point(p) != null:
			continue
		var d: float = p.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = p
	return best

func _nearest_free_point_from_ray(origin: Vector3, dir: Vector3) -> Marker3D:
	# Project each free point onto ray and pick closest
	var best: Marker3D = null
	var best_d: float = 2.0
	for n: Node in spawn_points:
		var p: Marker3D = n as Marker3D
		if p == null or _tree_on_point(p) != null:
			continue
		var v: Vector3 = p.global_position - origin
		var t: float = v.dot(dir)
		if t < 0.0:
			continue
		var closest: Vector3 = origin + dir * t
		var d: float = closest.distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best

func _reparent_tree(tree: Node3D, new_parent: Marker3D) -> void:
	var g: Transform3D = tree.global_transform
	tree.get_parent().remove_child(tree)
	new_parent.add_child(tree)
	tree.global_transform = g
	tree.position = Vector3.ZERO

func _set_tree_highlight(tree: Node3D, on: bool) -> void:
	# Simple highlight: scale up a bit and lift
	var target_scale: Vector3 = Vector3.ONE * (1.15 if on else 1.0)
	var tw: Tween = create_tween()
	tw.tween_property(tree, "scale", target_scale, 0.15)
	tw.parallel().tween_property(tree, "position:y", 0.4 if on else 0.0, 0.15)


# --- Day/Night cycle ---
func _update_day_night(delta: float) -> void:
	if world_env == null or world_env.environment == null:
		return
	day_time += delta / maxf(day_cycle_seconds, 1.0)
	var t: float = fmod(day_time, 1.0)
	_apply_day_night(t)

func _apply_day_night(t: float) -> void:
	if world_env == null or world_env.environment == null:
		return
	# t 0..1 -> full cycle. 0=day, 0.5=night, 1=day
	var night_factor: float = 0.5 - 0.5 * cos(t * TAU) # 0 at day, 1 at night
	var env: Environment = world_env.environment
	var sky_mat: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat != null:
		sky_mat.sky_top_color = day_sky_top.lerp(night_sky_top, night_factor)
		sky_mat.sky_horizon_color = day_sky_horizon.lerp(night_sky_horizon, night_factor)
		sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
		sky_mat.ground_bottom_color = sky_mat.sky_top_color.lerp(Color(0.05, 0.05, 0.1), night_factor)
	# Sun rotation & energy
	if sun != null:
		var angle: float = t * TAU
		sun.rotation_degrees = Vector3(-35.0 + sin(angle) * 25.0, 40.0 + t * 360.0, 0.0)
		sun.light_energy = lerpf(1.2, 0.15, night_factor)
		sun.light_color = Color(1.0, 0.98, 0.92).lerp(Color(0.6, 0.7, 1.0), night_factor)
	env.ambient_light_energy = lerpf(0.6, 0.2, night_factor)
	env.glow_intensity = lerpf(0.6, 1.1, night_factor)


# --- Audio ---
func _setup_audio() -> void:
	sfx_click = _make_tone(660.0, 0.08, 0.25)
	sfx_purchase = _make_chord([392.0, 523.25, 659.25], 0.35, 0.35)
	sfx_move = _make_tone(440.0, 0.18, 0.22, true)
	sfx_transition = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.5, 0.3)
	# Background music: gentle looping pad
	var music: AudioStreamWAV = _make_music_loop()
	music_player.stream = music
	music_player.volume_db = -10.0
	music_player.autoplay = true
	music_player.play()

func _play_sfx(stream: AudioStreamWAV, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if stream == null or sfx_player == null:
		return
	sfx_player.stream = stream
	sfx_player.volume_db = volume_db
	sfx_player.pitch_scale = pitch
	sfx_player.play()

func _make_tone(freq: float, duration: float, volume: float, slide_up: bool = false) -> AudioStreamWAV:
	var mix_rate: int = 22050
	var frames: int = int(duration * mix_rate)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frames * 2)
	for i: int in range(frames):
		var t: float = float(i) / float(mix_rate)
		var f: float = freq * (1.0 + (t / duration) * 0.3) if slide_up else freq
		var env: float = volume * (1.0 - float(i) / float(frames))
		# soft attack
		var attack: float = minf(1.0, float(i) / (mix_rate * 0.01))
		var sample: float = sin(TAU * f * t) * env * attack
		var v: int = int(clampf(sample, -1.0, 1.0) * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream

func _make_chord(freqs: Array[float], duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate: int = 22050
	var frames: int = int(duration * mix_rate)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frames * 2)
	for i: int in range(frames):
		var t: float = float(i) / float(mix_rate)
		var env: float = volume * (1.0 - float(i) / float(frames))
		var attack: float = minf(1.0, float(i) / (mix_rate * 0.01))
		var sample: float = 0.0
		for f: float in freqs:
			sample += sin(TAU * f * t)
		sample = (sample / maxf(1.0, float(freqs.size()))) * env * attack
		var v: int = int(clampf(sample, -1.0, 1.0) * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream

func _make_music_loop() -> AudioStreamWAV:
	# Simple calm ambient pad: layered sines with slow envelope, loopable
	var mix_rate: int = 22050
	var duration: float = 4.0
	var frames: int = int(duration * mix_rate)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frames * 2)
	var notes: Array[float] = [261.63, 329.63, 392.0, 523.25] # C major pad
	for i: int in range(frames):
		var t: float = float(i) / float(mix_rate)
		var loop_env: float = 0.5 - 0.5 * cos(TAU * float(i) / float(frames)) # seamless loop
		var sample: float = 0.0
		for j: int in range(notes.size()):
			var f: float = notes[j]
			var detune: float = 1.0 + 0.002 * sin(TAU * 0.2 * t + float(j))
			sample += sin(TAU * f * detune * t) * (0.18 / (1.0 + float(j) * 0.2))
		# gentle low pulse
		sample += sin(TAU * 130.81 * t) * 0.05
		sample *= (0.35 + 0.25 * loop_env)
		var v: int = int(clampf(sample, -1.0, 1.0) * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream
