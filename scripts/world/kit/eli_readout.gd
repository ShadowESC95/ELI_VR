class_name EliReadout
extends RefCounted

# ELI's own state put into lines for a screen, the same way in every room. `eli` is what the app
# hands a room: {"connected": bool, "state": the world feed, "mind": the model ELI thinks with,
# "mode": idle / listening / thinking / speaking}. Every line comes from ELI's world; nothing is
# filled in when it is missing.

const TROUBLE := Color("#ffb347")
const GOOD := Color("#8fe8a8")
const REFLECT := Color("#b9a4ff")
const PALE := Color("#d9e4f2")

static func _clock(ts) -> String:
    if typeof(ts) != TYPE_FLOAT and typeof(ts) != TYPE_INT:
        return "     "
    var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
    var t := Time.get_datetime_dict_from_unix_time(int(ts) + bias)
    return "%02d:%02d" % [t.hour, t.minute]

static func colour_of(kind: String, tint: Color) -> Color:
    match kind:
        "error_detected", "runtime_fault", "evidence_weak", "memory_uncertainty", "trouble", "action", "surprise", "conflict":
            return TROUBLE
        "task_completed", "repair_completed", "memory_recall", "review_completed", "goal_done", "act":
            return GOOD
        "reflection", "insight", "belief_changed", "recall", "memory":
            return REFLECT
        "task_opened", "goal", "improvement_proposal", "upgrade_candidate", "ambition", "proposal", "diagnosis":
            return PALE
    return tint


## ELI's thoughts lately (the feed's "thoughts": what it recalled, believed, read a sentence as, made,
## tried and proposed, each with why, how sure, what it decided and what became of it), as lines:
## the thought, then its decision and reason, then its chance and outcome. `kinds` keeps it to some
## kinds, `room` to the room of the house they belong in; newest first, as the feed gives them.
static func thought_lines(eli: Dictionary, tint: Color, kinds: Array = [], room: String = "", width: int = 40) -> Array:
    var lines := []
    for thought in (eli.get("state", {}) as Dictionary).get("thoughts", []):
        if typeof(thought) != TYPE_DICTIONARY:
            continue
        var kind := str(thought.get("kind", ""))
        if not kinds.is_empty() and not kind in kinds:
            continue
        if not room.is_empty() and str(thought.get("room", "")) != room:
            continue
        var colour := colour_of(kind, tint)
        var what := str(thought.get("what", ""))
        var first := true
        for chunk in Reading.wrap_lines(what, width):
            lines.append([("%s %s" % [_clock(thought.get("when")), chunk]) if first else "      " + chunk, colour])
            first = false
        var decision := str(thought.get("decision", ""))
        var reason := str(thought.get("reason", ""))
        if not decision.is_empty():
            for chunk in Reading.wrap_lines(decision + (": " + reason if not reason.is_empty() else ""), width - 2):
                lines.append(["  " + chunk, PALE])
        var tail := ""
        if thought.get("chance") != null:
            tail = "chance %d%%" % int(round(float(thought.get("chance")) * 100.0))
        var outcome := str(thought.get("outcome", ""))
        if not outcome.is_empty():
            tail += (" · " if not tail.is_empty() else "") + "proved " + outcome
        if not tail.is_empty():
            lines.append(["  " + tail, colour.darkened(0.25)])
    return lines

## ELI's log, newest last, each line "HH:MM what happened". `keep` picks which kinds to show.
static func log_lines(eli: Dictionary, tint: Color, keep: Callable = Callable()) -> Array:
    var out := []
    for entry in (eli.get("state", {}) as Dictionary).get("log", []):
        if typeof(entry) != TYPE_DICTIONARY:
            continue
        var kind := str(entry.get("type", ""))
        if keep.is_valid() and not keep.call(kind):
            continue
        out.append(["%s %s" % [_clock(entry.get("ts")), str(entry.get("text", ""))], colour_of(kind, tint)])
    return out

## The last `rows` of the log, so the newest is always at the bottom.
static func tail(lines: Array, rows: int) -> Array:
    return lines.slice(maxi(0, lines.size() - rows))

