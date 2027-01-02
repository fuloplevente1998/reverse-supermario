extends Node3D

@export_range(1, 15) var stage_number := 1
const STATUS_FONT := 34 # Of the short messages at the top.
const MENU_SIZE := 72.0 # Across the round buttons of the corner.
const StageTwo = preload("res://scripts/stage_two.gd")
const StageGenerator = preload("res://scripts/stage_generator.gd")
const Daylight = preload("res://scripts/side_world_light.gd")
const SCENE_ONLY := 2 # Render layers seen by one of the two views alone.
const SIDE_ONLY := 4
const SUN_COLOR := Color(1.0, 0.88, 0.73)
const AMBIENT_COLOR := Color(0.85, 0.88, 0.93)
const CaptainBar = preload("res://scripts/captain_bar.gd")
const Progress = preload("res://scripts/progress.gd")
const Journal = preload("res://scripts/journal.gd")
const PictureQuality = preload("res://scripts/picture_quality.gd")
const StageDoor = preload("res://scripts/stage_door.gd")
const WarmUp = preload("res://scripts/warm_up.gd")
const FrameMeter = preload("res://scripts/frame_meter.gd")
const StageResult = preload("res://scripts/stage_result.gd")
const Daily = preload("res://scripts/daily.gd")
const Score = preload("res://scripts/score.gd")
const Missions = preload("res://scripts/missions.gd")
const Upgrades = preload("res://scripts/upgrades.gd")
const Endless = preload("res://scripts/endless.gd")
const EndlessResult = preload("res://scripts/endless_result.gd")
const END_BUTTON := Vector2(330, 76)

# #9 long-stage switch: when true, stages 2-10 are built by the segment
# streamer (StageGenerator.build_long_stage) and only the segments
# around the player stay instantiated. Stage 1 always keeps its
# SideStageOne build, and any stage whose long build returns null
# falls back to the original StageGenerator.build() unchanged.
const USE_LONG_STAGES := true
var segment_streamer = null

# Render-12 switch (docs/RENDER-12.md): volumetric fog is available
# in the Mobile renderer but is the one effect that would eat FPS in
# dense scenes, so it ships OFF. Flip to true only for an on-device
# experiment; _setup_environment() applies the matching settings.
const VOLUMETRIC_FOG := false

@onready var player = $Player
@onready var hp_label: Label = $UI/TopBar/HP
@onready var status_label: Label = $UI/Status
@onready var goal: Area3D = $Goal
@onready var restart_button: Button = $UI/Restart
@onready var controls: Control = $UI/Controls

var hp_bar: ProgressBar
var objective_label: Label
var kill_label: Label
var boon_bar: Control
var score: Control
var missions: Node # Watches this run's tasks; none on the daily course.
var title_plate: PanelContainer
var vignette: ColorRect
var end_panel: ColorRect
var picture: PictureQuality
var enemies_total := 0
var enemies_defeated := 0
var ended := false
var run_time := 0.0 # Seconds played; the pause and the end screen do not count.
var _peek := false # The locked difficulty is being shown on its button.
var result_screen: Control
var status_tween: Tween
var next_button: Button
var home_button: Button
var pause_panel: PausePanel
var stage_panel: StageSelect
var difficulty_index := 1
var captain_bar: Control
var checkpoint_position := Vector3(0, 1.1, -10)
var side_view := false
var warmed := {} # Views already prepared by warm_up.gd.
var new_cape := 0 # Earned on this run, for the summary.
var upper_way: Node3D # Second route (upper_way.gd).
var room_floor := -INF # Floor of the secret chamber while the hero is in it.

func set_side_view(enabled: bool) -> void:
    if side_view == enabled:
        return
    side_view = enabled
    if picture:
        picture.show_side(enabled)
    if on_side_course():
        var env: Environment = $WorldEnvironment.environment
        # The 3D view has a sun and shade of its own on every stage.
        # Reference pass: stronger warm key and restrained cool fill restore
        # shape to armor/stone instead of flattening the foreground.
        env.ambient_light_energy = 0.36
        env.ambient_light_color = AMBIENT_COLOR
        $Sun.light_energy = 0.62
        $Sun.light_color = SUN_COLOR
        # From the side the sun stands behind the viewer: lit faces, long shadows.
        $Sun.rotation_degrees = Daylight.side_turn(stage_number)
        # Scenery of the 3D view throws no shadow into the flat one.
        $Sun.shadow_caster_mask = 0xFFFFFFFF & ~(SCENE_ONLY if enabled else SIDE_ONLY)
        if get_node_or_null("CharacterFill"):
            $CharacterFill.light_energy = 0.12
            $CharacterFill.rotation_degrees = Vector3(-18,-90,0)
        if not enabled:
            Daylight.characters(self, stage_number)
        player._update_side_presentation()
    var enemies := get_tree().get_nodes_in_group("enemies")
    var excluded: Array[RID] = [player.get_rid()]
    for enemy: CharacterBody3D in enemies:
        excluded.append(enemy.get_rid())
    var actors: Array = [player]
    actors.append_array(enemies)
    for group in ["hazards", "projectiles", "moving_platforms"]:
        actors.append_array(get_tree().get_nodes_in_group(group))
    for actor: Node3D in actors:
        if not is_instance_valid(actor) or not is_ancestor_of(actor):
            continue
        if enabled:
            actor.set_meta("free_view_x", actor.position.x)
            actor.position.x = 0.0
            if actor is CharacterBody3D:
                actor.velocity.x = 0.0
                _raise_to_safe_center(actor, excluded)
        elif actor.has_meta("free_view_x"):
            actor.position.x = float(actor.get_meta("free_view_x"))
            actor.remove_meta("free_view_x")
            if actor is CharacterBody3D:
                actor.velocity.x = 0.0
                _raise_to_safe_center(actor, excluded)
    if upper_way:
        upper_way.set_side(enabled)
    if not warmed.is_empty(): # The other view, seen for the first time.
        WarmUp.run(self)

