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

func _box(n: String, pos: Vector3, size: Vector3, color: Color):
    var body := StaticBody3D.new()
    body.name = n
    body.position = pos
    var node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    node.material_override = material
    body.add_child(node)
    var collision := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = size
    collision.shape = box_shape
    body.add_child(collision)
    add_child(body)
    return body

func _make_world():
    _box("Земля", Vector3(0,-0.15,0), Vector3(180,0.2,180), Color(0.20,0.38,0.22))
    _box("Главная дорога", Vector3(0,0,0), Vector3(12,0.08,150), Color(0.12,0.12,0.13))
    for i in range(8):
        _box("Городской дом", Vector3(-22 + (i%4)*14,2,-25 - int(i/4)*18), Vector3(9,4,9), Color(0.65,0.56,0.43))
    for i in range(12):
        _make_tree(Vector3(28 + (i%4)*7,0,-30 - int(i/4)*10))
    _box("Дом игрока", Vector3(18,2,12), Vector3(12,4,10), Color(0.55,0.48,0.4))
    _box("Гараж", Vector3(18,1.5,25), Vector3(14,3,9), Color(0.32,0.34,0.38))
    _box("Склад", Vector3(-30,2,25), Vector3(14,4,12), Color(0.42,0.48,0.55))
    _box("Магазин", Vector3(-30,2,-15), Vector3(12,4,10), Color(0.35,0.58,0.48))
    _box("Больница", Vector3(32,2,35), Vector3(16,4,13), Color(0.82,0.82,0.84))
    _box("Пляж", Vector3(0,-0.03,72), Vector3(180,0.05,30), Color(0.78,0.68,0.45))
    _box("Полицейский участок", Vector3(-48,2,-20), Vector3(14,4,12), Color(0.25,0.36,0.55))
    _box("АЗС", Vector3(35,1.5,-20), Vector3(18,3,14), Color(0.85,0.72,0.25))
    _box("Навес АЗС", Vector3(35,4,-20), Vector3(16,0.5,10), Color(0.9,0.15,0.12))
    _box("Новый дом", Vector3(52,2,10), Vector3(13,4,11), Color(0.62,0.52,0.42))

func _make_tree(pos: Vector3):
    _box("Ствол", pos + Vector3(0,1.5,0), Vector3(0.8,3,0.8), Color(0.3,0.18,0.08))
    var crown := MeshInstance3D.new()
    crown.position = pos + Vector3(0,3.6,0)
    var mesh := SphereMesh.new()
    mesh.radius = 2.2
    mesh.height = 4.4
    crown.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.08,0.3,0.1)
    crown.material_override = mat
    add_child(crown)

func _make_player():
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0,0.2,0)
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.height = 1.8
    body.mesh = capsule
    body.position.y = 0.9
    player.add_child(body)
    var shape := CollisionShape3D.new()
    var cs := CapsuleShape3D.new()
    cs.height = 1.8
    shape.shape = cs
    shape.position.y = 0.9
    player.add_child(shape)
    var camera := Camera3D.new()
    camera.position = Vector3(0,4,7)
    camera.rotation_degrees.x = -18
    player.add_child(camera)
    add_child(player)

func _make_cars():
    _spawn_car("Седан", Vector3(4,0.6,3), Color(0.12,0.35,0.8), 13.0)
    _spawn_car("Спорткупе", Vector3(8,0.6,3), Color(0.8,0.12,0.1), 18.0)

func _spawn_car(car_name: String, pos: Vector3, color: Color, max_speed: float):
    var car := CharacterBody3D.new()
    car.name = car_name
    car.position = pos
    car.set_meta("max_speed", max_speed)
    car.set_meta("speed", 0.0)
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.1,0.9,4.0)
    body.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    body.material_override = mat
    body.position.y = 0.5
    car.add_child(body)
    var roof := MeshInstance3D.new()
    var roof_mesh := BoxMesh.new()
    roof_mesh.size = Vector3(1.7,0.65,1.9)
    roof.mesh = roof_mesh
    roof.position = Vector3(0,1.2,-0.2)
    roof.material_override = mat
    car.add_child(roof)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2.1,1.1,4.0)
    shape.shape = box
    shape.position.y = 0.55
    car.add_child(shape)
    add_child(car)
    cars.append(car)

