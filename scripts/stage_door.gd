extends CanvasLayer
# The way from one scene to the next. A curtain answers the tap at once, the
# files are read on other threads behind it, and it lifts when the new stage
# has drawn its first frames, which are the slow ones on a phone.

const STAGE := "res://scenes/stage%d.tscn"
const FIRST := "res://scenes/main.tscn"
const ART := "res://assets/backgrounds/side_stage%02d"
const LIFT := 0.25 # Seconds.
const FRAMES := 3 # Drawn behind the curtain after the warm-up of a stage.

# Reads the files of a scene on other threads and holds them.
class Fetch extends RefCounted:
    var path := ""
    var held := {} # Path -> resource.
    var _left: Array[String] = []
    var _going: Array[String] = []
    var _total := 1

    func _init(scene: String) -> void:
        path = scene
        _left.append(scene)
        var number := 1 if scene == FIRST else scene.get_file().trim_prefix("stage").to_int()
        if number > 0:
            for file: String in ResourceLoader.list_directory(ART % number):
                if not file.ends_with("/"):
                    _left.append((ART % number) + "/" + file)
        _total = _left.size()

    # Takes the next step; at most so many files are read at a time.
    func step(width: int) -> void:
        for file: String in _going.duplicate():
            var state := ResourceLoader.load_threaded_get_status(file)
            if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
                continue
            _going.erase(file)
            # Claim failed requests too, so the loader drops their tokens.
            held[file] = ResourceLoader.load_threaded_get(file) if state != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else null
        while _going.size() < width and not _left.is_empty():
            var file: String = _left.pop_front()
            if ResourceLoader.load_threaded_request(file) == OK:
                _going.append(file)

    func share() -> float:
        return float(held.size()) / _total

    func finished() -> bool:
        return _left.is_empty() and _going.is_empty()

    # A thread that still reads would be left behind by the engine.
    func stop() -> void:
        _left.clear()
        # Getting an in-flight resource can process deferred calls. Detach the
        # requests first so a nested stop cannot claim the same request twice.
        var pending := _going.duplicate()
        _going.clear()
        for file: String in pending:
            ResourceLoader.load_threaded_get(file)
        held.clear()

var _fetch: Fetch
var _old: Node
var _curtain := ColorRect.new()
var _bar := ColorRect.new()
var _drawn := 0 # Frames since the curtain fell, then since the scene changed.
var _changed := false
var _wait := 0
var _lift := LIFT

static func path_of(number: int) -> String:
    return FIRST if number == 1 else STAGE % number

# A second tap while the curtain is down changes nothing.
static func enter(tree: SceneTree, path: String, fetch: Fetch = null) -> void:
    if closed(tree):
        return
    var door: CanvasLayer = load("res://scripts/stage_door.gd").new()
    door._fetch = fetch if fetch != null and fetch.path == path else Fetch.new(path)
    door._old = tree.current_scene
    tree.root.add_child(door)

static func closed(tree: SceneTree) -> bool:
    return not tree.get_nodes_in_group("stage_door").is_empty()

func _ready() -> void:
    name = "StageDoor"
    add_to_group("stage_door")
    layer = 90 # Under the button of the self test.
    process_mode = Node.PROCESS_MODE_ALWAYS
    _curtain.color = Color("#0b1526")
    _curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _curtain.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_curtain)
    var words := Label.new()
    words.text = tr("BETÖLTÉS…")
    UiKit.style_label(words, 34, UiKit.GOLD, UiKit.TITLE)
    words.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    words.grow_horizontal = Control.GROW_DIRECTION_BOTH
    words.grow_vertical = Control.GROW_DIRECTION_BOTH
    _curtain.add_child(words)
    var groove := ColorRect.new()
    groove.color = Color(1, 1, 1, 0.12)
    groove.set_anchors_preset(Control.PRESET_CENTER)
    groove.position = Vector2(-150, 40)
    groove.size = Vector2(300, 5)
    _curtain.add_child(groove)
    _bar.color = UiKit.GOLD
    _bar.size = Vector2(0, 5)
    groove.add_child(_bar)
    # Nobody gets hurt behind the curtain. Not at once: this may be a physics step.
    if _old:
        _old.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)

func _process(delta: float) -> void:
    _drawn += 1
    if not _changed:
        if _drawn < 3: # First the curtain has to be on the screen.
            return
        _fetch.step(6)
        _bar.size.x = 300.0 * _fetch.share()
        if _fetch.finished():
            _changed = true
            var scene: PackedScene = _fetch.held[_fetch.path]
            if scene == null or get_tree().change_scene_to_packed(scene) != OK:
                get_tree().change_scene_to_file(_fetch.path)
        return
    var now := get_tree().current_scene
    if now == null or not now.is_node_ready() or now.find_child("WarmUp", true, false) != null:
        return
    _wait += 1
    if _wait < FRAMES:
        return
    if _fetch:
        _fetch = null
        _curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
        remove_from_group("stage_door")
    # A long frame is still part of the loading, not of the lifting.
    _lift -= minf(delta, 0.05)
    _curtain.modulate.a = clampf(_lift / LIFT, 0.0, 1.0)
    if _lift <= 0.0:
        queue_free()

func _exit_tree() -> void:
    if _fetch:
        _fetch.stop()