func _raise_to_safe_center(actor: CharacterBody3D, excluded: Array[RID]) -> void:
    if actor.get("perched") == true:
        return
    var query := PhysicsRayQueryParameters3D.create(actor.global_position + Vector3.UP * 8.0, actor.global_position - Vector3.UP * 2.0)
    query.exclude = excluded
    if upper_way:
        # A view switch repositions the terrace separately from the main floor.
        query.collision_mask &= ~upper_way.BIT
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        actor.global_position.y = maxf(actor.global_position.y, float(hit.position.y) + 0.92)
        actor.velocity.y = maxf(actor.velocity.y, 0.0)

func _ready() -> void:
    $UI.process_mode = Node.PROCESS_MODE_ALWAYS
    _load_difficulty()
    _setup_environment()
    if USE_LONG_STAGES:
        segment_streamer = StageGenerator.build_long_stage(self, stage_number, difficulty_index, 0)
    if segment_streamer == null:
        StageGenerator.build(self, stage_number)
    if segment_streamer != null:
        # Long stage: the finish sits at the real stage end (goal 6 m
        # before it, like 39 m on the authored 45 m arc), not at z=39.
        goal.position.z = segment_streamer.stage_end_z() - 6.0
    _install_goal_marker()
    _build_boundaries()
    _apply_difficulty()
    _style_interface()
    _connect_gameplay()
    _bind_touch_buttons()
    _on_hp_changed(player.hp)
    if on_side_course():
        $Player/CameraPivot.set_view(true)
        if not Progress.side_view():
            $Player/CameraPivot.set_view(false)
        WarmUp.run(self)
    add_child(preload("res://scripts/stage_sound.gd").new())

# Gameplay-kit goal marker: every stage scene ships the same gold
# cylinder under Goal; swap it for the crowned standard model from
# code so all scenes match without editing the .tscn files. The
# Area3D and its collision stay untouched. The marker is ground-pivot,
# the Goal origin rides at cylinder-centre height, so the base drops
# by the goal's own Y to stand on the ground plane.
func _install_goal_marker() -> void:
    var scene := load("res://assets/models/goal_marker.glb") as PackedScene
    if scene == null:
        return
    var marker := scene.instantiate() as Node3D
    if marker == null:
        return
    marker.name = "GoalMarker"
    marker.set_meta("model_path", scene.resource_path)
    marker.position = Vector3(0, -goal.position.y, 0)
    var old_mesh = goal.get_node_or_null("Mesh")
    if old_mesh != null:
        goal.remove_child(old_mesh)
        old_mesh.free()
    goal.add_child(marker)
    if on_side_course():
        var scenery := preload("res://scripts/world_scenery.gd")
        scenery.restore_colors(marker)
        scenery.set_render_layer(marker, 2) # The 2D view has its painted finish banner.

func _physics_process(delta: float) -> void:
    if not ended and room_floor == -INF:
        run_time += delta
        Daylight.pass_time(self, run_time, Progress.par_time(stage_number, difficulty_index))
    if Endless.active and not ended:
        var before := Endless.metres()
        Endless.reach(player.global_position.z)
        if Endless.metres() != before:
            _update_kills()
    if segment_streamer != null:
        segment_streamer.update(player.global_position.z)
    if not ended and player.global_position.y < -6.0:
        player.global_position = checkpoint_position
        player.reset_physics_interpolation()
        player.velocity = Vector3.ZERO
        _note_fall()
        player.take_damage(_hazard_damage(25))
        if not ended:
            _pulse_status(tr("VISSZA AZ ELLENŐRZŐPONTRA -25"))

func _on_trap_entered(body: Node3D) -> void:
    if body == player and not ended:
        player.take_trap_damage(_hazard_damage(20))

func _recover_water() -> void:
    if ended:
        return
    player.global_position = checkpoint_position
    player.reset_physics_interpolation()
    player.velocity = Vector3.ZERO
    _note_fall()
    player.take_damage(_hazard_damage(25))
    if not ended:
        var lava := on_side_course() and StageGenerator.SideWorldStage.is_lava(stage_number)
        _pulse_status(tr("LÁVA — VISSZA A ZÁSZLÓHOZ") if lava else tr("VÍZ — VISSZA A ZÁSZLÓHOZ"))

func _note_fall() -> void:
    if missions:
        missions.fell = true

func _on_checkpoint_entered(body: Node3D, spawn: Vector3 = Vector3(0, 1.1, 16.0)) -> void:
    if body == player and not ended and spawn.z > checkpoint_position.z:
        checkpoint_position = spawn
        _pulse_status(tr("ELLENŐRZŐPONT AKTÍV"))

func on_side_course() -> bool:
    return StageGenerator.on_side_course(stage_number)

func side_ground_height(z: float) -> float:
    if room_floor > -INF:
        return room_floor
    return StageGenerator.ground_height(stage_number, z)

