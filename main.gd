extends Node3D

const SAVE_PATH := "user://urban_life_save.json"
var cash := 25000
var fuel := 65.0
var health := 100
var wanted := 0
var owned_homes := ["Стартовый дом"]
var owned_cars := ["Седан", "Спорткупе"]
var selected_car := "Седан"
var mission_stage := 0
var job_done := false

var player: CharacterBody3D
var cars: Array[CharacterBody3D] = []
var active_car: CharacterBody3D = null
var hud: Label
var panel: Panel
var panel_text: Label
var police: Node3D
var police_timer := 0.0

var mission_names := [
    "Познакомься с городом: посети магазин",
    "Закончи смену на складе",
    "Заправь автомобиль",
    "Вернись к своему дому"
]

func _ready():
    _setup_controls()
    _make_world()
    _make_player()
    _make_cars()
    _make_people()
    _make_ui()
    load_game()
    update_hud()

func _setup_controls():
    for pair in [["move_left", KEY_A], ["move_left", KEY_LEFT], ["move_right", KEY_D], ["move_right", KEY_RIGHT],
    ["move_forward", KEY_W], ["move_forward", KEY_UP], ["move_back", KEY_S], ["move_back", KEY_DOWN],
    ["sprint", KEY_SHIFT], ["interact", KEY_E], ["phone", KEY_P], ["garage", KEY_G], ["close_panel", KEY_ESCAPE]]:
        _key(pair[0], pair[1])
    _button("interact", JOY_BUTTON_A)
    _button("close_panel", JOY_BUTTON_B)
    _button("garage", JOY_BUTTON_X)
    _button("phone", JOY_BUTTON_Y)
    _button("sprint", JOY_BUTTON_LEFT_STICK)
    _button("move_left", JOY_BUTTON_DPAD_LEFT)
    _button("move_right", JOY_BUTTON_DPAD_RIGHT)
    _button("move_forward", JOY_BUTTON_DPAD_UP)
    _button("move_back", JOY_BUTTON_DPAD_DOWN)
    _axis("move_left", JOY_AXIS_LEFT_X, -1.0)
    _axis("move_right", JOY_AXIS_LEFT_X, 1.0)
    _axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
    _axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
    _button("accelerate", JOY_BUTTON_RIGHT_SHOULDER)
    _button("brake", JOY_BUTTON_LEFT_SHOULDER)
    _key("accelerate", KEY_W)
    _key("brake", KEY_S)
    _key("exit_vehicle", KEY_E)
    _button("exit_vehicle", JOY_BUTTON_A)

func _key(action: String, keycode: Key):
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.keycode = keycode
    InputMap.action_add_event(action, event)

func _button(action: String, button: JoyButton):
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventJoypadButton.new()
    event.button_index = button
    InputMap.action_add_event(action, event)

func _axis(action: String, axis: JoyAxis, direction: float):
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventJoypadMotion.new()
    event.axis = axis
    event.axis_value = direction
    InputMap.action_add_event(action, event)

func _make_world():
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.65, 0.72, 0.82)
    environment.ambient_light_energy = 0.8
    world.environment = environment
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50, -30, 0)
    sun.light_energy = 1.2
    add_child(sun)

    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(180, 180)
    ground.mesh = plane
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.18, 0.35, 0.2)
    ground.material_override = ground_mat
    ground.position.y = -0.1
    add_child(ground)

    _make_road(Vector3(0, 0.02, 0), Vector3(12, 0.1, 150))
    _make_road(Vector3(0, 0.03, 0), Vector3(150, 0.1, 12))
    for i in range(8):
        var building := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(8 + (i % 3) * 2, 8 + (i % 4) * 2, 8)
        building.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = [Color(0.55,0.57,0.62), Color(0.68,0.58,0.45), Color(0.42,0.5,0.58)][i % 3]
        building.material_override = mat
        building.position = Vector3(-22 if i % 2 == 0 else 22, mesh.size.y / 2.0, -35 + i * 10)
        add_child(building)

func _make_road(pos: Vector3, size: Vector3):
    var road := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    road.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.13, 0.15)
    road.material_override = mat
    road.position = pos
    add_child(road)

func _make_player():
    player = CharacterBody3D.new()
    player.name = "Player"
    var mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.height = 1.8
    capsule.radius = 0.35
    mesh.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.2, 0.45, 0.85)
    mesh.material_override = mat
    player.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.height = 1.8
    shape.radius = 0.35
    collision.shape = shape
    player.add_child(collision)
    player.position = Vector3(0, 1, 8)
    add_child(player)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 4, 7)
    camera.rotation_degrees = Vector3(-18, 0, 0)
    camera.current = true
    player.add_child(camera)

func _make_cars():
    _create_car("Седан", Vector3(5, 0.8, 5), Color(0.7, 0.12, 0.1), 18.0)
    _create_car("Спорткупе", Vector3(-5, 0.8, 5), Color(0.1, 0.25, 0.8), 26.0)

