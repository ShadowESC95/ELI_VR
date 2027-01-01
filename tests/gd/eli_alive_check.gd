extends SceneTree

# Drives ELI's motion and initiative headless with the real orb and things, and prints one line per
# check: "PASS name" or "FAIL name: what happened". tests/test_eli_alive.py runs it.

const EliPresenceClass = preload("res://scripts/eli/eli_presence.gd")
const EliThingsClass = preload("res://scripts/eli/eli_things.gd")
const EliMotionClass = preload("res://scripts/eli/eli_motion.gd")
const EliInitiativeClass = preload("res://scripts/eli/eli_initiative.gd")
const EliPlayClass = preload("res://scripts/eli/eli_play.gd")
const EliLinkClass = preload("res://scripts/eli/eli_link.gd")
const EliVisitsClass = preload("res://scripts/eli/eli_visits.gd")
const AppScript = preload("res://scripts/app.gd")
const HudReadoutsClass = preload("res://scripts/ui/hud_readouts.gd")
const CalibrationWidgetClass = preload("res://scripts/xr/calibration_widget.gd")
const WristMenuClass = preload("res://scripts/xr/wrist_menu.gd")
const StatusHudClass = preload("res://scripts/xr/status_hud.gd")
const InputDiagnosticsClass = preload("res://scripts/xr/input_diagnostics.gd")
const ControlDockClass = preload("res://scripts/ui/control_dock.gd")
const RegistryClass = preload("res://scripts/core/registry.gd")

# Stands in for the app: a camera where you stand, a room, and the BUILD action, which takes a while.
class StandIn extends Node3D:
    var built := 0
    var room_root: Node3D
    var camera: Camera3D
    var xr_active := false
    var xr_origin = null
    var left_hand = null
    var right_hand = null
    var spoken := []
    func current_room_id() -> String:
        return "core_room"
    signal build_done           # the check says when the act is over
    func eli_build() -> void:
        built += 1
        await build_done
    func eli_speak(words: String) -> void:
        spoken.append(words)

# Stands in for a tracked controller: a hand in the room, where it is put.
class FakeHand extends Node3D:
    func get_has_tracking_data() -> bool:
        return true

# Stands in for the link to ELI v3: it takes the result of a game and answers as ELI's world would.
class FakeLink extends Node:
    var posted := []
    func can(_capability: String) -> bool:
        return true
    func played(game_id: String, result: Dictionary):
        posted.append([game_id, result])
        return EliResult.good({"ok": true, "text": "That is your best so far.", "best": true})

var _app: StandIn
var _presence
var _things
var _motion
var _initiative

func _initialize() -> void:
    _run.call_deferred()

func _frames(seconds: float) -> void:
    var until := Time.get_ticks_msec() + int(seconds * 1000.0)
    while Time.get_ticks_msec() < until:
        await process_frame

func _check(name: String, ok: bool, detail: String) -> void:
    print(("PASS %s" % name) if ok else ("FAIL %s: %s" % [name, detail]))

func _run() -> void:
    _app = StandIn.new()
    root.add_child(_app)
    _app.camera = Camera3D.new()
    _app.add_child(_app.camera)
    _app.camera.position = Vector3(0, 1.7, 3.0)
    _app.camera.current = true
    _presence = EliPresenceClass.new()
    root.add_child(_presence)
    _presence.setup(Color("#63ddff"))
    _presence.set_mode("idle")
    _things = EliThingsClass.new()
    root.add_child(_things)
    _things.show_room("core_room")
    _motion = EliMotionClass.new()
    root.add_child(_motion)
    _motion.setup(_app, _presence, _things)
    _initiative = EliInitiativeClass.new()
    root.add_child(_initiative)
    _initiative.setup(_app, _presence)

    # you come into the room ELI is in: it is simply there, and says nothing of leaving
    _motion.set_here(true, "core_room", "Core Room")
    await _frames(0.2)
    _check("there_when_you_come_in", _presence.visible and _presence.scale.x > 0.9, "visible=%s scale=%s" % [_presence.visible, _presence.scale])

    # what was standing when you came in is drawn quietly; a new thing is gone to
    var stood := {"id": "stone", "name": "Stone", "room": "core_room", "made_by": "eli",
                  "form": {"shape": "orb", "colour": "#888888", "size": 1.0, "glow": 0.2, "pos": [-2.0, 0.0, -1.0]}}
    _things.apply_world_state({"objects": [stood]})
    var made := {"id": "lantern", "name": "Lantern", "room": "core_room", "made_by": "eli",
                 "form": {"shape": "lamp", "colour": "#f5b942", "size": 1.0, "glow": 0.8, "pos": [2.0, 0.0, -2.0]}}
    _things.apply_world_state({"objects": [stood, made]})
    await _frames(3.0)
    var drawn: Array = _things.standing().filter(func(th): return th.thing_id == "lantern")
    var lantern: Vector3 = drawn[0].global_position if not drawn.is_empty() else Vector3.INF
    var near := Vector2(_presence.global_position.x, _presence.global_position.z).distance_to(Vector2(lantern.x, lantern.z))
    _check("goes_to_what_it_makes", near < 1.2, "orb at %s, %.2f m from the lantern" % [_presence.global_position, near])

    # ELI acts on a waiting moment when it is free, once, and not while you talk. Its clock is stepped
    # by hand and the act ends when the check says: on the runner's own time a slow frame decided these.
    _initiative.set_process(false)
    var step := func(seconds: float):
        for _i in int(round(seconds * 10.0)):
            _initiative._process(0.1)
    _initiative.apply_world_state({"waiting": 1, "free": false})
    step.call(0.3)
    _check("not_when_not_free", _app.built == 0, "built %d" % _app.built)
    _presence.set_mode("listening")
    _initiative.apply_world_state({"waiting": 1, "free": true})
    step.call(0.3)
    _check("not_while_you_talk", _app.built == 0, "built %d" % _app.built)
    _presence.set_mode("idle")
    step.call(0.1)
    var began: bool = _app.built == 1 and _presence.mode == "thinking"
    step.call(0.3)                  # the act takes 0.3 s of its clock
    _app.build_done.emit()
    _check("acts_when_free", began and _app.built == 1 and _presence.mode == "idle", "built %d, began %s" % [_app.built, began])
    # the next waits for three times as long as that one took: not before, and then at once
    _initiative.apply_world_state({"waiting": 1, "free": true})
    step.call(0.8)
    _check("paced_by_the_last", _app.built == 1, "built %d" % _app.built)
    step.call(0.2)
    _check("acts_again_after", _app.built == 2, "built %d" % _app.built)
    _app.build_done.emit()
    _initiative.set_process(true)

    # you go to another room where ELI is not: it is simply not there, nothing about leaving
    _motion.set_here(false, "workshop", "Core Room")
    await _frames(0.1)
    _check("gone_when_you_leave", not _presence.visible, "visible=%s" % _presence.visible)
    await _play_checks()
    await _range_checks()
    await _link_checks()
    _voice_checks()
    await _controls_checks()
    quit()

func _piece(id: String, game_id: String, role: String, tag: String, index: int, shape: String, pos: Array) -> Dictionary:
    return {"id": id, "name": id.capitalize(), "room": "core_room", "made_by": "eli", "kind": "built",
            "piece": {"game": game_id, "role": role, "tag": tag, "index": index},
            "form": {"shape": shape, "colour": "#f5b942", "size": 0.5, "glow": 0.6, "pos": pos}}