func _connect_gameplay() -> void:
    player.hp_changed.connect(_on_hp_changed)
    player.died.connect(_on_player_died)
    player.attack_performed.connect(_on_player_attack)
    player.damage_taken.connect(_on_player_damage)
    player.boon_gained.connect(_on_boon_gained)
    player.keepsake_found.connect(_on_keepsake_found)
    goal.body_entered.connect(_on_goal_body_entered)
    restart_button.pressed.connect(_restart)
    restart_button.gui_input.connect(_on_restart_gui_input)

    var enemies := get_tree().get_nodes_in_group("enemies")
    enemies_total = enemies.size()
    for enemy in enemies:
        if enemy.has_signal("defeated"):
            enemy.defeated.connect(_on_enemy_defeated)
    captain_bar = CaptainBar.add(self)
    score = Score.add(self)
    if Endless.active:
        Endless.enter(self)
    elif not Daily.active:
        missions = Missions.add(self)
        pause_panel.show_missions(stage_number)
    _layout_mobile_interface()
    _update_kills()

func _style_interface() -> void:
    hp_label.text = ""

    $UI/TopBar.visible = false
    # The panel only groups caption and bar; the picture stays visible behind.
    var health_panel := Panel.new()
    health_panel.name = "HealthPanel"
    health_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    health_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    $UI.add_child(health_panel)
    var hp_text := Label.new()
    hp_text.name = "HPText"
    hp_text.text = tr("ÉLETERŐ")
    UiKit.style_label(hp_text, 22)
    health_panel.add_child(hp_text)
    hp_bar = ProgressBar.new()
    hp_bar.min_value = 0
    hp_bar.max_value = player.max_hp
    hp_bar.value = player.hp
    hp_bar.show_percentage = false
    hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    health_panel.add_child(hp_bar)
    var health_bg := UiFrame.make(Color("#101316"), Color("#262b2f"), Color("#e1b764"), 15, 3)
    health_bg.shadow_size = 4
    hp_bar.add_theme_stylebox_override("background", health_bg)
    var health_fill := StyleBoxFlat.new()
    health_fill.bg_color = Color("#d3171d")
    health_fill.border_color = Color("#ff6a5c")
    health_fill.border_width_top = 9
    health_fill.border_blend = true
    health_fill.set_corner_radius_all(11)
    # Sit inside the gold line of the frame.
    health_fill.set_expand_margin_all(-4.0)
    hp_bar.add_theme_stylebox_override("fill", health_fill)

    # A dark plate keeps the name readable over a bright sky.
    title_plate = PanelContainer.new()
    var plate := StyleBoxFlat.new()
    plate.bg_color = Color(0.03,0.04,0.07,0.62)
    plate.set_corner_radius_all(9)
    plate.content_margin_left = 14
    plate.content_margin_right = 16
    plate.content_margin_top = 4
    plate.content_margin_bottom = 5
    title_plate.add_theme_stylebox_override("panel", plate)
    title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
    $UI.add_child(title_plate)
    var lines := VBoxContainer.new()
    lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lines.add_theme_constant_override("separation", 3)
    title_plate.add_child(lines)
    objective_label = Label.new()
    objective_label.text = tr("NAPI KIHÍVÁS   •   %s") % Daily.text(Daily.day) if Daily.active else StageGenerator.heading(stage_number)
    if Endless.active:
        objective_label.text = tr("VÉGTELEN   •   %d. SZAKASZ") % (Endless.segment + 1)
    UiKit.style_label(objective_label, 20)
    lines.add_child(objective_label)

    kill_label = Label.new()
    UiKit.style_label(kill_label, 18, UiKit.GOLD, UiKit.TEXT)
    lines.add_child(kill_label)
    boon_bar = preload("res://scripts/boon_bar.gd").make(player)
    $UI.add_child(boon_bar)

    UiKit.style_label(status_label, STATUS_FONT, Color("#ffe3a6"))
    status_label.add_theme_color_override("font_outline_color", Color("#2a1208"))
    status_label.add_theme_constant_override("outline_size", 10)
    status_label.z_index = 101

    end_panel = ColorRect.new()
    end_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    end_panel.color = Color(0.015, 0.012, 0.025, 0.76)
    end_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    end_panel.visible = false
    end_panel.z_index = 90
    $UI.add_child(end_panel)

    restart_button.text = tr("ÚJRAINDÍTÁS")
    restart_button.visible = false
    restart_button.z_index = 120
    restart_button.mouse_filter = Control.MOUSE_FILTER_STOP
    restart_button.focus_mode = Control.FOCUS_NONE
    UiKit.style_button(restart_button, 24)

    next_button = Button.new()
    next_button.text = tr("KÖVETKEZŐ PÁLYA")
    UiKit.style_button(next_button, 24, true)
    next_button.z_index = 120
    next_button.visible = false
    $UI.add_child(next_button)
    next_button.pressed.connect(_open_next_stage)

    controls.z_index = 10

    vignette = ColorRect.new()
    vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vignette.color = Color(0.35, 0.0, 0.0, 0.0)
    vignette.z_index = 5
    $UI.add_child(vignette)
    $UI.move_child(vignette, 0)

    _menu_button("ViewMenu", preload("res://assets/ui/hud/icon_eye.svg")).pressed.connect($Player/CameraPivot.toggle_view)
    _menu_button("PauseMenu", preload("res://assets/ui/hud/icon_pause.svg")).pressed.connect(_open_pause)
    $UI/Controls/Joystick.changed.connect(player.set_touch_axis)
    _build_stage_panel()
    _style_control_buttons()
    _layout_mobile_interface()
    get_viewport().size_changed.connect(_layout_mobile_interface)

