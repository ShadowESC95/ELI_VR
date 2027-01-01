class_name EliVisits
extends Node

# The time you spend in ELI VR while ELI v3 is closed, kept here and told to ELI when the link is next
# whole, as it is told of the rest. Only while the link is switched on; nothing here leaves this computer.

const FILE := "user://eli_vr/visits.json"
const MINUTE := 60.0                    # ELI counts a visit in minutes: less than one is the link opening

var _link
var _where: Callable                    # the room you are in, by name
var _headset: Callable
var _past: Array = []
var _open: Dictionary = {}              # the visit going on with no ELI there, or empty
var _save_in := MINUTE
var _telling := false

func setup(link, where: Callable, headset: Callable) -> void:
    _link = link
    _where = where
    _headset = headset
    var f := FileAccess.open(FILE, FileAccess.READ) if FileAccess.file_exists(FILE) else null
    var kept = JSON.parse_string(f.get_as_text()) if f else null
    if typeof(kept) == TYPE_ARRAY:
        _past = kept.filter(func(v): return typeof(v) == TYPE_DICTIONARY)
    _link.agreed.connect(tell)

func _process(delta: float) -> void:
    if _link == null or _link.connected:
        _close()
        return
    _seen()
    _save_in -= delta
    if _save_in <= 0.0:
        _save_in = MINUTE
        _save()                         # a crash loses a minute at most

func _exit_tree() -> void:
    _close()

func _seen() -> void:
    var now := int(Time.get_unix_time_from_system())
    if _open.is_empty():
        _open = {"surface": EliLink.SURFACE, "session": _link.session_id(), "started": now, "rooms": []}
    _open["ended"] = now
    _open["headset"] = bool(_open.get("headset", false)) or bool(_headset.call())
    var room := str(_where.call())
    if not room.is_empty() and not (_open["rooms"] as Array).has(room):
        _open["rooms"].append(room)

func _long_enough() -> bool:
    return not _open.is_empty() and float(_open["ended"]) - float(_open["started"]) >= MINUTE

func _close() -> void:
    if _open.is_empty():
        return
    var keep := _long_enough()
    if keep:
        _past.append(_open)
    _open = {}
    if keep:
        _save()

func _save() -> void:
    var all := _past + ([_open] if _long_enough() else [])
    if all.is_empty() and not FileAccess.file_exists(FILE):
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FILE.get_base_dir()))
    var f := FileAccess.open(FILE, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(all))
    else:
        push_warning("ELI VR: the visits ELI has not heard of could not be kept")

# Each visit is let go of once ELI has it on record. An ELI v3 too old for them leaves them here.
func tell() -> void:
    _close()
    if _telling:
        return
    _telling = true
    while not _past.is_empty():
        var r: EliResult = await _link.visited(_past[0])
        if not r.ok and r.status != 400:        # 400: one ELI can never take
            break
        _past.pop_front()
        _save()
    _telling = false