func _make_people():
    _person("Житель", Vector3(-12,0,-10), Color(0.7,0.55,0.35))
    _person("Продавец", Vector3(-30,0,-7), Color(0.2,0.65,0.4))
    _person("Медик", Vector3(32,0,25), Color(0.9,0.9,0.9))
    _person("Полицейский", Vector3(-48,0,-10), Color(0.15,0.25,0.75), true)

func _person(label: String, pos: Vector3, color: Color, is_police := false):
    var npc := Node3D.new()
    npc.name = label
    npc.position = pos
    var mesh_node := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.height = 1.8
    mesh_node.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mesh_node.material_override = mat
    mesh_node.position.y = 0.9
    npc.add_child(mesh_node)
    var tag := Label3D.new()
    tag.text = label
    tag.position.y = 2.2
    tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    npc.add_child(tag)
    add_child(npc)
    if is_police:
        police = npc

func _make_ui():
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(20,18)
    hud.add_theme_font_size_override("font_size", 20)
    layer.add_child(hud)
    var help := Label.new()
    help.text = "WASD / левый стик — движение | E / A — действие или сесть | W/S или RB/LB — газ/тормоз | P/Y — телефон"
    help.position = Vector2(20,58)
    layer.add_child(help)
    panel = Panel.new()
    panel.position = Vector2(330,130)
    panel.size = Vector2(620,420)
    panel.visible = false
    layer.add_child(panel)
    panel_text = Label.new()
    panel_text.position = Vector2(22,20)
    panel_text.size = Vector2(570,370)
    panel_text.add_theme_font_size_override("font_size", 20)
    panel.add_child(panel_text)
    _add_touch_button(layer, "↑", Vector2(112, 520), "move_forward")
    _add_touch_button(layer, "↓", Vector2(112, 630), "move_back")
    _add_touch_button(layer, "←", Vector2(52, 575), "move_left")
    _add_touch_button(layer, "→", Vector2(172, 575), "move_right")
    _add_touch_button(layer, "БЕГ", Vector2(235, 625), "sprint")
    _add_touch_button(layer, "ДЕЙСТВИЕ", Vector2(1080, 570), "interact")
    _add_touch_button(layer, "ТЕЛЕФОН", Vector2(1080, 475), "phone")
    _add_touch_button(layer, "ГАРАЖ", Vector2(1080, 375), "garage")
    _add_touch_button(layer, "ЗАКРЫТЬ", Vector2(1080, 275), "close_panel")
    _add_touch_button(layer, "ГАЗ", Vector2(965, 625), "accelerate")
    _add_touch_button(layer, "ТОРМОЗ", Vector2(965, 525), "brake")

func _add_touch_button(layer: CanvasLayer, caption: String, pos: Vector2, action: String):
    var button := Button.new()
    button.text = caption
    button.position = pos
    button.size = Vector2(100, 78)
    button.add_theme_font_size_override("font_size", 18)
    button.modulate = Color(1, 1, 1, 0.82)
    button.focus_mode = Control.FOCUS_NONE
    button.button_down.connect(_touch_action_down.bind(action))
    button.button_up.connect(_touch_action_up.bind(action))
    layer.add_child(button)

func _touch_action_down(action: String):
    Input.action_press(action)

func _touch_action_up(action: String):
    Input.action_release(action)

func update_hud():
    var mode := "Пешком"
    if active_car:
        mode = "За рулём: " + str(active_car.name)
    var mission := mission_names[mission_stage] if mission_stage < mission_names.size() else "Все задания выполнены!"
    hud.text = "URBAN LIFE I | $%d | HP %d | Бензин %.0f%% | %s\\nЗадание: %s" % [cash, health, fuel, mode, mission]