# A small round button of the upper right corner.
func _menu_button(node_name: String, icon: Texture2D) -> Button:
    var button := Button.new()
    button.name = node_name
    button.focus_mode = Control.FOCUS_NONE
    button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    var disc := StyleBoxTexture.new()
    disc.texture = preload("res://assets/ui/hud/hud_gombkeret.png")
    disc.modulate_color = Color(1, 1, 1, 0.9)
    var pressed := disc.duplicate() as StyleBoxTexture
    pressed.modulate_color = Color(1.9, 1.25, 1.1, 1.0)
    for state in ["normal", "hover"]:
        button.add_theme_stylebox_override(state, disc)
    for state in ["pressed", "hover_pressed"]:
        button.add_theme_stylebox_override(state, pressed)
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    var picture := UiKit.image_rect(icon)
    picture.position = Vector2.ONE * MENU_SIZE * 0.27
    picture.size = Vector2.ONE * MENU_SIZE * 0.46
    button.add_child(picture)
    controls.add_child(button)
    return button

func _style_control_buttons() -> void:
    var captions := {"Jump":tr("UGRÁS"), "Block":tr("VÉDÉS"), "Attack":tr("TÁMADÁS"), "Dash":tr("VÁGTA")}
    var icons := {"Jump":preload("res://assets/ui/hud/icon_jump.svg"), "Block":preload("res://assets/ui/hud/icon_shield.svg"), "Attack":preload("res://assets/ui/hud/icon_sword.svg"), "Dash":preload("res://assets/ui/hud/icon_dash.svg")}
    var disc := StyleBoxTexture.new()
    disc.texture = preload("res://assets/ui/hud/hud_gombkeret.png")
    disc.modulate_color = Color(1, 1, 1, 0.93)
    var pressed := disc.duplicate() as StyleBoxTexture
    pressed.modulate_color = Color(1.9, 1.25, 1.1, 1.0)
    var dash := Button.new()
    dash.name = "Dash"
    dash.visible = player.can_dash
    $UI/Controls/Actions.add_child(dash)
    for button: Button in [$UI/Controls/Actions/Jump,$UI/Controls/Actions/Attack,$UI/Controls/Actions/Block,dash]:
        button.set_script(preload("res://scripts/round_touch_button.gd"))
        button.call("_ready")
        button.text = ""
        button.focus_mode = Control.FOCUS_NONE
        button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        button.add_theme_stylebox_override("normal", disc)
        button.add_theme_stylebox_override("hover", disc)
        button.add_theme_stylebox_override("pressed", pressed)
        button.add_theme_stylebox_override("hover_pressed", pressed)
        button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
        var picture := UiKit.image_rect(icons[str(button.name)])
        picture.name = "Picture"
        button.add_child(picture)
        var caption := Label.new()
        caption.name = "Caption"
        caption.text = captions[str(button.name)]
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        UiKit.style_label(caption, 17)
        button.add_child(caption)

func mobile_safe_rect() -> Rect2:
    return UiKit.safe_rect(get_viewport())

func _layout_mobile_interface(safe_override: Rect2 = Rect2()) -> void:
    if hp_bar == null:
        return
    UiKit.fit_canvas(get_window())
    var safe := mobile_safe_rect() if safe_override.size == Vector2.ZERO else safe_override
    var bar_width := clampf(safe.size.x * 0.25, 320.0, 400.0)
    $UI/HealthPanel.position = safe.position + Vector2(40,16)
    $UI/HealthPanel.size = Vector2(bar_width,64)
    $UI/HealthPanel/HPText.position = Vector2(4,0)
    hp_bar.position = Vector2(0,32)
    hp_bar.size = Vector2(bar_width,32)
    # Upright, the longest names would run under the menu buttons.
    var plate_top := 104.0 if UiKit.is_upright(safe.size) else 86.0
    title_plate.position = safe.position + Vector2(38,plate_top)
    boon_bar.position = safe.position + Vector2(44,plate_top+76.0)
    for item in [["PauseMenu",1],["ViewMenu",2]]:
        var button: Button = controls.get_node(item[0])
        button.position = Vector2(safe.end.x-18.0-(MENU_SIZE+12.0)*item[1]+12.0,safe.position.y+16)
        button.size = Vector2.ONE*MENU_SIZE
    var actions: Control = $UI/Controls/Actions
    actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    actions.position = Vector2(safe.end.x-326,safe.end.y-292)
    actions.size = Vector2(304,262)
    for item in [[$UI/Controls/Actions/Block,Vector2(0,128),120.0],[$UI/Controls/Actions/Jump,Vector2(100,0),120.0],[$UI/Controls/Actions/Attack,Vector2(172,130),132.0],[$UI/Controls/Actions/Dash,Vector2(222,22),98.0]]:
        var diameter: float = item[2]
        item[0].position = item[1]
        item[0].size = Vector2(diameter,diameter)
        item[0].get_node("Picture").position = Vector2(diameter*0.29,diameter*0.17)
        item[0].get_node("Picture").size = Vector2.ONE*diameter*0.42
        item[0].get_node("Caption").position = Vector2(0,diameter*0.61)
        item[0].get_node("Caption").size = Vector2(diameter,24)
    var joystick: Control = $UI/Controls/Joystick
    joystick.position = Vector2(safe.position.x+28,safe.end.y-220)
    _place_status(safe)
    if captain_bar:
        captain_bar.lay_out(safe)
    if score:
        score.position = Vector2(safe.end.x-18.0-score.size.x,safe.position.y+16.0+MENU_SIZE+6.0)
    if UiKit.is_upright(safe.size):
        # Below the plate and the helpers, not across them.
        status_label.position.y = safe.position.y+plate_top+150.0
    _layout_end_buttons(safe)