func _create_car(car_name: String, pos: Vector3, car_color: Color, max_speed: float):
    var car := CharacterBody3D.new()
    car.name = car_name
    car.set_meta("max_speed", max_speed)
    car.set_meta("speed", 0.0)
    var body := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(2.0, 0.8, 4.0)
    body.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = car_color
    body.material_override = mat
    car.add_child(body)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 0.8, 4.0)
    collision.shape = shape
    car.add_child(collision)
    car.position = pos
    add_child(car)
    cars.append(car)

func _make_people():
    for i in range(5):
        var person := MeshInstance3D.new()
        var mesh := CapsuleMesh.new()
        mesh.height = 1.7
        mesh.radius = 0.3
        person.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.7, 0.55, 0.35)
        person.material_override = mat
        person.position = Vector3(-12 + i * 6, 0.9, -12 - (i % 2) * 6)
        add_child(person)

func _make_ui():
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(20, 20)
    hud.add_theme_font_size_override("font_size", 22)
    layer.add_child(hud)
    panel = Panel.new()
    panel.position = Vector2(300, 150)
    panel.size = Vector2(680, 360)
    panel.visible = false
    layer.add_child(panel)
    panel_text = Label.new()
    panel_text.position = Vector2(20, 20)
    panel_text.size = Vector2(640, 320)
    panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    panel.add_child(panel_text)

func _physics_process(delta):
    if active_car == null:
        _walk(delta)
    else:
        _drive(delta)
    _update_police(delta)

func _walk(delta):
    var input_dir := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )
    if input_dir.length() > 1:
        input_dir = input_dir.normalized()
    var speed := 8.0 if Input.is_action_pressed("sprint") else 5.0
    var direction := Vector3(input_dir.x, 0, input_dir.y)
    player.velocity.x = direction.x * speed
    player.velocity.z = direction.z * speed
    player.velocity.y = -1.0
    player.move_and_slide()
    if Input.is_action_just_pressed("interact"):
        _try_enter_car()
    if Input.is_action_just_pressed("phone"):
        _show_panel("Телефон\nБаланс: $%s\nЗдоровье: %s\nУровень розыска: %s" % [cash, health, wanted])
    if Input.is_action_just_pressed("garage"):
        _show_panel("Гараж\nМашины: " + ", ".join(owned_cars) + "\nВыбрана: " + selected_car)
    if Input.is_action_just_pressed("close_panel"):
        panel.visible = false

func _try_enter_car():
    var nearest: CharacterBody3D = null
    var best := 3.5
    for car in cars:
        var distance := player.global_position.distance_to(car.global_position)
        if distance < best:
            best = distance
            nearest = car
    if nearest != null:
        active_car = nearest
        player.visible = false

func _drive(delta):
    if Input.is_action_just_pressed("exit_vehicle"):
        player.global_position = active_car.global_position + Vector3(2.5, 0, 0)
        player.visible = true
        active_car.set_meta("speed", 0.0)
        active_car = null
        return
    var speed: float = active_car.get_meta("speed")
    var max_speed: float = active_car.get_meta("max_speed")
    if Input.is_action_pressed("accelerate") and fuel > 0:
        speed = min(speed + 12.0 * delta, max_speed)
        fuel = max(fuel - 0.15 * delta, 0.0)
    elif Input.is_action_pressed("brake"):
        speed = max(speed - 20.0 * delta, 0.0)
    else:
        speed = move_toward(speed, 0.0, 2.0 * delta)
    active_car.set_meta("speed", speed)
    var steer := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    active_car.rotation.y -= steer * delta * clamp(speed / 8.0, 0.2, 1.5)
    active_car.velocity = -active_car.global_transform.basis.z * speed
    active_car.move_and_slide()
    if active_car.global_position.distance_to(Vector3(0, 0, 0)) < 5 and fuel < 100:
        if Input.is_action_just_pressed("interact"):
            fuel = min(fuel + 25.0, 100.0)
    update_hud()

func _update_police(delta):
    police_timer += delta
    if police_timer > 8.0 and wanted > 0:
        police_timer = 0.0
        cash = max(cash - 100, 0)
        wanted = max(wanted - 1, 0)
        update_hud()

func _show_panel(message: String):
    panel_text.text = message
    panel.visible = true

func update_hud():
    if hud:
        hud.text = "URBAN LIFE I  |  Деньги: $%s  |  Бензин: %d%%  |  Здоровье: %s" % [cash, int(fuel), health]

func save_game():
    var data := {"cash": cash, "fuel": fuel, "health": health, "wanted": wanted, "mission_stage": mission_stage}
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))

func load_game():
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file:
        var data = JSON.parse_string(file.get_as_text())
        if data is Dictionary:
            cash = int(data.get("cash", cash))
            fuel = float(data.get("fuel", fuel))
            health = int(data.get("health", health))
            wanted = int(data.get("wanted", wanted))
            mission_stage = int(data.get("mission_stage", mission_stage))

func _notification(what):
    if what == NOTIFICATION_WM_CLOSE_REQUEST:
        save_game()