func _physics_process(delta):
    if active_car:
        _drive_car(delta)
    else:
        _walk_player(delta)
    if Input.is_action_just_pressed("phone"):
        open_phone()
    elif Input.is_action_just_pressed("garage"):
        open_garage()
    elif Input.is_action_just_pressed("interact"):
        if active_car:
            exit_car()
        else:
            try_enter_car_or_interact()
    elif Input.is_action_just_pressed("close_panel"):
        panel.visible = false

    if wanted > 0 and police:
        police_timer += delta
        police.global_position = police.global_position.move_toward(player.global_position + Vector3(2,0,2), delta * (2.0 + wanted))
        if police_timer > 35:
            wanted = 0
            police_timer = 0
            update_hud()

func _walk_player(delta):
    var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.18)
    var dir := Vector3(move.x, 0, move.y)
    var speed := 9.0 if Input.is_action_pressed("sprint") else 5.0
    player.velocity.x = dir.x * speed
    player.velocity.z = dir.z * speed
    if dir.length() > 0.1:
        var target_angle := atan2(-dir.x, -dir.z)
        player.rotation.y = lerp_angle(player.rotation.y, target_angle, 10.0 * delta)
    if not player.is_on_floor():
        player.velocity.y -= 22.0 * delta
    else:
        player.velocity.y = 0
    player.move_and_slide()
    if player.global_position.y < -8.0:
        player.global_position = Vector3(0, 0.25, 0)
        player.velocity = Vector3.ZERO

func _drive_car(delta):
    if fuel <= 0.0:
        active_car.set_meta("speed", 0.0)
    var speed: float = active_car.get_meta("speed")
    var max_speed: float = active_car.get_meta("max_speed")
    if Input.is_action_pressed("accelerate") and fuel > 0:
        speed = move_toward(speed, max_speed, 9.0 * delta)
        fuel = maxf(0.0, fuel - 0.22 * delta)
    elif Input.is_action_pressed("brake"):
        speed = move_toward(speed, 0.0, 16.0 * delta)
    else:
        speed = move_toward(speed, 0.0, 3.0 * delta)
    var steering := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    if absf(speed) > 0.2:
        active_car.rotate_y(-steering * delta * 1.6 * signf(speed))
    var forward := -active_car.global_transform.basis.z
    active_car.velocity.x = forward.x * speed
    active_car.velocity.z = forward.z * speed
    active_car.velocity.y = -1.0
    active_car.move_and_slide()
    active_car.set_meta("speed", speed)
    player.global_position = active_car.global_position + Vector3(0,1.2,0)
    player.velocity = Vector3.ZERO
    update_hud()

func try_enter_car_or_interact():
    var nearest: CharacterBody3D = null
    var best := 3.8
    for car in cars:
        var d := player.global_position.distance_to(car.global_position)
        if d < best:
            best = d
            nearest = car
    if nearest:
        enter_car(nearest)
    else:
        interact()

func enter_car(car: CharacterBody3D):
    active_car = car
    player.visible = false
    player.set_physics_process(false)
    update_hud()
    panel.visible = true
    panel_text.text = "Ты сел в автомобиль: %s\n\nW / RB — газ\nS / LB — тормоз\nЛевый стик — поворот\nE / A — выйти" % car.name

func exit_car():
    if not active_car:
        return
    var exit_pos := active_car.global_position + active_car.global_transform.basis.x * 2.5 + Vector3(0,0.5,0)
    player.global_position = exit_pos
    player.visible = true
    player.set_physics_process(true)
    active_car.set_meta("speed", 0.0)
    active_car = null
    panel.visible = false
    update_hud()

func interact():
    var p := player.global_position
    if p.distance_to(Vector3(-30,0,25)) < 12:
        do_job()
    elif p.distance_to(Vector3(-30,0,-15)) < 12:
        shop()
    elif p.distance_to(Vector3(32,0,35)) < 13:
        hospital()
    elif p.distance_to(Vector3(18,0,25)) < 12:
        open_garage()
    elif p.distance_to(Vector3(-48,0,-20)) < 13:
        police_station()
    elif p.distance_to(Vector3(35,0,-20)) < 14:
        refuel()
    elif p.distance_to(Vector3(52,0,10)) < 14:
        buy_home()
    else:
        panel.visible = true
        panel_text.text = "РЯДОМ НЕТ ДОСТУПНЫХ ДЕЙСТВИЙ.\nПодойди ближе к зданию или машине."