# The end screen: one column of equal buttons in the middle, under the message.
func _layout_end_buttons(safe: Rect2) -> void:
    var column := [next_button, restart_button, home_button].filter(func(button): return button != null and button.visible)
    if result_screen:
        _layout_result(safe, column)
        return
    var step := END_BUTTON.y+16.0
    var top := safe.get_center().y-step*0.5
    if ended:
        status_label.position.y = top-status_label.size.y-20.0
    for button: Button in column:
        button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
        button.custom_minimum_size = END_BUTTON
        button.size = END_BUTTON
        button.position = Vector2(safe.get_center().x-END_BUTTON.x*0.5, top)
        top += step

# A won stage: the summary on top, the buttons below it, side by side lying
# down and stacked upright.
func _layout_result(safe: Rect2, buttons: Array) -> void:
    var upright := UiKit.is_upright(safe.size)
    var size := Vector2(minf(END_BUTTON.x, (safe.size.x-48.0-16.0*(buttons.size()-1))/(1 if upright else buttons.size())), END_BUTTON.y)
    var block := size.y*buttons.size()+16.0*(buttons.size()-1) if upright else size.y
    var top := safe.end.y-(40.0 if upright else 18.0)-block
    var left := safe.get_center().x-(size.x if upright else size.x*buttons.size()+16.0*(buttons.size()-1))*0.5
    for index in range(buttons.size()):
        var button: Button = buttons[index]
        button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
        button.custom_minimum_size = size
        button.size = size
        button.position = Vector2(left, top+index*(size.y+16.0)) if upright else Vector2(left+index*(size.x+16.0), top)
    result_screen.arrange(Rect2(safe.position+Vector2(24,16), Vector2(safe.size.x-48.0, top-safe.position.y-32.0)))

func _show_result(heading: String, run: Dictionary) -> void:
    var screen := StageResult.new()
    screen.setup(heading, StageGenerator.title(stage_number), run)
    _present(screen)

func _present(screen: Control) -> void:
    result_screen = screen
    if has_node("FrameMeter"): # Its lines would lie on the buttons.
        get_node("FrameMeter").visible = false
    result_screen.z_index = 100
    # The panel carries the message; the run's HUD makes way for it.
    for item: Control in [status_label, $UI/HealthPanel, title_plate, boon_bar, captain_bar, score]:
        if item:
            item.visible = false
    $UI.add_child(result_screen)
    _layout_mobile_interface()

func _on_hp_changed(value: int) -> void:
    if hp_bar:
        hp_bar.value = value

func _on_enemy_defeated() -> void:
    if goal.overlaps_body(player):
        call_deferred("_on_goal_body_entered", player)
    enemies_defeated += 1
    _update_kills()
    _pulse_status(tr("ELLENFÉL LEGYŐZVE"))

func _update_kills() -> void:
    if kill_label and Endless.active:
        kill_label.text = tr("TÁV: %d m   •   ŐRÖK: %d / %d") % [Endless.metres(), enemies_defeated, enemies_total]
    elif kill_label:
        var aim := StageGenerator.aim(stage_number)
        kill_label.text = tr("ŐRÖK: %d / %d") % [enemies_defeated, enemies_total] if aim.is_empty() else tr("CÉL: %s   •   ŐRÖK: %d / %d") % [aim, enemies_defeated, enemies_total]

func _on_player_attack() -> void:
    pass

func _on_boon_gained(kind: String) -> void:
    _pulse_status({
        "heal": tr("GYÓGYITAL +%d") % player.heal_amount,
        "shield": tr("VÉDŐPAJZS: %d ÜTÉS") % player.BOONS["shield"],
        "power": tr("LÁNGPENGE: DUPLA SEBZÉS"),
        "haste": tr("SZÁRNYAS CSIZMA: GYORSABB JÁRÁS"),
    }[kind], 1.1)

func _on_keepsake_found(kind: String, slot: int) -> void:
    if Endless.active:
        return
    var cape := Progress.cape()
    if not Progress.keep(stage_number, kind, slot):
        push_error("Unable to save a keepsake")
    if kind == "page":
        _pulse_status(tr("NAPLÓOLDAL: %s") % Journal.title(stage_number), 1.6)
        return
    var found := Progress.keepsakes(stage_number, difficulty_index)
    if Progress.cape() > cape:
        new_cape = Progress.cape()
        _pulse_status(tr("ÚJ KÖPENY A KÖVETKEZŐ PÁLYÁTÓL!"), 1.6)
    else:
        _pulse_status(tr("ARANY LILIOM: %d / %d") % [found["lilies"], found["lily_total"]], 1.1)

func _on_player_damage(amount: int, blocked: bool) -> void:
    if vignette:
        vignette.color = Color(0.1, 0.35, 0.8, 0.22) if blocked else Color(0.6, 0.0, 0.0, 0.28)
        var tween := create_tween()
        tween.tween_property(vignette, "color:a", 0.0, 0.3)
    _pulse_status(tr("A PAJZS KIVÉDTE") if amount == 0 else tr("VÉDVE -%d") % amount if blocked else tr("TALÁLAT -%d") % amount)

