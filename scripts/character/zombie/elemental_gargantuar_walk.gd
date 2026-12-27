extends Node2D

const WALK := preload("res://animation/character/zombie/024_zombie_gargantuar/Zombie_gargantuar_walk.tres")
const WALK_STATE := &"Zombie_gargantuar_walk"
const TORSO := ^"Body/BodyCorrect/Zombie_gargantua_body1"
const BACK_BOOT := ^"Body/BodyCorrect/Zombie_gargantua_innerleg_foot"
const FRONT_BOOT := ^"Body/BodyCorrect/Zombie_gargantuar_outerleg_foot"

# The seams follow the trousers and the overlap between the boots in each supplied portrait.
const ICE_TORSO := [Vector2(0, 0), Vector2(733, 0), Vector2(733, 631), Vector2(600, 631),
	Vector2(510, 679), Vector2(467, 712), Vector2(418, 746), Vector2(0, 746)]
const ICE_BACK_LEG := [Vector2(0, 738), Vector2(420, 738), Vector2(426, 778), Vector2(380, 778),
	Vector2(350, 819), Vector2(335, 854), Vector2(331, 1013), Vector2(0, 1013)]
const ICE_FRONT_LEG := [Vector2(416, 738), Vector2(467, 702), Vector2(510, 669), Vector2(600, 621),
	Vector2(733, 621), Vector2(733, 1013), Vector2(330, 1013), Vector2(330, 854),
	Vector2(349, 813), Vector2(379, 772), Vector2(420, 772)]
const FIRE_TORSO := [Vector2(0, 0), Vector2(1086, 0), Vector2(1086, 902), Vector2(852, 902),
	Vector2(753, 953), Vector2(666, 1036), Vector2(602, 1084), Vector2(0, 1084)]
const FIRE_BACK_LEG := [Vector2(0, 1072), Vector2(600, 1072), Vector2(602, 1116), Vector2(537, 1117),
	Vector2(500, 1179), Vector2(475, 1219), Vector2(471, 1448), Vector2(0, 1448)]
const FIRE_FRONT_LEG := [Vector2(594, 1073), Vector2(666, 1024), Vector2(753, 941), Vector2(852, 891),
	Vector2(1086, 891), Vector2(1086, 1448), Vector2(466, 1448), Vector2(469, 1219),
	Vector2(497, 1172), Vector2(533, 1108), Vector2(596, 1110)]


class MotionTrack:
	var position_track: int
	var rotation_track: int
	var rest_position: Vector2
	var rest_rotation: float

	func _init(path: NodePath) -> void:
		position_track = WALK.find_track(NodePath(String(path) + ":position"), Animation.TYPE_VALUE)
		rotation_track = WALK.find_track(NodePath(String(path) + ":rotation"), Animation.TYPE_VALUE)
		rest_position = WALK.track_get_key_value(position_track, 0)
		rest_rotation = WALK.track_get_key_value(rotation_track, 0)

	func pose(at: float, pivot: Vector2, distance_scale: Vector2, angle_scale: float) -> Transform2D:
		var point: Vector2 = WALK.value_track_interpolate(position_track, at)
		var angle: float = WALK.value_track_interpolate(rotation_track, at)
		var turn := angle_difference(rest_rotation, angle) * angle_scale
		return Transform2D(turn, pivot + (point - rest_position) * distance_scale - pivot.rotated(turn))


var playback: AnimationNodeStateMachinePlayback
var art_anchor: Vector2
var pixels_per_unit: float
var torso: Polygon2D
var back_leg: Polygon2D
var front_leg: Polygon2D
var hip: Vector2
var back_ankle: Vector2
var front_ankle: Vector2
var bend_start: float
var bend_end: float
var torso_motion := MotionTrack.new(TORSO)
var back_motion := MotionTrack.new(BACK_BOOT)
var front_motion := MotionTrack.new(FRONT_BOOT)
var previous_frame := -1.0


func setup(art: Texture2D, fire: bool, pose_source: AnimationNodeStateMachinePlayback, anchor: Vector2, scale_inverse: float) -> void:
	playback = pose_source
	art_anchor = anchor
	pixels_per_unit = scale_inverse
	back_leg = make_piece("BackLeg", art, FIRE_BACK_LEG if fire else ICE_BACK_LEG)
	front_leg = make_piece("FrontLeg", art, FIRE_FRONT_LEG if fire else ICE_FRONT_LEG)
	torso = make_piece("TorsoAndBall", art, FIRE_TORSO if fire else ICE_TORSO)
	hip = (Vector2(706, 1028) if fire else Vector2(490, 708)) - art_anchor
	back_ankle = (Vector2(439, 1148) if fire else Vector2(302, 799)) - art_anchor
	front_ankle = (Vector2(682, 1212) if fire else Vector2(471, 844)) - art_anchor
	bend_start = (1090.0 if fire else 750.0)
	bend_end = (1165.0 if fire else 814.0)
	apply_frame(0.0)


func make_piece(piece_name: String, art: Texture2D, outline: Array) -> Polygon2D:
	var piece := Polygon2D.new()
	piece.name = piece_name
	piece.texture = art
	piece.material = get_parent().material
	piece.uv = PackedVector2Array(outline)
	var vertices := PackedVector2Array()
	for uv in piece.uv:
		vertices.append(uv - art_anchor)
	piece.polygon = vertices
	add_child(piece)
	return piece


func _process(_delta: float) -> void:
	var frame := 0.0
	if playback.get_current_node() == WALK_STATE:
		frame = fposmod(playback.get_current_play_position(), WALK.length)
	if not is_equal_approx(frame, previous_frame):
		apply_frame(frame)


func apply_frame(frame: float) -> void:
	previous_frame = frame
	var torso_pose := torso_motion.pose(frame, hip, Vector2(0.14, 0.20) * pixels_per_unit, 0.28)
	var back_pose := back_motion.pose(frame, back_ankle, Vector2(0.42, 0.43) * pixels_per_unit, 0.55)
	var front_pose := front_motion.pose(frame, front_ankle, Vector2(0.42, 0.43) * pixels_per_unit, 0.55)
	torso.transform = torso_pose
	pose_leg(back_leg, torso_pose, back_pose)
	pose_leg(front_leg, torso_pose, front_pose)


func pose_leg(piece: Polygon2D, torso_pose: Transform2D, foot_pose: Transform2D) -> void:
	var polygon := PackedVector2Array()
	for uv in piece.uv:
		var rest := uv - art_anchor
		var bend := smoothstep(bend_start, bend_end, uv.y)
		polygon.append((torso_pose * rest).lerp(foot_pose * rest, bend))
	piece.polygon = polygon