func open_phone():
    panel.visible = true
    panel_text.text = "СМАРТФОН\n\nБаланс: $%d\nЗдоровье: %d%%\nБензин: %.0f%%\nМиссия: %s\n\nESC / B — закрыть" % [cash, health, fuel, mission_names[mission_stage] if mission_stage < mission_names.size() else "Выполнено"]

func open_garage():
    panel.visible = true
    var list := "ГАРАЖ\n\nТвои машины:\n"
    for car in cars:
        list += "• " + str(car.name) + (" (ты за рулём)" if car == active_car else "") + "\n"
    panel_text.text = list + "\nПодойди к машине и нажми E / A, чтобы сесть."

func complete_mission():
    if mission_stage < mission_names.size():
        cash += 1200
        panel_text.text += "\n\nМИССИЯ ВЫПОЛНЕНА! Награда: $1200"
        mission_stage += 1
        update_hud()
        save_game()

func do_job():
    cash += 1500 if not job_done else 500
    job_done = true
    panel.visible = true
    panel_text.text = "РАБОТА\n\nСмена завершена! Ты получил деньги."
    if mission_stage == 1:
        complete_mission()
    update_hud()
    save_game()

func shop():
    panel.visible = true
    if cash >= 100:
        cash -= 100
        health = mini(100, health + 25)
        panel_text.text = "МАГАЗИН\n\nТы купил еду за $100. Здоровье восстановлено."
        if mission_stage == 0:
            complete_mission()
    else:
        panel_text.text = "МАГАЗИН\n\nНедостаточно денег."
    update_hud()
    save_game()

func hospital():
    panel.visible = true
    if health < 100:
        health = 100
        cash = maxi(0, cash - 300)
        panel_text.text = "БОЛЬНИЦА\n\nЗдоровье восстановлено. Оплата: $300."
    else:
        panel_text.text = "БОЛЬНИЦА\n\nТы здоров."
    update_hud()
    save_game()

func police_station():
    wanted = 0
    police_timer = 0
    panel.visible = true
    panel_text.text = "ПОЛИЦЕЙСКИЙ УЧАСТОК\n\nУровень розыска сброшен."
    update_hud()
    save_game()

func refuel():
    panel.visible = true
    var missing := 100.0 - fuel
    var cost := int(ceil(missing * 12.0))
    if missing < 1:
        panel_text.text = "АЗС\n\nБак уже полный."
        return
    if cash >= cost:
        cash -= cost
        fuel = 100.0
        panel_text.text = "АЗС\n\nБак заправлен. Оплата: $%d." % cost
        if mission_stage == 2:
            complete_mission()
    else:
        panel_text.text = "АЗС\n\nНе хватает денег. Нужно $%d." % cost
    update_hud()
    save_game()

func buy_home():
    panel.visible = true
    var home_name := "Дом на холме"
    if owned_homes.has(home_name):
        panel_text.text = "Этот дом уже твой."
    elif cash >= 12000:
        cash -= 12000
        owned_homes.append(home_name)
        panel_text.text = "ПОКУПКА УСПЕШНА! Теперь у тебя есть дом на холме."
    else:
        panel_text.text = "Дом стоит $12000. Пока не хватает денег."
    update_hud()
    save_game()

func save_game():
    var data := {"cash":cash, "fuel":fuel, "health":health, "wanted":wanted, "owned_homes":owned_homes, "owned_cars":owned_cars, "selected_car":selected_car, "job_done":job_done, "mission_stage":mission_stage}
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data))

func load_game():
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if not f:
        return
    var data = JSON.parse_string(f.get_as_text())
    if typeof(data) == TYPE_DICTIONARY:
        cash = int(data.get("cash",cash))
        fuel = float(data.get("fuel",fuel))
        health = int(data.get("health",health))
        wanted = int(data.get("wanted",wanted))
        owned_homes = data.get("owned_homes",owned_homes)
        owned_cars = data.get("owned_cars",owned_cars)
        selected_car = str(data.get("selected_car",selected_car))
        job_done = bool(data.get("job_done",job_done))
        mission_stage = clampi(int(data.get("mission_stage",mission_stage)), 0, mission_names.size())