# The message stands in the middle, or as near to it as the bars and buttons
# beside it allow; one too long for that room is written smaller.
func _place_status(safe := mobile_safe_rect()) -> void:
    var left := safe.position.x+20.0
    var right := safe.end.x-20.0
    if not ended and not UiKit.is_upright(safe.size):
        left = $UI/HealthPanel.position.x+$UI/HealthPanel.size.x+16.0
        right = controls.get_node("ViewMenu").position.x-16.0
    var font := status_label.get_theme_font("font")
    var wide := font.get_string_size(status_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, STATUS_FONT).x+10.0
    var fit := minf(1.0, (right-left)/wide)
    status_label.add_theme_font_size_override("font_size", floori(STATUS_FONT*fit))
    wide = minf(wide, right-left)
    status_label.size.x = wide
    status_label.position.x = clampf(safe.get_center().x-wide*0.5, left, right-wide)

func _pulse_status(text_value: String, hold := 0.45) -> void:
    if ended:
        return
    status_label.text = text_value
    status_label.modulate.a = 1.0
    _place_status()
    if status_tween:
        status_tween.kill()
    status_tween = create_tween()
    status_tween.tween_interval(hold)
    status_tween.tween_property(status_label, "modulate:a", 0.0, 0.35)
    status_tween.tween_callback(func():
        if not ended:
            status_label.text = ""
            status_label.modulate.a = 1.0
    )

func _on_player_died() -> void:
    if Endless.active:
        if not ended:
            _end_endless()
        return
    _finish_game(tr("A HŐSÖK MEGÁLLÍTOTTAK"))

func _on_goal_body_entered(body: Node) -> void:
    if body != player or ended:
        return
    if get_tree().get_nodes_in_group("captains").any(func(captain: Node) -> bool: return not captain.dead):
        _pulse_status(tr("ELŐBB GYŐZD LE A KAPITÁNYT!"))
        return
    if Endless.active:
        _next_section()
        return
    if Daily.active:
        _finish_daily()
        return
    var run := Progress.record_run(stage_number, difficulty_index, run_time, enemies_defeated, enemies_total, float(player.hp) / player.max_hp)
    var message := tr("%d. PÁLYA TELJESÍTVE") % stage_number
    var fresh := Progress.record_missions(stage_number, missions.met())
    if stage_number < Progress.STAGES:
        _unlock_stage(stage_number + 1)
        if stage_number == Progress.OPENS:
            message = tr("A KAPITÁNY LEGYŐZVE — A HERCEGNŐ VÁRA A TIÉD!")
        _finish_game(message)
        next_button.visible = true
        next_button.move_to_front()
    else:
        message = tr("A CSILLAGŐR LEGYŐZVE — AZ ÉG KAPUJA NYITVA ÁLL!")
        _finish_game(message)
    run.merge(Progress.keepsakes(stage_number, difficulty_index))
    run["new_cape"] = new_cape
    run["missions"] = range(3).filter(func(index: int) -> bool: return fresh & (1 << index) != 0).map(func(index: int) -> String: return Missions.text(stage_number, index))
    run.merge(Progress.record_score(stage_number, difficulty_index, _final_score(run["lilies"])))
    _show_result(message, run)

# The endless run goes on: a new section replaces this one.
func _next_section() -> void:
    ended = true
    player.set_physics_process(false)
    Endless.cross(self)
    StageDoor.enter(get_tree(), _stage_path(Endless.stage()))

func _end_endless() -> void:
    var run := Endless.finish(self)
    _finish_game(tr("A HŐSÖK MEGÁLLÍTOTTAK"))
    restart_button.text = tr("ÚJRA")
    var screen := EndlessResult.new()
    screen.setup(run)
    _present(screen)

# A new endless run from the first section.
func _new_endless() -> void:
    get_tree().paused = false
    Endless.start()
    StageDoor.enter(get_tree(), _stage_path(Endless.stage()))

# The daily course opens nothing: a badge, a time and the day after.
func _finish_daily() -> void:
    var run := Progress.record_daily(Daily.day, difficulty_index, run_time)
    var message := tr("NAPI KIHÍVÁS TELJESÍTVE")
    _finish_game(message)
    run["score"] = _final_score(0)
    _show_result(message, run)

func _final_score(lilies: int) -> int:
    return score.finish(run_time, Progress.par_time(stage_number, difficulty_index), float(player.hp) / player.max_hp, lilies)

func _stage_path(number: int) -> String:
    return StageDoor.path_of(number)

func _unlocked_stage() -> int:
    return Progress.unlocked_stage()

func _is_stage_unlocked(number: int) -> bool:
    return number <= _unlocked_stage()

func _unlock_stage(number: int) -> void:
    if not Progress.unlock(number):
        push_error("Unable to save unlocked stage")

func _load_difficulty() -> void:
    difficulty_index = Progress.difficulty()