static func status_lines(eli: Dictionary, tint: Color) -> Array:
    var state: Dictionary = eli.get("state", {})
    var avatar: Dictionary = state.get("avatar", {})
    var lines := []
    lines.append(["doing   %s" % str(avatar.get("activity", "")).replace("_", " "), tint])
    lines.append(["now     %s" % str(eli.get("mode", "")), tint])
    if not str(eli.get("mind", "")).is_empty():
        lines.append(["mind    %s" % str(eli.get("mind")), tint])
    lines.append(["looks   %s" % str(avatar.get("expression", "")), tint])
    for thought in state.get("mind", []):
        if typeof(thought) == TYPE_DICTIONARY and str(thought.get("kind", "")) == "tone":
            lines.append(["tone    %s" % str(thought.get("text", "")), tint])
    var widgets: Dictionary = state.get("widgets", {})
    if not str(widgets.get("last_event", "")).is_empty():
        lines.append(["", tint])
        lines.append(["last    %s" % str(widgets.get("last_event")), PALE])
    return lines

static func measure_lines(eli: Dictionary, tint: Color) -> Array:
    var awareness: Dictionary = (eli.get("state", {}) as Dictionary).get("awareness", {})
    var lines := []
    for key in ["focus", "curiosity", "uncertainty", "evidence_confidence", "memory_confidence",
                "reflection_depth", "repair_pressure", "tool_activity", "cognitive_load", "autonomy_pressure"]:
        if awareness.has(key):
            var value := float(awareness[key])
            var colour := TROUBLE if key in ["uncertainty", "repair_pressure"] and value > 0.5 else tint
            lines.append(["%-15s %s %.2f" % [key.replace("_", " "), InfoScreen.bar(value, 12), value], colour])
    return lines

static func recent_lines(eli: Dictionary, tint: Color) -> Array:
    var lines := []
    for act in (eli.get("state", {}) as Dictionary).get("recent", []):
        if typeof(act) != TYPE_DICTIONARY:
            continue
        lines.append(["%s in %s" % [str(act.get("what", "")).replace("_", " "), str(act.get("room", "")).replace("_", " ")], tint])
        var why := str(act.get("why", ""))
        if not why.is_empty():
            lines.append(["  %s" % why, PALE])
    return lines

static func mind_lines(eli: Dictionary, tint: Color, kinds: Array = []) -> Array:
    var lines := []
    for thought in (eli.get("state", {}) as Dictionary).get("mind", []):
        if typeof(thought) != TYPE_DICTIONARY:
            continue
        var kind := str(thought.get("kind", ""))
        if not kinds.is_empty() and not kind in kinds:
            continue
        lines.append([kind.replace("_", " "), colour_of(kind, tint).darkened(0.2)])
        for chunk in Reading.wrap_lines(str(thought.get("text", "")), 40):
            lines.append(["  " + chunk, colour_of(kind, tint)])
    return lines

## What is on your agenda soon, from ELI's own: when, then what, earliest first.
static func coming_lines(eli: Dictionary, tint: Color) -> Array:
    var lines := []
    for item in (eli.get("state", {}) as Dictionary).get("coming_up", []):
        if typeof(item) != TYPE_DICTIONARY:
            continue
        lines.append([str(item.get("said", "")), PALE])
        var what := str(item.get("what", ""))
        lines.append(["  " + ("remind: " if str(item.get("kind", "")) == "reminder" else "") + what, tint])
    return lines

## What ELI's own tasks wait on you for, oldest first: the task, then the step it waits on.
static func asks_lines(eli: Dictionary, tint: Color) -> Array:
    var lines := []
    for item in (eli.get("state", {}) as Dictionary).get("asks", []):
        if typeof(item) != TYPE_DICTIONARY:
            continue
        lines.append([str(item.get("task", "")), PALE])
        var step := str(item.get("step", ""))
        lines.append(["  " + (step if step != "" else str(item.get("state", ""))), tint])
    return lines

## What a screen says when ELI cannot be read.
static func idle_reason(eli: Dictionary) -> String:
    return "ELI is not connected" if not bool(eli.get("connected", false)) else "nothing yet"