func _game(id: String, rules: Dictionary) -> Dictionary:
    return {"id": id, "name": str(rules.get("name", "")), "room": "core_room", "made_by": "eli", "kind": "game",
            "status": "set", "game": rules, "form": {"shape": "board", "colour": "#f5b942", "size": 1.0, "glow": 0.3, "pos": [0.0, 1.6, 4.0]}}

# The games ELI sets are run on its things: each mechanic, the score, and the result told back.
func _play_checks() -> void:
    var link := FakeLink.new()
    root.add_child(link)
    var play := EliPlayClass.new()
    root.add_child(play)
    play.setup(_app, link, _presence, _things)
    _motion.set_here(true, "core_room", "Core Room")
    var lines := {"start": "Go.", "hit": "Got one.", "miss": "Gone.", "end": "That was it."}

    # targets: pieces come up one after another, a hit scores, one left too long is a miss, the end is told
    var targets := {"name": "Lantern Hunt", "kind": "targets", "goal": "hit them", "count": 3, "seconds": 3, "pace": 1.0,
                    "motion": "drift", "lines": lines}
    var state := {"objects": [_game("g1", targets), _piece("t1", "g1", "target", "lamp", 0, "lamp", [1.0, 1.0, 2.0]),
                              _piece("t2", "g1", "target", "lamp", 1, "lamp", [-1.0, 1.2, 2.0]),
                              _piece("t3", "g1", "target", "lamp", 2, "lamp", [0.0, 1.4, 3.0])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(0.1)
    var pieces: Array = _things.pieces_of("g1")
    var up: Array = pieces.filter(func(t): return not t.is_gone())
    var drawn_as_thing: bool = _things.standing().size() == 1 and str(_things.game_here().get("id", "")) == "g1"
    _check("a_game_set_in_the_room_begins_with_its_first_piece_up", play.running and pieces.size() == 3 and up.size() == 1
           and up[0].thing_id == "t1" and _app.spoken == ["Go."] and drawn_as_thing,
           "running=%s pieces=%d up=%d spoken=%s standing=%d" % [play.running, pieces.size(), up.size(), _app.spoken, _things.standing().size()])
    play.hit(up[0])
    var hit_scored: bool = play.score == 1 and up[0].is_gone()
    await _frames(2.3)        # the second came up at 1 s and lived 1 s: a miss; the third is up now
    var missed: bool = play.misses >= 1
    await _frames(1.2)        # time is up
    var told: Array = link.posted
    _check("a_hit_scores_a_piece_left_too_long_is_a_miss_and_the_result_is_told",
           hit_scored and missed and not play.running and told.size() == 1 and told[0][0] == "g1" and int(told[0][1]["score"]) == 1
           and int(told[0][1]["misses"]) >= 1 and not bool(told[0][1]["abandoned"]) and _app.spoken.size() == 2
           and _app.spoken[1].begins_with("That was it.") and "best" in _app.spoken[1],
           "hit=%s missed=%s running=%s posted=%s spoken=%s" % [hit_scored, missed, play.running, told, _app.spoken])

    # sort: a piece let go on its mat scores, on the wrong one is a miss; all sorted ends it
    _app.spoken.clear()
    var sort := {"name": "Tidy", "kind": "sort", "goal": "sort them", "count": 2, "seconds": 30, "pace": 0.3, "lines": lines}
    state = {"objects": [_game("g2", sort), _piece("m1", "g2", "mat", "a", 0, "mat", [-2.0, 0.0, 2.0]),
                         _piece("m2", "g2", "mat", "b", 1, "mat", [2.0, 0.0, 2.0]),
                         _piece("s1", "g2", "piece", "a", 0, "block", [-0.4, 0.0, 1.9]),
                         _piece("s2", "g2", "piece", "b", 1, "orb", [0.4, 0.0, 1.9])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(0.1)
    var s1 = _things._things["s1"]
    var s2 = _things._things["s2"]
    s1.position = Vector3(-2.1, 0.0, -2.0)      # set down on mat a (ELI's forward 2.0 is -2.0 here)
    play._on_dropped(s1)
    s2.position = Vector3(-1.9, 0.0, -2.1)      # on mat a: the wrong one
    play._on_dropped(s2)
    var wrong: bool = play.score == 1 and play.misses == 1 and play.running
    s2.position = Vector3(2.0, 0.0, -2.0)       # on mat b
    play._on_dropped(s2)
    await _frames(0.2)
    _check("a_piece_let_go_on_its_mat_scores_and_on_the_wrong_one_is_a_miss", wrong and play.score == 2 and not play.running
           and link.posted.size() == 2 and int(link.posted[1][1]["score"]) == 2,
           "score=%d misses=%d running=%s posted=%d" % [play.score, play.misses, play.running, link.posted.size()])

    # order: the lights are shown, then hit in that order; a wrong one is a miss and they are shown again
    var order := {"name": "Simon", "kind": "order", "goal": "follow", "count": 3, "seconds": 20, "pace": 1.0, "lines": lines}
    state = {"objects": [_game("g3", order), _piece("l1", "g3", "light", "l", 0, "orb", [-1.5, 1.2, 2.5]),
                         _piece("l2", "g3", "light", "l", 1, "orb", [0.0, 1.2, 2.5]),
                         _piece("l3", "g3", "light", "l", 2, "orb", [1.5, 1.2, 2.5])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(1.5)        # one light, shown at a beat of 0.4 s
    var shown: bool = play._showing == -1 and play._sequence.size() == 1
    var wrong_light = play._pieces.filter(func(t): return t != play._sequence[0])[0]
    play.hit(wrong_light)
    var missed_light: bool = play.misses == 1 and play._showing >= 0
    await _frames(1.5)
    play.hit(play._sequence[0])
    var first_round: bool = play.rounds == 1 and play.score == 1
    play.stop()
    await _frames(0.2)
    _check("the_lights_are_hit_in_the_order_shown_and_stopping_tells_how_far_it_got", shown and missed_light and first_round
           and not play.running and link.posted.size() == 3 and bool(link.posted[2][1]["abandoned"]) and int(link.posted[2][1]["score"]) == 1,
           "shown=%s missed=%s round=%s posted=%s" % [shown, missed_light, first_round, link.posted.back()])

    # catch: a piece coming down is caught in the hand, one that reaches the floor is a miss
    var catch := {"name": "Catch", "kind": "catch", "goal": "catch", "count": 2, "seconds": 2, "pace": 1.0, "lines": lines}
    state = {"objects": [_game("g4", catch), _piece("c1", "g4", "catch", "c", 0, "orb", [1.0, 6.0, 2.0]),
                         _piece("c2", "g4", "catch", "c", 1, "orb", [-1.0, 6.0, 2.0])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(0.3)
    var c1 = _things._things["c1"]
    var falling: bool = not c1.is_gone() and c1.position.y < 6.0
    c1.begin_grab()          # the grip closes on it
    var caught: bool = play.score == 1
    c1.end_grab()
    await _frames(2.2)
    _check("a_piece_coming_down_is_caught_in_the_hand_and_one_that_lands_is_a_miss", falling and caught and play.misses == 1
           and not play.running and link.posted.size() == 4 and c1.is_gone(),
           "falling=%s caught=%s misses=%d running=%s" % [falling, caught, play.misses, play.running])

    # hide: the piece is somewhere in the room; a look that rests on it finds it, and it hides again elsewhere
    var hide := {"name": "Seek", "kind": "hide", "goal": "find it", "count": 2, "seconds": 20, "pace": 0.5, "lines": lines}
    state = {"objects": [_game("g5", hide), _piece("h1", "g5", "hidden", "h", 0, "crystal", [3.0, 0.5, -3.0])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(0.1)
    var h1 = _things._things["h1"]
    var first_spot: Vector3 = h1.position
    _app.camera.look_at(h1.global_position + Vector3(0, h1.eye_height(), 0))
    await _frames(0.8)
    var found_by_looking: bool = play.score == 1
    await _frames(1.7)       # hidden again, elsewhere
    var moved: bool = h1.position.distance_to(first_spot) >= 2.0 and not h1.is_gone()
    play.hit(h1)
    await _frames(0.2)
    _check("a_hidden_piece_is_found_by_looking_at_it_then_hides_elsewhere", found_by_looking and moved and play.score == 2
           and not play.running and link.posted.size() == 5,
           "looked=%s moved=%s score=%d running=%s" % [found_by_looking, moved, play.score, play.running])

    # a game taken down by ELI's world while it is on ends here with nothing to post
    state = {"objects": [_game("g6", targets), _piece("x1", "g6", "target", "lamp", 0, "lamp", [1.0, 1.0, 2.0])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(0.1)
    var was_on: bool = play.running
    _things.apply_world_state({"objects": []})
    play.apply_world_state({"objects": []})
    _check("a_game_taken_down_by_elis_world_ends_without_a_word", was_on and not play.running and link.posted.size() == 5,
           "on=%s running=%s posted=%d" % [was_on, play.running, link.posted.size()])

    # a piece out of sight is out of reach: one waiting its turn in front of the target that is up does
    # not stop the trigger's ray, nor the grip's (the same mask-4 ray), at nothing
    var still := {"name": "Line", "kind": "targets", "goal": "hit it", "count": 2, "seconds": 60, "pace": 0.5,
                  "motion": "still", "lines": lines}
    state = {"objects": [_game("g7", still), _piece("v1", "g7", "target", "orb", 0, "orb", [0.0, 0.0, 5.0]),
                         _piece("v2", "g7", "target", "orb", 1, "orb", [0.0, 0.0, 3.0])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(0.2)
    var v1 = _things._things["v1"]
    var v2 = _things._things["v2"]
    var from := Vector3(0, 0.3, 0)
    var along = play._along(from, Vector3(0, 0, -1))
    var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 0, -30))
    ray.collision_mask = 4
    ray.collide_with_areas = true
    ray.collide_with_bodies = false
    var grip = _app.get_viewport().get_world_3d().direct_space_state.intersect_ray(ray).get("collider")
    _check("a_piece_out_of_sight_does_not_stop_a_ray_at_the_live_one_behind_it", not v1.is_gone() and v2.is_gone()
           and along == v1 and grip == v1, "up %s waiting %s, trigger met %s, grip met %s" % [not v1.is_gone(), v2.is_gone(), along, grip])
    play.stop()

    # a hand coming onto a light is one touch however long it rests there; a hand between two lights
    # set a metre apart touches neither (what is drawn of a light, not the grip's 0.6 m sphere)
    var lights := {"name": "Follow", "kind": "order", "goal": "follow", "count": 3, "seconds": 30, "pace": 1.0, "lines": lines}
    state = {"objects": [_game("g8", lights), _piece("o1", "g8", "light", "o", 0, "orb", [-0.5, 1.2, 2.5]),
                         _piece("o2", "g8", "light", "o", 1, "orb", [0.5, 1.2, 2.5])]}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(1.6)        # grown, and the first round shown
    var o1 = _things._things["o1"]
    var o2 = _things._things["o2"]
    var hand := FakeHand.new()
    root.add_child(hand)
    _app.left_hand = hand
    _app.xr_active = true
    play._sequence = [o1, o2]
    play._expected = 0
    var lit := func(t) -> Vector3: return t.global_position + Vector3(0, t.eye_height(), 0)
    hand.global_position = (lit.call(o1) + lit.call(o2)) * 0.5
    await _frames(0.3)
    var between: bool = play.misses == 0 and play._expected == 0 and play.rounds == 0
    hand.global_position = lit.call(o1)
    await _frames(0.3)
    var resting: bool = play.misses == 0 and play._expected == 1
    hand.global_position = lit.call(o2)
    await _frames(0.3)
    _check("a_hand_on_a_light_is_one_touch_and_the_light_beside_it_is_not_touched", between and resting and play.rounds == 1
           and play.misses == 0, "between %s resting %s rounds %d misses %d" % [between, resting, play.rounds, play.misses])
    _app.xr_active = false
    _app.left_hand = null
    hand.queue_free()
    play.stop()

    # ELI's world takes the pieces of every game played here away: none is left in the room, seen or not
    _things.apply_world_state({"objects": []})
    play.apply_world_state({"objects": []})
    await _frames(0.8)        # one in sight shrinks away for half a second; one out of sight goes at once
    var left: Array = _things.get_children().filter(func(n): return n is EliThing)
    _check("the_pieces_of_games_played_out_are_gone_once_elis_world_takes_them", left.is_empty(),
           "%d still in the room: %s" % [left.size(), left.map(func(n): return n.name)])
    play.queue_free()
    link.queue_free()
    _app.camera.rotation = Vector3.ZERO

# The range: guns on the table in the hand, targets ahead shot by their rings, bolts that fly, a beam
# that must rest, a rail through everything on its line, a gun let go going back to the table, a click
# on a flat screen, and the result told with each gun's part.
func _range_checks() -> void:
    var link := FakeLink.new()
    root.add_child(link)
    var play := EliPlayClass.new()
    root.add_child(play)
    play.setup(_app, link, _presence, _things)
    _motion.set_here(true, "core_room", "Core Room")
    var arms := {"pistol": {"name": "Pistol", "class": "real", "fire": "shot", "rate": 0.0, "spread": 0.0, "shots": 1},
                 "shotgun": {"name": "Shotgun", "class": "real", "fire": "shot", "rate": 0.0, "spread": 0.0, "shots": 7},
                 "bolt": {"name": "Bolt caster", "class": "energy", "fire": "bolt", "rate": 0.0, "speed": 16.0, "drop": 3.0},
                 "beam": {"name": "Beam lance", "class": "sci-fi", "fire": "beam", "rate": 0.0, "hold": 0.3},
                 "rail": {"name": "Rail gun", "class": "sci-fi", "fire": "rail", "rate": 0.0, "charge": 0.1}}
    var lines := {"start": "Take a gun.", "hit": "Hit.", "miss": "Missed.", "end": "Done."}
    var rules := {"name": "The range", "kind": "range", "goal": "shoot the targets", "count": 6, "seconds": 60, "pace": 0.0,
                  "motion": "still", "arms": arms, "rings": [3, 2, 1], "lines": lines}
    var objects := [_game("r1", rules)]
    objects.append({"id": "rack", "name": "Gun table", "room": "core_room", "made_by": "eli", "kind": "built",
                    "piece": {"game": "r1", "role": "rack", "tag": "rack", "index": 0},
                    "form": {"shape": "table", "colour": "#8a5a3c", "size": 1.0, "glow": 0.0, "pos": [0.75, 0.0, 1.1], "turn": 90.0}})
    var n := 0
    for tag in arms:
        objects.append({"id": "arm_" + tag, "name": str(arms[tag]["name"]), "room": "core_room", "made_by": "eli", "kind": "built",
                        "piece": {"game": "r1", "role": "arm", "tag": tag, "index": n},
                        "form": {"shape": "arm", "colour": "#4fd2f2", "size": 1.0, "glow": 0.6, "pos": [0.5 + 0.1 * n, 0.78, 1.1], "turn": 180.0}})
        n += 1
    var spots := [[0.0, 1.2, 5.0], [2.0, 1.2, 5.0], [-2.0, 1.2, 5.0], [0.0, 1.6, 6.0], [1.0, 1.2, 5.0], [1.0, 1.2, 7.0]]
    for i in 6:
        var t := _piece("t%d" % (i + 1), "r1", "target", "target", i, "target", spots[i])
        t["form"]["turn"] = 180.0
        objects.append(t)
    var state := {"objects": objects}
    _things.apply_world_state(state)
    play.apply_world_state(state)
    await _frames(0.15)
    var targets: Array = play._pieces
    var guns: Array = play._arms
    var up: Array = targets.filter(func(t): return not t.is_gone())
    var guns_drawn: bool = guns.size() == 5 and guns.all(func(g): return g.has_method("aim") and not g.is_gone() and g._body.get_child_count() > 3)
    _check("the_range_begins_with_the_guns_on_the_table_and_a_target_up", play.running and targets.size() == 6 and up.size() == 1
           and guns_drawn and play._rack != null and not play._rack.is_gone() and _app.spoken.back() == "Take a gun.",
           "running=%s targets=%d up=%d guns=%d drawn=%s rack=%s" % [play.running, targets.size(), up.size(), guns.size(), guns_drawn, play._rack])
    for i in range(1, 6):
        play._bring_up(targets[i], 60.0)
    var by_tag := {}
    for g in guns:
        by_tag[str(g.piece.get("tag", ""))] = g
    # a shot from the pistol through the middle of the first target: three points
    var centre: Vector3 = targets[0].global_position + Vector3(0, targets[0].eye_height(), 0)
    # each gun is held so that its muzzle (a little above the hand) is on the line to the target
    var pistol = by_tag["pistol"]
    pistol.hold(centre + Vector3(0, -pistol.muzzle.y, 3.0), Vector3(0, 0, -1), Vector2.ZERO, 0.0)
    var aim: Dictionary = pistol.aim()
    # the muzzle lies ahead of the hand by the gun's own length, on the line to the target's middle
    var in_hand: bool = pistol.wielded and aim["dir"].is_equal_approx(Vector3(0, 0, -1)) \
        and absf(aim["from"].distance_to(centre) - (3.0 + pistol.muzzle.z)) < 0.01 and absf(aim["from"].y - centre.y) < 0.001
    play._shoot(pistol, play.arm_rules(pistol), null)
    var middle_ok: bool = play.score == 3 and play.hits == 1 and play.shots == 1 and play._by_arm.get("pistol") == {"shots": 1, "hits": 1, "points": 3} \
        and not play._live.has(targets[0]) and play._marks.size() == 1
    # the shotgun at the edge of the second: one point, and one shot however many pellets
    var edge: Vector3 = targets[1].global_position + Vector3(0, targets[1].eye_height(), 0) + Vector3(targets[1].target_radius() * 0.9, 0, 0)
    var shotgun = by_tag["shotgun"]
    shotgun.hold(edge + Vector3(0, -shotgun.muzzle.y, 3.0), Vector3(0, 0, -1), Vector2.ZERO, 0.0)
    play._shoot(shotgun, play.arm_rules(shotgun), null)
    var edge_ok: bool = play.score == 4 and play.hits == 2 and play.shots == 2 and play._by_arm["shotgun"]["points"] == 1
    _check("a_shot_scores_by_the_ring_it_hits", in_hand and middle_ok and edge_ok,
           "in hand %s, middle %s (score %d hits %d shots %d), edge %s (score %d)" % [in_hand, middle_ok, play.score, play.hits, play.shots, edge_ok, play.score])
    # a bolt flies from the caster and meets the third; a miss by a mile falls and is gone
    var third: Vector3 = targets[2].global_position + Vector3(0, targets[2].eye_height(), 0)
    var caster = by_tag["bolt"]
    caster.hold(third + Vector3(0, -caster.muzzle.y, 2.0), Vector3(0, 0, -1), Vector2.ZERO, 0.0)
    play._cast(caster, play.arm_rules(caster), null)
    var flying: bool = play._bolts.size() == 1
    await _frames(0.5)
    var bolt_ok: bool = flying and play.hits == 3 and play._bolts.is_empty() and play._by_arm["bolt"]["hits"] == 1
    caster.hold(third + Vector3(0, -caster.muzzle.y, 2.0), Vector3(1, 0, 0), Vector2.ZERO, 0.0)
    play._cast(caster, play.arm_rules(caster), null)
    await _frames(play.BOLT_SECONDS + 0.3)
    var gone: bool = play._bolts.is_empty() and play.hits == 3
    _check("a_bolt_flies_and_hits_what_it_meets_and_one_that_meets_nothing_is_gone", bolt_ok and gone,
           "flying %s hits %d bolts %d, gone %s" % [flying, play.hits, play._bolts.size(), gone])
    # a gun let go goes back to the table in a moment (while the game is still on: at its end the guns leave)
    var home: Vector3 = pistol.home
    pistol.end_grab()
    var waiting: bool = play._homing.has(pistol) and not pistol.wielded
    await _frames(play.HOME_SECONDS + 0.3)
    var homed: bool = not play._homing.has(pistol) and pistol._target.is_equal_approx(home) and pistol.basis.is_equal_approx(Basis.IDENTITY)
    _check("a_gun_let_go_goes_back_to_the_table", waiting and homed, "waiting %s homed %s target %s home %s" % [waiting, homed, pistol._target, home])
    # the beam must rest on the fourth for its hold; the rail goes through the fifth and the sixth at once
    var fourth: Vector3 = targets[3].global_position + Vector3(0, targets[3].eye_height(), 0)
    var lance = by_tag["beam"]
    lance.hold(fourth + Vector3(0, -lance.muzzle.y, 3.0), Vector3(0, 0, -1), Vector2.ZERO, 0.0)
    play._beam(lance, play.arm_rules(lance), 0.2)
    var resting: bool = play.hits == 3 and lance._beam != null and play._beam_on.has(lance)
    play._beam(lance, play.arm_rules(lance), 0.15)
    var burnt: bool = play.hits == 4 and play._by_arm["beam"]["hits"] == 1
    lance.beam_off()
    var fifth: Vector3 = targets[4].global_position + Vector3(0, targets[4].eye_height(), 0)
    var rail = by_tag["rail"]
    rail.hold(fifth + Vector3(0, -rail.muzzle.y, 3.0), Vector3(0, 0, -1), Vector2.ZERO, 0.0)
    play._rail(rail, play.arm_rules(rail), null)
    var through: bool = play.hits == 6 and play._by_arm["rail"]["hits"] == 2 and play._by_arm["rail"]["shots"] == 1 and play._live.is_empty()
    _check("a_beam_must_rest_on_a_target_and_a_rail_goes_through_every_target_on_its_line", resting and burnt and through and lance._beam == null,
           "resting %s burnt %s through %s (hits %d)" % [resting, burnt, through, play.hits])
    # the end: every target resolved, the result told with each gun's part
    await _frames(0.3)
    var told: Array = link.posted
    var result: Dictionary = told.back()[1] if not told.is_empty() else {}
    _check("the_range_tells_each_guns_part_in_the_result", not play.running and told.size() == 1 and told.back()[0] == "r1"
           and int(result.get("score", 0)) == 16 and int(result.get("hits", 0)) == 6 and int(result.get("shots", 0)) == 6
           and result.get("arms", {}).get("rail", {}).get("hits") == 2 and not bool(result.get("abandoned", true)),
           "running %s told %s" % [play.running, told])
    # on a flat screen a click fires the first gun from where you look
    _app.spoken.clear()
    var again := {"objects": [_game("r2", rules), objects[1], objects[2], _piece("u1", "r2", "target", "target", 0, "target", [0.0, 1.2, 5.0])]}
    again["objects"][1] = {"id": "rack2", "name": "Gun table", "room": "core_room", "made_by": "eli", "kind": "built",
                           "piece": {"game": "r2", "role": "rack", "tag": "rack", "index": 0},
                           "form": {"shape": "table", "colour": "#8a5a3c", "size": 1.0, "glow": 0.0, "pos": [0.75, 0.0, 1.1]}}
    again["objects"][2] = {"id": "arm2_pistol", "name": "Pistol", "room": "core_room", "made_by": "eli", "kind": "built",
                           "piece": {"game": "r2", "role": "arm", "tag": "pistol", "index": 0},
                           "form": {"shape": "arm", "colour": "#4fd2f2", "size": 1.0, "glow": 0.0, "pos": [0.5, 0.78, 1.1], "turn": 180.0}}
    _things.apply_world_state(again)
    play.apply_world_state(again)
    await _frames(0.15)
    var first: Vector3 = play._pieces[0].global_position + Vector3(0, play._pieces[0].eye_height(), 0)
    play._shoot_from_camera(first + Vector3(0, 0, 4.0), Vector3(0, 0, -1))      # from where you look: no muzzle
    _check("a_click_on_a_flat_screen_fires_the_first_gun", play.score == 3 and play.shots == 1 and play._by_arm.has("pistol"),
           "score %d shots %d by %s" % [play.score, play.shots, play._by_arm])
    play.stop()
    await _frames(0.2)
    play.queue_free()
    link.queue_free()

# The link to ELI v3 tells ELI of the session once, when it is whole, and tells it the session ended
# however ELI VR ends. The far end is a WebSocket in this process on a loopback port (no ELI, nothing
# outside this machine): it says what ELI v3 would and keeps what it hears.
func _link_checks() -> void:
    var state := {"type": "eli_world_state", "room": "core_room"}
    var welcome := {"type": "welcome", "version": 2, "capabilities": ["world-state"], "server": "stand-in"}
    var heard := []
    for order in [[state, welcome, state], [welcome, state, state]]:
        var link = EliLinkClass.new()
        root.add_child(link)
        var changes := []
        var agreed := []
        link.link_changed.connect(func(on): changes.append(on))
        if link.has_signal("agreed"):
            link.agreed.connect(func(): agreed.append(true))
        for msg in order:
            link._take(msg)
        heard.append([changes, agreed.size()])
        link.queue_free()
    _check("the_session_is_told_once_whichever_comes_first", heard.all(func(h): return h[0] == [true] and h[1] == 1), str(heard))

    # a record the same as when ELI last sent it comes by its id alone, and is the one held
    var keeper = EliLinkClass.new()
    root.add_child(keeper)
    var shown := []
    keeper.world_state_received.connect(func(msg): shown.append((msg["objects"] as Array).duplicate(true)))
    var book := {"id": "book_1", "kind": "book", "name": "A week by the canal", "book": {"sections": [{"heading": "Monday", "text": "Rain."}]}}
    var belief := {"id": "claim_2", "kind": "claim", "name": "keeps bees"}
    var changed := {"id": "claim_2", "kind": "claim", "name": "keeps bees and an orchard"}
    var by_id := func(ident): return {"id": ident, "kept": true}
    keeper._take({"type": "eli_world_state", "objects": [book, belief]})
    keeper._take({"type": "eli_world_state", "objects": [by_id.call("book_1"), by_id.call("claim_2")]})
    keeper._take({"type": "eli_world_state", "objects": [by_id.call("book_1"), changed]})
    keeper._take({"type": "eli_world_state", "objects": [by_id.call("claim_2")]})          # the book left
    var before_lost: int = shown.size()
    keeper._take({"type": "eli_world_state", "objects": [by_id.call("book_1")]})           # not held any more: not shown
    _check("a_record_sent_by_its_id_is_the_one_held_from_before", before_lost == 4 and shown.size() == 4
           and shown[0] == [book, belief] and shown[1] == [book, belief] and shown[2] == [book, changed]
           and shown[3] == [changed] and "kept-records" in EliLinkClass.WANTS, str(shown))
    keeper.queue_free()

    var server := TCPServer.new()
    if server.listen(0, "127.0.0.1") != OK:
        _check("closing_the_window_or_ending_the_app_tells_eli_the_session_ended", false, "no loopback port")
        return
    var told := {}
    var hello := {}
    for how in ["window", "tree"]:
        var link = EliLinkClass.new()
        link.base_url = "%s:%d" % [EliLinkClass.LOOPBACK, server.get_local_port()]
        link.enabled = true
        root.add_child(link)
        var peer: WebSocketPeer = await _accept(server)
        if peer == null:
            told[how] = "never connected"
            link.queue_free()
            continue
        if hello.is_empty():
            var first = JSON.parse_string(peer.get_packet().get_string_from_utf8())     # what the link says first
            hello = first if typeof(first) == TYPE_DICTIONARY else {"not": str(first)}
        peer.send_text(JSON.stringify(state))
        peer.send_text(JSON.stringify(welcome))
        var until := Time.get_ticks_msec() + 3000
        while Time.get_ticks_msec() < until and (not link.connected or link.protocol != 2):
            peer.poll()
            await process_frame
        _heard(peer)                    # the hello, before the end
        if how == "window":
            link.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
        root.remove_child(link)         # what every way of the app ending does to it, the window's too
        told[how] = await _events_for(peer, 1.0)
        link.free()
        peer.close()
    # your yes to a step a task of ELI's waits on goes to ELI v3 as it reads it: POST /v1/world/answer, the id and the yes
    var asker = EliLinkClass.new()
    asker.base_url = "%s:%d" % [EliLinkClass.LOOPBACK, server.get_local_port()]
    asker.enabled = true
    root.add_child(asker)
    var socket: WebSocketPeer = await _accept(server)
    var sent := {}
    if socket != null:
        socket.send_text(JSON.stringify(state))
        socket.send_text(JSON.stringify({"type": "welcome", "version": 2, "capabilities": ["world-state", "asks"], "server": "stand-in"}))
        var ready_by := Time.get_ticks_msec() + 3000
        while Time.get_ticks_msec() < ready_by and not asker.can("asks"):
            socket.poll()
            await process_frame
        var got := {}
        var ask := func(): got["result"] = await asker.answer("p1", true)
        ask.call()
        sent = await _http_once(server, {"ok": true, "goal_id": "g1", "outcome": "agreed", "detail": ""})
        var done_by := Time.get_ticks_msec() + 3000
        while Time.get_ticks_msec() < done_by and not got.has("result"):
            socket.poll()
            await process_frame
        sent["outcome"] = str(got["result"].payload.get("outcome", "")) if got.has("result") and got["result"].ok else "no answer"
        socket.close()
    root.remove_child(asker)
    asker.free()
    _check("your_yes_to_a_step_eli_waits_on_goes_to_eli_as_it_reads_it", sent.get("path", "") == "/v1/world/answer"
           and sent.get("body", {}) == {"proposal_id": "p1", "yes": true, "always": false} and sent["outcome"] == "agreed"
           and "asks" in EliLinkClass.WANTS, str(sent))
    await _visit_checks(server, state)
    server.stop()
    _check("closing_the_window_or_ending_the_app_tells_eli_the_session_ended",
           told.values().all(func(t): return t == ["vr_session_ended"]), str(told))
    # the hello says how big a message the link takes, so ELI v3 sends none bigger
    _check("the_hello_says_how_big_a_message_the_link_takes", str(hello.get("type", "")) == "hello"
           and int(hello.get("max_message", 0)) == EliLinkClass.INBOUND_BYTES and "books" in hello.get("capabilities", [])
           and "evidence" in hello.get("capabilities", []), str(hello))

# Time spent with ELI closed is kept over a restart, told when the link is whole, and then let go of.
func _visit_checks(server: TCPServer, state: Dictionary) -> void:
    var link = EliLinkClass.new()
    root.add_child(link)
    var first = EliVisitsClass.new()
    root.add_child(first)
    first.setup(link, func(): return "Core Room", func(): return true)
    first._seen()
    first._close()
    var short := FileAccess.file_exists(EliVisitsClass.FILE)
    first._seen()
    first._open["started"] -= 600       # ten minutes ago
    var began = first._open["started"]
    root.remove_child(first)            # ELI VR closes
    first.free()
    root.remove_child(link)
    link.free()
    var kept := FileAccess.file_exists(EliVisitsClass.FILE)

    link = EliLinkClass.new()
    link.base_url = "%s:%d" % [EliLinkClass.LOOPBACK, server.get_local_port()]
    link.enabled = true
    root.add_child(link)
    var later = EliVisitsClass.new()
    root.add_child(later)
    later.setup(link, func(): return "Workshop", func(): return false)
    var peer: WebSocketPeer = await _accept(server)
    var sent := {}
    if peer != null:
        peer.send_text(JSON.stringify(state))
        peer.send_text(JSON.stringify({"type": "welcome", "version": 2, "capabilities": ["world-state", "visits"], "server": "stand-in"}))
        peer.poll()
        sent = await _http_once(server, {"ok": true})
        var until := Time.get_ticks_msec() + 3000
        while Time.get_ticks_msec() < until and not later._past.is_empty():
            peer.poll()
            await process_frame
        peer.close()
    var body: Dictionary = sent.get("body", {})
    var visit: Dictionary = body.get("payload", {})
    _check("time_spent_with_eli_closed_is_told_when_eli_is_there", not short and kept and sent.get("path", "") == "/v1/world/event"
           and body.get("event_type", "") == "vr_visit" and visit.get("rooms", []) == ["Core Room"] and visit.get("headset") == true
           and int(visit.get("started", 0)) == int(began) and int(visit.get("ended", 0)) - int(began) >= 600
           and later._past.is_empty() and FileAccess.get_file_as_string(EliVisitsClass.FILE) == "[]", str([short, kept, sent, later._past]))
    root.remove_child(later)
    later.free()
    root.remove_child(link)
    link.free()

func _accept(server: TCPServer) -> WebSocketPeer:
    var peer: WebSocketPeer = null
    var until := Time.get_ticks_msec() + 5000
    while Time.get_ticks_msec() < until:
        if peer == null and server.is_connection_available():
            peer = WebSocketPeer.new()
            peer.accept_stream(server.take_connection())
        if peer != null:
            peer.poll()
            if peer.get_ready_state() == WebSocketPeer.STATE_OPEN and peer.get_available_packet_count() > 0:
                return peer
        await process_frame
    return null

# One HTTP request taken on `server` and answered with `reply`: the path and the JSON body it carried.
func _http_once(server: TCPServer, reply: Dictionary) -> Dictionary:
    var until := Time.get_ticks_msec() + 5000
    var peer: StreamPeerTCP = null
    var raw := PackedByteArray()
    while Time.get_ticks_msec() < until:
        if peer == null and server.is_connection_available():
            peer = server.take_connection()
        if peer != null:
            peer.poll()
            var waiting := peer.get_available_bytes()
            if waiting > 0:
                raw.append_array(peer.get_data(waiting)[1])
            var text := raw.get_string_from_utf8()
            var split := text.find("\r\n\r\n")
            if split >= 0:
                var length := 0
                for header in text.substr(0, split).split("\r\n"):
                    if header.to_lower().begins_with("content-length:"):
                        length = int(header.get_slice(":", 1).strip_edges())
                if raw.size() >= split + 4 + length:
                    var body := text.substr(split + 4)
                    var out := JSON.stringify(reply).to_utf8_buffer()
                    peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % out.size()).to_utf8_buffer())
                    peer.put_data(out)
                    var parsed = JSON.parse_string(body)
                    return {"path": text.get_slice(" ", 1), "body": parsed if typeof(parsed) == TYPE_DICTIONARY else {}}
        await process_frame
    return {"path": "never asked"}

# What the far end heard: the events in it, by type.
func _heard(peer: WebSocketPeer) -> Array:
    var events := []
    peer.poll()
    while peer.get_available_packet_count() > 0:
        var msg = JSON.parse_string(peer.get_packet().get_string_from_utf8())
        if typeof(msg) == TYPE_DICTIONARY and str(msg.get("type", "")) == "vr_event":
            events.append(str(msg.get("event_type", "")))
    return events

# The events the far end hears over the next `seconds`, with nothing polling the link meanwhile.
func _events_for(peer: WebSocketPeer, seconds: float) -> Array:
    var events := []
    var until := Time.get_ticks_msec() + int(seconds * 1000.0)
    while Time.get_ticks_msec() < until:
        events.append_array(_heard(peer))
        await process_frame
    return events

# Stands in for the app's settings, keeping what is set.
class Kept extends RefCounted:
    var saved := {}
    func get_value(key, fallback = null):
        return saved.get(key, fallback)
    func set_value(key, value) -> void:
        saved[key] = value
    func remove_value(key) -> void:
        saved.erase(key)
    func save_runtime() -> void:
        pass

# Which microphone is talked through, and that one giving only silence is passed over. Nothing is
# recorded here: the frames are put in by hand.
func _voice_checks() -> void:
    var listed := ["Default", "alsa_input.usb-Some_Headset_Audio-00.mono", "alsa_input.usb-Desk_Microphone-00.mono",
                   "alsa_input.pci-0000_00_1f.3.analog-stereo"]
    var headset := EliVoice._words("Some Headset (Runtime)")
    var by_headset := EliVoice.order_microphones(listed, ["", ""], headset)
    var by_name := EliVoice.order_microphones(listed, ["alsa_input.usb-Desk_Microphone-00.mono", "gone"], headset)
    var flat := EliVoice.order_microphones(listed, [], [])
    _check("the_headsets_own_microphone_is_tried_before_the_default", by_headset[0] == listed[1] and by_headset[1] == "Default"
           and by_name[0] == listed[2] and by_name[1] == listed[1] and flat[0] == "Default" and flat.size() == 4,
           "headset %s named %s flat %s" % [by_headset, by_name, flat])

    var settings := Kept.new()
    var voice := EliVoice.new()
    root.add_child(voice)
    voice.setup(null, null, settings)
    voice._inputs = ["Default", listed[1]]
    voice._frames = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
    var silent := not voice._heard_anything()
    voice._input_at = 1
    voice._frames.append(Vector2(0.0, 0.00003))     # the quietest a real microphone is
    var heard := voice._heard_anything()
    _check("a_microphone_giving_only_silence_is_passed_over_and_the_one_heard_is_kept", silent and heard
           and settings.saved.get("eli_bridge.microphone_found") == listed[1], "silent %s heard %s kept %s" % [silent, heard, settings.saved])
    voice.queue_free()

# Stands in for the calibration manager (XRControllerCalibration): counts the calibrations asked for.
class FakeCalibration extends Node:
    signal calibrated(offset_m: Vector3, yaw_deg: float)
    signal calibration_reset
    var yaw_deg := 4.0
    var calls := 0
    var tracked := true
    func calibrate_hands() -> bool:
        calls += 1
        if tracked:
            calibrated.emit(Vector3(0.012, -0.03, 0.05), yaw_deg)
        return tracked
    func offset_centimeters() -> Vector3:
        return Vector3(1.2, -3.0, 5.0)

# The HUD's readouts, recalibrating the pointer, and the wrist menu and the settings dock that switch
# them, with the real app's switches (app.gd, not in the tree: nothing of it starts).
func _controls_checks() -> void:
    var defaults = JSON.parse_string(FileAccess.get_file_as_string("res://config/defaults.json"))
    var defaults_off: bool = HudReadoutsClass.ids().all(
        func(piece): return defaults["ui"]["readouts"].get(piece) == false)
    var settings := Kept.new()
    settings.saved["ui.performance_hud"] = true
    var readouts = HudReadoutsClass.new()
    readouts.setup(settings, false)
    var off_at_first: bool = not readouts.any_shown() and not settings.saved.has("ui.performance_hud")
    readouts.set_shown("fps", true)
    var one_kept: bool = readouts.shown("fps") and settings.saved.get("ui.readouts.fps") == true and readouts.state() == "SOME"
    readouts.toggle_all()                       # some shown: all go
    var all_gone: bool = not readouts.any_shown()
    readouts.toggle_all()                       # none shown: all come back
    var all_back: bool = readouts.all_shown() and HudReadoutsClass.ids().all(
        func(piece): return settings.saved.get("ui.readouts.%s" % piece) == true)
    _check("the_readouts_are_off_for_normal_use_each_or_all_switched_and_kept", defaults_off and off_at_first
           and one_kept and all_gone and all_back,
           "defaults off %s, at first %s, one %s, gone %s, back %s, kept %s" % [defaults_off, off_at_first, one_kept,
           all_gone, all_back, settings.saved])

    var diagnostic_settings := Kept.new()
    var diagnostic = HudReadoutsClass.new()
    diagnostic.setup(diagnostic_settings, true)
    var all_on: bool = diagnostic.all_shown()
    diagnostic.set_shown("fps", false)
    var normal = HudReadoutsClass.new()
    normal.setup(diagnostic_settings, false)
    _check("a_diagnostic_run_shows_every_readout_and_what_is_switched_lasts_that_run", all_on
           and not diagnostic.shown("fps") and diagnostic.shown("input") and diagnostic_settings.saved.is_empty()
           and not normal.any_shown(), "all on %s, kept %s" % [all_on, diagnostic_settings.saved])

    # the HUD says the readouts that are on, and the second press that closes ELI VR whatever is on
    var registry = RegistryClass.new()
    registry.load_all()
    var app = AppScript.new()
    app.config = Kept.new()
    app.registry = registry
    app.capabilities = {"hardware_class": "desktop"}
    app.xr_active = true
    app.readouts = HudReadoutsClass.new()
    app.readouts.setup(app.config, false)
    var quiet: PackedStringArray = app.readouts.lines(app)
    app._exit_armed_until_ms = Time.get_ticks_msec() + 60000
    var leaving: PackedStringArray = app.readouts.lines(app)
    var notice: String = app.exit_notice()
    app.readouts.set_shown("fps", true)
    var with_fps: PackedStringArray = app.readouts.lines(app)
    app._exit_armed_until_ms = 0
    _check("the_hud_says_only_the_readouts_switched_on_and_always_what_must_be_seen", quiet.is_empty()
           and leaving.size() == 1 and not notice.is_empty() and leaving[0] == notice and with_fps.size() == 2 and "FPS" in with_fps[0]
           and "OFFSET" not in "".join(with_fps), "quiet %s leaving %s fps %s" % [quiet, leaving, with_fps])

    # the status HUD and the input diagnostics ride on the camera: they still go when they are switched off
    var camera := XRCamera3D.new()
    root.add_child(camera)
    app.readouts.set_all(false)
    var hud = StatusHudClass.new()
    hud.setup(app, camera)
    root.add_child(hud)
    await _frames(HudReadoutsClass.REFRESH_SECONDS * 2.0)
    var hud_quiet: bool = not hud.label.visible
    app.readouts.set_shown("fps", true)
    await _frames(HudReadoutsClass.REFRESH_SECONDS * 2.0)
    var hud_fps: bool = hud.label.visible and "FPS" in hud.label.text
    var diagnostics = InputDiagnosticsClass.new()
    diagnostics.setup(camera, null, null, null, null)
    diagnostics.visible = false
    root.add_child(diagnostics)
    await _frames(0.2)
    var input_hidden: bool = not diagnostics.label.visible
    diagnostics.visible = true
    await _frames(0.2)
    var input_shown: bool = diagnostics.label.visible
    _check("the_hud_and_the_input_diagnostics_on_the_camera_go_when_switched_off", hud_quiet and hud_fps
           and input_hidden and input_shown, "hud quiet %s, with fps %s; input hidden %s, shown %s" % [hud_quiet,
           hud_fps, input_hidden, input_shown])
    hud.queue_free()
    diagnostics.queue_free()

    # the chord: B/Y on both, its hold shown filling, then the existing calibration once, said, and gone
    var manager := FakeCalibration.new()
    root.add_child(manager)
    var widget = CalibrationWidgetClass.new()
    widget.setup(manager, null, null, null, Color("#63ddff"))
    root.add_child(widget)
    var alone := [0]
    widget.chord_button_alone.connect(func(): alone[0] += 1)
    var hold: float = CalibrationWidgetClass.CHORD_HOLD_SECONDS
    var idle: bool = not widget.visible
    widget.advance(hold * 0.4, true, true, false, false)
    var filling: bool = (widget.visible and widget.progress_fill.visible and absf(widget.progress_fill.scale.x - 0.4) < 0.01
                         and widget.status_label.text.begins_with("HOLD") and manager.calls == 0)
    widget.advance(hold * 0.7, true, true, false, false)
    var done: bool = manager.calls == 1 and widget.visible and widget.status_label.text == "POINTER RECALIBRATED"
    widget.advance(hold, true, true, false, false)
    var once: bool = manager.calls == 1
    widget.advance(CalibrationWidgetClass.CONFIRM_SECONDS + 0.05, false, false, false, false)
    var gone: bool = not widget.visible and alone[0] == 0
    _check("the_chord_shows_its_hold_then_recalibrates_once_says_so_and_goes", idle and filling and done and once and gone,
           "idle %s filling %s (%s, %s) done %s (%s) once %s gone %s" % [idle, filling, widget.progress_fill.scale.x,
           widget.status_label.text, done, manager.calls, once, gone])

    # let go early, nothing; the old grips and triggers chord is a gun in each hand firing, and does nothing
    widget.advance(hold * 0.5, true, true, false, false)
    widget.advance(0.02, false, false, false, false)
    var dropped: bool = not widget.visible and manager.calls == 1
    widget.advance(hold * 2.0, false, false, true, true)
    var guns: bool = not widget.visible and manager.calls == 1
    _check("letting_the_chord_go_early_or_firing_with_both_triggers_recalibrates_nothing", dropped and guns,
           "dropped %s, triggers %s, calls %d" % [dropped, guns, manager.calls])

    # B/Y on its own is the console's, told on letting go; the chord never is, whichever was first
    alone[0] = 0
    widget.advance(0.02, true, false, false, false)
    var not_yet: bool = alone[0] == 0
    widget.advance(0.02, false, false, false, false)
    var left_alone: bool = alone[0] == 1
    widget.advance(0.02, false, true, false, false)
    widget.advance(0.02, true, true, false, false)
    widget.advance(0.02, true, false, false, false)
    widget.advance(0.02, false, false, false, false)
    _check("b_y_alone_toggles_the_console_on_letting_go_and_the_chord_never_does", not_yet and left_alone and alone[0] == 1,
           "before letting go %s, alone %s, after the chord %d" % [not_yet, left_alone, alone[0]])

    # RECALIBRATE POINTER arms it: both triggers, pressed afresh, take the pose; the triggers are the
    # panel's until both are let go, so nothing behind it is pressed
    widget.advance(CalibrationWidgetClass.CONFIRM_SECONDS + 0.05, false, false, false, false)
    app.calibration_widget = widget
    app.apply_console_action("system", "recalibrate")
    var armed: bool = widget.is_armed() and widget.visible and CalibrationWidgetClass.takes_triggers()
    widget.advance(hold * 1.5, false, false, false, true)        # the trigger that pressed the button
    var waits: bool = manager.calls == 1
    widget.advance(0.02, false, false, false, false)
    widget.advance(hold * 1.05, false, false, true, true)
    var taken: bool = manager.calls == 2 and widget.status_label.text == "POINTER RECALIBRATED" and not widget.is_armed()
    var still_held: bool = CalibrationWidgetClass.takes_triggers()
    widget.advance(0.02, false, false, false, false)
    var given_back: bool = not CalibrationWidgetClass.takes_triggers()
    app.apply_console_action("system", "recalibrate")
    app.apply_console_action("system", "recalibrate")
    widget.advance(CalibrationWidgetClass.CONFIRM_SECONDS + 0.05, false, false, false, false)
    var stopped: bool = not widget.is_armed() and not widget.visible and not CalibrationWidgetClass.takes_triggers()
    _check("recalibrate_pointer_takes_both_triggers_pressed_afresh_and_gives_them_back", armed and waits and taken
           and still_held and given_back and stopped, "armed %s waits %s taken %s held %s back %s stopped %s" % [armed,
           waits, taken, still_held, given_back, stopped])

    # a recalibration that cannot see both controllers says so and stays armed for another go
    manager.tracked = false
    widget.toggle_recalibration()
    widget.advance(0.02, false, false, false, false)
    widget.advance(hold * 1.05, false, false, true, true)
    var told: bool = manager.calls == 3 and widget.is_armed() and "BOTH CONTROLLERS" in widget.status_label.text
    widget.toggle_recalibration()
    widget.advance(0.02, false, false, false, false)
    # and with the trim panel open, the panel still closes once it is closed
    widget.toggle()
    widget.advance(hold * 1.05, true, true, false, false)
    widget.advance(CalibrationWidgetClass.CONFIRM_SECONDS + 0.05, false, false, false, false)
    var open_after: bool = widget.visible and manager.calls == 4
    widget.toggle()
    var closes: bool = not widget.visible
    manager.tracked = true
    _check("a_recalibration_without_both_controllers_says_so_and_waits", told and open_after and closes,
           "calls %d armed %s said %s; panel open after %s, closes %s" % [manager.calls, widget.is_armed(),
           widget.status_label.text, open_after, closes])

    # the coordinates on the calibration panel go with their readout
    app.readouts.set_all(false)
    app._apply_readouts()
    var plain: String = widget.status_label.text
    app.readouts.set_shown("controllers", true)
    app._apply_readouts()
    var with_offsets: String = widget.status_label.text
    _check("the_calibration_coordinates_show_only_with_their_readout", "X:" not in plain and "X:+1.2" in with_offsets
           and "Z:+5.0" in with_offsets and "YAW:+4.0" in with_offsets, "off %s / on %s" % [plain, with_offsets])

    # the wrist menu: recalibrate, and each readout and all of them, saying how they stand, fitted to
    # their buttons, the deck sized from the eyes
    app.readouts.set_all(false)
    var hand := XRController3D.new()
    root.add_child(hand)
    var wrist = WristMenuClass.new()
    wrist.setup(app, hand, null, camera, registry, app.config)
    root.add_child(wrist)
    var said := {}
    var fitted := true
    for b in wrist.button_nodes:
        said[str(b.get_meta("base_label"))] = b
        var label3d: Label3D = b.text_label
        var font: Font = label3d.font if label3d.font != null else ThemeDB.fallback_font
        var wide: float = font.get_string_size(b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, label3d.font_size).x * label3d.pixel_size
        fitted = fitted and wide <= WristMenuClass.BUTTON.x + 0.001
    var listed: bool = said.has("RECALIBRATE POINTER") and said.has("READOUTS") and HudReadoutsClass.PIECES.all(
        func(piece): return said.has(str(piece["label"])) and said[str(piece["label"])].label == "%s: OFF" % piece["label"])
    camera.global_position = Vector3.ZERO
    wrist._set_open(true)
    wrist.global_position = Vector3(0.0, 0.0, -0.45)
    wrist._fit_to_eye()
    var deck: Vector2 = wrist.deck_size
    var seen_deg: float = rad_to_deg(2.0 * atan(maxf(deck.x, deck.y) * wrist.scale.x * 0.5 / 0.45))
    said["FPS"].activate()
    var fps_on: bool = app.readouts.shown("fps") and said["FPS"].label == "FPS: ON" and said["READOUTS"].label == "READOUTS: SOME"
    var stays_open: bool = wrist.visible
    said["READOUTS"].activate()
    var all_off: bool = not app.readouts.any_shown() and said["FPS"].label == "FPS: OFF"
    said["RECALIBRATE POINTER"].activate()
    var closed_armed: bool = not wrist.visible and widget.is_armed() and CalibrationWidgetClass.takes_triggers()
    wrist._set_open(true)               # its buttons are pressed with the trigger: the pointer has it back
    var says_stop: bool = (said["RECALIBRATE POINTER"].label == "STOP RECALIBRATING"
                           and not CalibrationWidgetClass.takes_triggers())
    said["RECALIBRATE POINTER"].activate()
    var stopped_here: bool = not widget.is_armed() and not wrist.visible and not CalibrationWidgetClass.takes_triggers()
    _check("the_wrist_menu_recalibrates_and_switches_each_readout_or_all_saying_how_they_stand", listed and fitted
           and absf(seen_deg - WristMenuClass.DECK_SPAN_DEG) < 0.5 and fps_on and stays_open and all_off and closed_armed
           and says_stop and stopped_here, "listed %s fitted %s seen %.1f deg fps %s open %s all off %s armed %s stop %s %s" % [
           listed, fitted, seen_deg, fps_on, stays_open, all_off, closed_armed, says_stop, stopped_here])

    # the settings dock: a switch for each readout and for all, following switches made elsewhere
    var dock = ControlDockClass.new()
    dock.setup(app, registry, app.config)
    root.add_child(dock)
    var listed_dock: bool = dock.readout_toggles.has("all") and HudReadoutsClass.ids().all(
        func(piece): return dock.readout_toggles.has(piece))
    dock.readout_toggles["input"].button_pressed = true
    var input_on: bool = app.readouts.shown("input") and app.config.saved.get("ui.readouts.input") == true
    app.readouts.toggle_all()                           # F3, the console's HUD or READOUTS on the wrist
    var follows: bool = not dock.readout_toggles["input"].button_pressed and not dock.readout_toggles["all"].button_pressed
    dock.readout_toggles["all"].button_pressed = true
    var all_from_dock: bool = app.readouts.all_shown()
    _check("the_settings_dock_switches_each_readout_or_all_and_follows_the_other_switches", listed_dock and input_on
           and follows and all_from_dock, "listed %s input %s follows %s all %s" % [listed_dock, input_on, follows,
           all_from_dock])

    for node in [dock, wrist, hand, widget, manager, camera]:
        node.queue_free()
    app.free()
    await _frames(0.1)