func _apply_difficulty() -> void:
    var player_health := [170, 140, 100]
    var enemy_health := [0.75, 1.0, 1.3]
    var enemy_damage := [0.55, 0.75, 1.2]
    player.max_hp = player_health[difficulty_index]
    player.hp = player.max_hp
    for enemy in get_tree().get_nodes_in_group("enemies"):
        enemy.max_hp = maxi(1, roundi(enemy.max_hp * enemy_health[difficulty_index]))
        enemy.hp = enemy.max_hp
        enemy.damage = maxi(1, roundi(enemy.damage * enemy_damage[difficulty_index]))
        enemy.move_speed *= [0.85, 1.0, 1.12][difficulty_index]
    if Endless.active:
        for enemy in get_tree().get_nodes_in_group("enemies"):
            enemy.max_hp = roundi(enemy.max_hp * Endless.health_factor(Endless.segment))
            enemy.hp = enemy.max_hp
            enemy.damage = roundi(enemy.damage * Endless.damage_factor(Endless.segment))
            enemy.move_speed *= Endless.speed_factor(Endless.segment)
    elif not Daily.active: # The daily course is the same for everyone.
        Upgrades.apply(player)

func _hazard_damage(amount: int) -> int:
    return maxi(1, roundi(amount * [0.75, 1.0, 1.3][difficulty_index]))

func _build_stage_panel() -> void:
    stage_panel = StageSelect.new()
    stage_panel.z_index = 150
    stage_panel.visible = false
    $UI.add_child(stage_panel)
    stage_panel.setup(_unlocked_stage(), stage_number, _difficulty_text())
    stage_panel.stage_chosen.connect(_select_stage)
    stage_panel.back_pressed.connect(_close_stage_panel)
    stage_panel.difficulty_pressed.connect(_cycle_difficulty)
    stage_panel.home_pressed.connect(_go_home)
    pause_panel = PausePanel.new()
    pause_panel.z_index = 140
    pause_panel.visible = false
    $UI.add_child(pause_panel)
    pause_panel.setup()
    pause_panel.resume_pressed.connect(_close_stage_panel)
    pause_panel.restart_pressed.connect(_begin_again)
    pause_panel.stages_pressed.connect(_open_stage_panel)
    pause_panel.home_pressed.connect(_go_home)

func _difficulty_text() -> String:
    return UiKit.difficulty_text(difficulty_index)

func _open_pause() -> void:
    pause_panel.visible = true
    _halt()

func _open_stage_panel() -> void:
    pause_panel.visible = false
    stage_panel.visible = true
    _halt()

func _halt() -> void:
    controls.visible = false
    $UI/Controls/Joystick._reset_pointer()
    player.set_touch_action("block", false)
    get_tree().paused = true

func _close_stage_panel() -> void:
    stage_panel.visible = false
    pause_panel.visible = false
    get_tree().paused = false
    controls.visible = true

# From the pause: the same course from its start.
func _begin_again() -> void:
    if Endless.active: # The whole run, or a section could be tried again and again.
        _new_endless()
        return
    get_tree().paused = false
    StageGenerator.keep_course(true)
    StageDoor.enter(get_tree(), _stage_path(stage_number))

func _cycle_difficulty() -> void:
    var open := Progress.open_level()
    if difficulty_index == open and open < Progress.LEVELS - 1:
        if not _peek:
            _peek = true
            stage_panel.set_difficulty_text(UiKit.locked_text(open + 1))
            get_tree().create_timer(1.8).timeout.connect(_end_peek)
            return
        if open == 0:
            _end_peek()
            return
    difficulty_index = Progress.next_level(difficulty_index)
    if not Progress.set_difficulty(difficulty_index):
        push_error("Unable to save difficulty")
    stage_panel.set_difficulty_text(_difficulty_text())
    get_tree().paused = false
    # Restart so player and guard statistics use the same chosen difficulty.
    if Daily.active:
        StageDoor.enter(get_tree(), _stage_path(stage_number))
        return
    if Endless.active:
        _new_endless()
        return
    # A stage this difficulty has not reached yet falls back to its last open one.
    var far := Progress.unlocked_stage()
    if stage_number > far:
        StageDoor.enter(get_tree(), _stage_path(far))
    else:
        StageDoor.enter(get_tree(), _stage_path(stage_number))

func _end_peek() -> void:
    _peek = false
    stage_panel.set_difficulty_text(_difficulty_text())

func _select_stage(number: int) -> void:
    get_tree().paused = false
    if _is_stage_unlocked(number):
        Daily.stop()
        Endless.stop()
        StageDoor.enter(get_tree(), _stage_path(number))

func _open_next_stage() -> void:
    if stage_number < Progress.STAGES:
        Daily.stop()
        StageDoor.enter(get_tree(), _stage_path(stage_number + 1))

func _go_home() -> void:
    get_tree().paused = false
    player.set_touch_axis(Vector2.ZERO)
    StageDoor.enter(get_tree(), "res://scenes/title.tscn")

func _finish_game(message: String) -> void:
    ended = true
    if status_tween:
        status_tween.kill()
    for group in ["enemies", "hazards", "projectiles"]:
        for actor in get_tree().get_nodes_in_group(group):
            actor.set_physics_process(false)
    status_label.text = message
    status_label.modulate.a = 1.0
    if end_panel:
        end_panel.visible = true
    restart_button.visible = true
    restart_button.disabled = false
    restart_button.mouse_filter = Control.MOUSE_FILTER_STOP
    restart_button.move_to_front()
    home_button = Button.new()
    home_button.text = tr("FŐMENÜ")
    home_button.z_index = 120
    UiKit.style_button(home_button, 24)
    $UI.add_child(home_button)
    home_button.pressed.connect(_go_home)
    _layout_mobile_interface()
    status_label.move_to_front()
    player.set_physics_process(false)
    controls.visible = false
    for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "attack", "block", "dash"]:
        Input.action_release(action)

