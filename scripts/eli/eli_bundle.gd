class_name EliBundle
extends RefCounted

# ELI VR on ELI v3's list of bundles, kept there by ELI VR itself. Registering was a command
# typed by hand (`--register-eli`, which also needed Python), so it was never on the list and
# ELI v3 had no way in. Written at each start while ELI v3 is installed on this machine, so a
# moved or updated copy is the one ELI v3 opens. The same record `eli-vr bundle register` writes.

const ID := "vr"
const CONTRACT := 1

## Whether a product or folder name is an ELI this works with: v3 or any after it.
static func is_eli(name: String) -> bool:
    var low := name.to_lower()
    return low.begins_with("eli_v") and low.substr(5).is_valid_int() and int(low.substr(5)) >= 3

## The folder of every such ELI on this machine, the newest first: where it looks for registered
## bundles and says which port it serves on.
static func eli_data_dirs() -> Array:
    var base := ""
    match OS.get_name():
        "Windows":
            base = OS.get_environment("LOCALAPPDATA")
            if base.is_empty():
                base = OS.get_environment("USERPROFILE").path_join("AppData/Local")
        "macOS":
            base = OS.get_environment("HOME").path_join("Library/Application Support")
        _:
            base = OS.get_environment("XDG_DATA_HOME")
            if base.is_empty():
                base = OS.get_environment("HOME").path_join(".local/share")
    var names := Array(DirAccess.get_directories_at(base)).filter(is_eli) if DirAccess.dir_exists_absolute(base) else []
    names.sort_custom(func(a, b): return int(a.substr(5)) > int(b.substr(5)))
    return names.map(func(name): return base.path_join(name))

## The port a running ELI says it serves on (it writes server.json in its folder while it serves);
## 0 when none says so.
static func v3_serving_port() -> int:
    for folder in eli_data_dirs():
        var text := FileAccess.get_file_as_string(folder.path_join("server.json"))
        var note = JSON.parse_string(text) if not text.is_empty() else null
        if typeof(note) == TYPE_DICTIONARY and is_eli(str(note.get("product", ""))) and int(note.get("port", 0)) > 0:
            return int(note["port"])
    return 0

static func eli_v3_installed() -> bool:
    return not eli_data_dirs().is_empty()

## What a person starts to open this copy: the launcher says (the AppImage, or launch/eli-vr.sh);
## an exported build on its own is its executable. A run from the editor is nothing to list.
static func own_command() -> String:
    var named := OS.get_environment("ELI_VR_COMMAND")
    if not named.is_empty():
        return named
    return OS.get_executable_path() if OS.has_feature("template") else ""

static func record(version: String, command: String, icon: String) -> Dictionary:
    return {
        "contract": CONTRACT,
        "id": ID,
        "title": "ELI VR",
        "summary": "ELI's rooms as places to stand in, in a headset or on a monitor, with ELI present.",
        "version": version,
        "edition": ID,
        "icon": icon,
        "launch": "",
        "needs": ["server"],
        "requires_core": ">=3.0.131",
        "command": [command],
    }

## ELI VR's own icon as a file ELI v3 can open, kept in ELI VR's folder; "" when it cannot be written.
static func _kept_icon() -> String:
    var path := ProjectSettings.globalize_path("user://eli-vr.png")
    var picture := load("res://icon.png") as Texture2D
    return path if picture != null and picture.get_image().save_png(path) == OK else ""

## The registration file written or already up to date, "" when there is nothing to register:
## ELI v3 is not installed here, or this is not a copy a person starts.
static func register_with_v3(version: String) -> String:
    if not eli_v3_installed():
        return ""
    var command := own_command()
    if command.is_empty():
        return ""
    var text := JSON.stringify(record(version, command, _kept_icon()), "  ") + "\n"
    var first := ""
    for home in eli_data_dirs():
        var path := _written(home.path_join("bundles"), text)
        first = path if first.is_empty() else first
    return first

static func _written(folder: String, text: String) -> String:
    var path := folder.path_join("%s.json" % ID)
    if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == text:
        return path
    if DirAccess.make_dir_recursive_absolute(folder) != OK:
        push_warning("ELI VR could not make ELI v3's bundles folder: %s" % folder)
        return ""
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        push_warning("ELI VR could not register with ELI v3 at %s: %s" % [path, FileAccess.get_open_error()])
        return ""
    f.store_string(text)
    return path
