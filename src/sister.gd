extends CharacterBody2D
## Each sheet has one row per compass heading, painted at 1.5x. Feet are anchored at (120,272) in a 240x300 cell.
var who: int
var sheets: Dictionary
var heading := 0
var elapsed := 0.0
var clip := ""
var hop := 0.0
var height_level := 0.0
var boost := 1.0
var lift := 58.0
var bulk := 1.0

func initialize(id: int, textures: Dictionary) -> void:
	who = id
	sheets = textures.duplicate()
	for key in ["idle","walk","run"]:sheets[key+str(id)] = load("res://art/world/"+key+str(id)+".png")
	show_pose("idle", 0)

func show_pose(key: String, delta: float) -> void:
	if key != clip:
		clip = key
		elapsed = 0
		$Pose.frame = 0
		$Pose.texture = sheets[key + str(who)]
		$Pose.hframes = 8 if key == "idle" else 12
	var fps := 5.0 if key == "idle" else (14.0 if key == "walk" else 20.0)
	elapsed += delta
	$Pose.frame_coords = Vector2i(int(elapsed * fps) % $Pose.hframes, heading)
	var scale_factor := (1.0 + height_level * 0.055) * bulk / 1.5
	$Pose.scale = Vector2.ONE * scale_factor
	$Pose.position.y = -122.0 * scale_factor - lift * bulk * sin(hop * PI)

func step(direction: Vector2, fast: bool, delta: float) -> void:
	if hop > 0.0:
		hop = fmod(hop + delta * 1.88, 1.0) if hop + delta * 1.88 < 1.0 else 0.0
	var speed := (343.0 if who == 1 else 300.0) if fast else 182.0
	velocity = direction.limit_length(1.0) * speed * boost
	if velocity.length_squared() > 0.01:
		heading = posmod(roundi(atan2(direction.x,direction.y) * 4.0 / PI),8)
		move_and_slide()
	show_pose(("run" if fast else "walk") if velocity.length_squared() > 0.01 else "idle", delta)