func _on_restart_gui_input(event: InputEvent) -> void:
    if not ended:
        return
    if event is InputEventScreenTouch and event.pressed:
        _restart()
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _restart()

func _restart() -> void:
    if not ended:
        return
    restart_button.disabled = true
    if Endless.active:
        _new_endless()
        return
    ended = false
    get_tree().paused = false
    StageGenerator.keep_course(player.hp <= 0)
    StageDoor.enter(get_tree(), _stage_path(stage_number))

func _bind_touch_buttons() -> void:
    var bindings := {
        $UI/Controls/Actions/Jump: "jump",
        $UI/Controls/Actions/Attack: "attack",
        $UI/Controls/Actions/Block: "block",
        $UI/Controls/Actions/Dash: "dash"
    }
    for button in bindings:
        var action: StringName = bindings[button]
        button.button_down.connect(func(): player.set_touch_action(action, true))
        button.button_up.connect(func(): player.set_touch_action(action, false))

func _setup_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.22, 0.34, 1)
    sky_mat.sky_horizon_color = Color(0.71, 0.51, 0.4, 1)
    sky_mat.ground_bottom_color = Color(0.09, 0.13, 0.17, 1)
    sky_mat.ground_horizon_color = Color(0.27, 0.21, 0.24, 1)
    sky_mat.sun_angle_max = 12.0
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    # Cool indirect fill keeps graphite armor legible from behind.
    env.ambient_light_color = AMBIENT_COLOR
    env.ambient_light_energy = 0.25
    # Render-12 pass (docs/RENDER-12.md): ACES replaces Filmic — same
    # one-time cost, better highlight roll-off on gold/emissives.
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    # Restrained glow: high HDR threshold, so only genuinely emissive
    # surfaces (goal, eyes, lava trim) bloom; the 75% 3D scale keeps
    # the Mobile glow pass cheap. Levels 4-7 off: no wide halos.
    env.glow_intensity = 0.35
    env.glow_strength = 0.75
    env.glow_bloom = 0.1
    env.glow_hdr_threshold = 1.0
    env.set("glow_levels/1", 0.6)
    env.set("glow_levels/2", 0.4)
    env.set("glow_levels/3", 0.25)
    env.set("glow_levels/4", 0.0)
    env.set("glow_levels/5", 0.0)
    env.set("glow_levels/6", 0.0)
    env.set("glow_levels/7", 0.0)
    env.fog_enabled = true
    env.fog_light_color = Color(0.46, 0.40, 0.34, 1)
    env.fog_light_energy = 0.42
    env.fog_density = 0.0010
    env.fog_height = 0.0
    # Volumetric fog exists in the Mobile renderer but costs a 3D
    # froxel pass over the whole view: switchable for experiments,
    # OFF by default (Levi's no-FPS-loss rule). Flip the const to try
    # it on device; the distance fog above stays the shipped look.
    env.volumetric_fog_enabled = VOLUMETRIC_FOG
    if VOLUMETRIC_FOG:
        env.volumetric_fog_density = 0.015
        env.volumetric_fog_length = 50.0
        env.volumetric_fog_sky_affect = 0.25
        env.volumetric_fog_albedo = Color(0.46, 0.40, 0.34)
    $WorldEnvironment.environment = env
    picture = PictureQuality.new()
    picture.side = side_view
    add_child(picture)
    if FrameMeter.wanted():
        var meter := FrameMeter.new()
        meter.quality = picture
        add_child(meter)
    $Sun.light_color = SUN_COLOR
    $Sun.light_energy = 0.60
    $Sun.shadow_blur = 1.6
    if on_side_course():
        # Cheap shadow-free camera-side fill: the dark playable silhouette
        # is not allowed to disappear against high-value courtyard stones.
        var front_fill := DirectionalLight3D.new()
        front_fill.name = "CharacterFill"
        front_fill.rotation_degrees = Vector3(-18,-90,0)
        front_fill.light_color = Color(0.81, 0.88, 1.0)
        front_fill.light_energy = 0.18
        front_fill.shadow_enabled = false
        add_child(front_fill)

func _build_boundaries() -> void:
    var half_width := StageGenerator.width(stage_number) * 0.5 - 0.3
    var stone := StandardMaterial3D.new()
    stone.albedo_color = Color(0.49, 0.57, 0.6)
    stone.roughness = 0.92
    var end_z: float = segment_streamer.stage_end_z() if segment_streamer != null else StageGenerator.end_z(stage_number, difficulty_index)
    var center_z := (end_z - 15.0) * 0.5
    _boundary("BoundaryWest", Vector3(-half_width, 5, center_z), Vector3(0.5, 12, end_z + 15), stone)
    _boundary("BoundaryEast", Vector3(half_width, 5, center_z), Vector3(0.5, 12, end_z + 15), stone)
    _boundary("BoundaryRear", Vector3(0, 5, -14.7), Vector3(half_width * 2, 12, 0.5), stone)
    _boundary("BoundaryFront", Vector3(0, 5, end_z - 0.3), Vector3(half_width * 2, 12, 0.5), stone)

func _boundary(node_name: String, center: Vector3, dimensions: Vector3, stone: Material) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = center
    add_child(body)
    var collision := CollisionShape3D.new()
    collision.name = "Collision"
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    # Invisible collision keeps the scenery outside the traversable corridor.
