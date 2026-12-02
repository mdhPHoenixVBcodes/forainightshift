extends Node3D
## Large procedural office floor plan. Primitive meshes and lights keep it Compatibility/WebGL friendly.

var _ceiling_lights: Array[OmniLight3D] = []
var _morning_light: DirectionalLight3D
var _morning_sun_disc: MeshInstance3D
var _morning_window_light: OmniLight3D
var _morning_progress: float = 0.0

func _ready() -> void:
    _build_office()

func _build_office() -> void:
    var floor_mat := _material(Color(0.24, 0.27, 0.29), 0.94)
    var carpet_mat := _material(Color(0.075, 0.105, 0.135), 0.98)
    var wall_mat := _material(Color(0.34, 0.37, 0.39), 0.92)
    var wall_light := _material(Color(0.50, 0.52, 0.50), 0.88)
    var trim_mat := _material(Color(0.12, 0.16, 0.19), 0.84)
    var desk_mat := _material(Color(0.32, 0.23, 0.16), 0.72)
    var desk_edge := _material(Color(0.12, 0.13, 0.14), 0.76)
    var chair_mat := _material(Color(0.11, 0.14, 0.17), 0.84)
    var screen_mat := _material(Color(0.025, 0.095, 0.12), 0.48, true)
    var glass_mat := _material(Color(0.48, 0.72, 0.82, 0.18), 0.12)
    var interior_glass_mat := _material(Color(0.16, 0.30, 0.36, 0.32), 0.22)
    var rack_mat := _material(Color(0.035, 0.047, 0.060), 0.90)
    var plant_mat := _material(Color(0.10, 0.27, 0.17), 0.94)
    var ceramic_mat := _material(Color(0.62, 0.65, 0.62), 0.82)
    var light_strip := _material(Color(0.38, 0.77, 0.92), 0.35, true)

    # 54 x 56 metre floor plate with a long central circulation spine.
    _add_box("OfficeFloor", Vector3(54.0, 0.38, 56.0), Vector3(0, -0.19, 0), floor_mat, true)
    _add_box("Ceiling", Vector3(54.0, 0.28, 56.0), Vector3(0, 4.55, 0), wall_mat, false)
    _add_box("MainHallCarpet", Vector3(7.5, 0.025, 54.0), Vector3(0, 0.015, 0), carpet_mat, false)
    _add_box("MainHallRunner", Vector3(0.10, 0.035, 52.0), Vector3(0, 0.035, 0), light_strip, false)

    # Full-height glass curtain walls let the sunrise wash through the office.
    # Transparent StaticBodies still provide a physical boundary for the player.
    _add_box("WestGlassCurtainWall", Vector3(0.16, 4.35, 56.0), Vector3(-27.0, 2.05, 0), glass_mat, true)
    _add_box("EastGlassCurtainWall", Vector3(0.16, 4.35, 56.0), Vector3(27.0, 2.05, 0), glass_mat, true)
    _add_box("NorthOuterWall", Vector3(54.0, 4.35, 0.38), Vector3(0, 2.05, -28.0), wall_mat, true)
    _add_box("SouthOuterWallLeft", Vector3(23.0, 4.35, 0.38), Vector3(-15.5, 2.05, 28.0), wall_mat, true)
    _add_box("SouthOuterWallRight", Vector3(23.0, 4.35, 0.38), Vector3(15.5, 2.05, 28.0), wall_mat, true)
    # Slim mullions make the glass read as architectural glazing rather than an invisible wall.
    for z in [-25.0, -18.0, -11.0, -4.0, 3.0, 10.0, 17.0, 24.0]:
        _add_box("WestGlassMullion", Vector3(0.22, 4.25, 0.16), Vector3(-26.90, 2.05, z), trim_mat, false)
        _add_box("EastGlassMullion", Vector3(0.22, 4.25, 0.16), Vector3(26.90, 2.05, z), trim_mat, false)
    for side_x in [-26.90, 26.90]:
        _add_box("GlassWindowRail", Vector3(0.22, 0.14, 56.0), Vector3(side_x, 1.0, 0.0), wall_light, false)
        _add_box("GlassWindowRail", Vector3(0.22, 0.14, 56.0), Vector3(side_x, 3.85, 0.0), wall_light, false)

    # Main hall separates the four wings, with broad door openings to each zone.
    # West-side room doors are at the cubicle and breakroom entries.
    var west_x := -3.9
    _add_box("WestWingWallA", Vector3(0.24, 4.2, 11.5), Vector3(west_x, 2.0, -22.25), trim_mat, true)
    _add_box("WestWingWallB", Vector3(0.24, 4.2, 9.5), Vector3(west_x, 2.0, -8.75), trim_mat, true)
    _add_box("WestWingWallC", Vector3(0.24, 4.2, 12.0), Vector3(west_x, 2.0, 5.0), trim_mat, true)
    _add_box("WestWingWallD", Vector3(0.24, 4.2, 14.0), Vector3(west_x, 2.0, 21.0), trim_mat, true)

    # East wall includes a deliberate three-metre opening at z=-8.5 for the bypass door.
    var east_x := 3.9
    _add_box("EastWingWallA_North", Vector3(0.24, 4.2, 6.7), Vector3(east_x, 2.0, -24.65), trim_mat, true)
    _add_box("EastWingWallA_Mid", Vector3(0.24, 4.2, 1.5), Vector3(east_x, 2.0, -17.25), trim_mat, true)
    _add_box("EastWingWallB", Vector3(0.24, 4.2, 3.5), Vector3(east_x, 2.0, -11.75), trim_mat, true)
    _add_box("EastWingWallC", Vector3(0.24, 4.2, 3.0), Vector3(east_x, 2.0, -5.5), trim_mat, true)
    _add_box("EastWingWallD", Vector3(0.24, 4.2, 12.0), Vector3(east_x, 2.0, 5.0), trim_mat, true)
    # A broad opening here connects the main hall to the dedicated security room.
    _add_box("EastWingWallE_North", Vector3(0.24, 4.2, 5.7), Vector3(east_x, 2.0, 16.85), trim_mat, true)
    _add_box("EastWingWallE_South", Vector3(0.24, 4.2, 5.0), Vector3(east_x, 2.0, 25.5), trim_mat, true)

    # Dividing walls create four readable rooms without turning the floor into a maze.
    _add_box("WestRoomDividerA", Vector3(10.0, 3.9, 0.24), Vector3(-22.0, 1.9, 0.5), trim_mat, true)
    _add_box("WestRoomDividerB", Vector3(8.0, 3.9, 0.24), Vector3(-8.0, 1.9, 0.5), trim_mat, true)
    _add_box("EastRoomDividerA", Vector3(8.0, 3.9, 0.24), Vector3(8.0, 1.9, 0.5), trim_mat, true)
    _add_box("EastRoomDividerB", Vector3(10.0, 3.9, 0.24), Vector3(22.0, 1.9, 0.5), trim_mat, true)

    # Glass office fronts and meeting-room dividers.
    _add_box("CubicleGlassPanel", Vector3(0.10, 2.4, 8.0), Vector3(-4.12, 1.45, -20.0), interior_glass_mat, false)
    _add_box("BreakroomGlassPanel", Vector3(0.10, 2.4, 7.5), Vector3(-4.12, 1.45, 18.0), interior_glass_mat, false)
    _add_box("ExecutiveGlassPanel", Vector3(0.10, 2.4, 7.5), Vector3(4.12, 1.45, 18.0), interior_glass_mat, false)

    # Dedicated side bypass lane on the east side of the main corridor.
    # Its south door opens during a blocked hourly patrol; the north end rejoins the hall.
    _add_box("BypassWestWallNorth", Vector3(0.18, 3.8, 6.7), Vector3(4.12, 1.85, -24.65), trim_mat, true)
    _add_box("BypassWestWallMiddle", Vector3(0.18, 3.8, 8.0), Vector3(4.12, 1.85, -14.0), trim_mat, true)
    _add_box("BypassWestWallSouth", Vector3(0.18, 3.8, 3.0), Vector3(4.12, 1.85, -5.5), trim_mat, true)
    _add_box("BypassEastWallNorth", Vector3(0.18, 3.8, 4.2), Vector3(7.85, 1.85, -19.7), trim_mat, true)
    _add_box("BypassEastWallSouth", Vector3(0.18, 3.8, 6.0), Vector3(7.85, 1.85, -11.0), trim_mat, true)
    _add_box("BypassCeiling", Vector3(3.8, 0.16, 13.5), Vector3(6.0, 3.78, -15.0), wall_mat, false)
    _add_box("BypassFloor", Vector3(3.8, 0.07, 13.5), Vector3(6.0, 0.01, -15.0), carpet_mat, false)
    _add_box("BypassGuideStrip", Vector3(0.10, 0.045, 12.6), Vector3(6.0, 0.06, -15.0), light_strip, false)

    # Open-plan cubicle farm: three desk banks with repeated individual workstations.
    for row in range(3):
        for column in range(3):
            var workstation := Vector3(-21.0 + float(column) * 7.0, 0.0, -23.0 + float(row) * 7.0)
            _build_workstation(workstation, desk_mat, desk_edge, chair_mat, screen_mat, trim_mat)
    # Low divider runs make the room read as a real cubicle floor.
    for z in [-19.5, -12.5, -5.5]:
        _add_box("CubicleDividerWest", Vector3(18.0, 1.18, 0.10), Vector3(-15.0, 1.1, z), trim_mat, false)
    for x in [-24.0, -17.0, -10.0]:
        _add_box("CubicleDividerNorthSouth", Vector3(0.10, 1.18, 17.0), Vector3(x, 1.1, -14.5), trim_mat, false)

    # Server room: two aisles of tall racks, each with repeated status indicators.
    for rack_row in range(3):
        for rack_col in range(3):
            var rack_x := 12.0 + float(rack_col) * 6.0
            var rack_z := -23.0 + float(rack_row) * 7.5
            _add_box("ServerRack_%d_%d" % [rack_row, rack_col], Vector3(1.35, 2.95, 1.65), Vector3(rack_x, 1.48, rack_z), rack_mat, true)
            _add_box("ServerRackDoor_%d_%d" % [rack_row, rack_col], Vector3(1.15, 2.65, 0.035), Vector3(rack_x, 1.5, rack_z + 0.84), desk_edge, false)
            for led_row in range(6):
                _add_box("RackLED_%d_%d_%d" % [rack_row, rack_col, led_row], Vector3(0.10, 0.035, 0.025), Vector3(rack_x - 0.40, 0.42 + float(led_row) * 0.40, rack_z + 0.87), screen_mat, false)

    # Breakroom: kitchen run, fridge, vending machine, dining tables and chairs.
    _add_box("BreakroomCounter", Vector3(12.5, 0.95, 0.72), Vector3(-17.0, 0.48, 5.4), desk_mat, true)
    _add_box("CounterWorktop", Vector3(12.7, 0.10, 0.80), Vector3(-17.0, 1.0, 5.4), ceramic_mat, false)
    _add_box("BreakroomFridge", Vector3(1.35, 2.3, 1.0), Vector3(-24.0, 1.15, 8.0), ceramic_mat, true)
    _add_box("VendingMachine", Vector3(1.4, 2.25, 0.75), Vector3(-6.0, 1.12, 8.0), trim_mat, true)
    _add_box("VendingScreen", Vector3(0.9, 1.2, 0.04), Vector3(-6.0, 1.42, 8.40), screen_mat, false)
    for table_index in range(2):
        var table_z := 13.0 + float(table_index) * 9.0
        _add_box("BreakroomTable_%d" % table_index, Vector3(4.0, 0.14, 1.65), Vector3(-16.0, 0.82, table_z), desk_mat, true)
        for chair_x in [-18.5, -13.5]:
            for chair_z in [table_z - 1.35, table_z + 1.35]:
                _add_chair(Vector3(chair_x, 0.0, chair_z), chair_mat, trim_mat)
    _add_box("BreakroomSofa", Vector3(3.2, 0.65, 0.95), Vector3(-7.6, 0.38, 19.0), chair_mat, true)
    _add_box("BreakroomSofaBack", Vector3(3.2, 0.85, 0.20), Vector3(-7.6, 0.90, 18.6), chair_mat, false)

    # Executive/meeting wing: long boardroom table, 10 seats, display and side credenza.
    _add_box("BoardroomTable", Vector3(8.0, 0.16, 2.2), Vector3(16.0, 0.86, 13.0), desk_mat, true)
    for seat_x in [12.0, 14.7, 17.3, 20.0]:
        _add_chair(Vector3(seat_x, 0.0, 10.8), chair_mat, trim_mat)
        _add_chair(Vector3(seat_x, 0.0, 15.2), chair_mat, trim_mat)
    _add_chair(Vector3(11.0, 0.0, 13.0), chair_mat, trim_mat)
    _add_chair(Vector3(21.0, 0.0, 13.0), chair_mat, trim_mat)
    _add_box("ExecutiveCredenza", Vector3(7.0, 0.92, 0.78), Vector3(21.0, 0.46, 22.0), desk_mat, true)
    _add_box("BoardroomDisplay", Vector3(4.2, 1.8, 0.12), Vector3(16.0, 2.2, 2.6), trim_mat, false)
    _add_box("BoardroomDisplayScreen", Vector3(3.9, 1.5, 0.035), Vector3(16.0, 2.2, 2.51), screen_mat, false)
    # Two private executive desks along the east wall.
    for office_index in range(2):
        var office_z := 5.5 + float(office_index) * 13.0
        _add_box("ExecutiveDesk_%d" % office_index, Vector3(2.7, 0.14, 1.25), Vector3(23.0, 0.85, office_z), desk_mat, true)
        _add_box("ExecutiveMonitor_%d" % office_index, Vector3(0.95, 0.62, 0.08), Vector3(23.0, 1.25, office_z - 0.38), screen_mat, false)
        _add_chair(Vector3(23.0, 0.0, office_z + 1.25), chair_mat, trim_mat)

    # Reception lobby remains public; security operations move behind a proper door.
    _add_box("ReceptionCounter", Vector3(5.0, 1.05, 1.0), Vector3(0.0, 0.53, 25.2), desk_mat, true)
    _add_box("ReceptionTop", Vector3(5.15, 0.12, 1.1), Vector3(0.0, 1.10, 25.2), ceramic_mat, false)
    # The front entrance is a real physical boundary. The two glazed sliding leaves
    # close the gap in the south exterior wall, preventing the player from walking
    # out of the floor plate and falling into empty space.
    _add_box("EntryGlassFixedLeft", Vector3(2.65, 4.15, 0.12), Vector3(-2.675, 2.075, 27.20), glass_mat, true)
    _add_box("EntryGlassSlidingLeft", Vector3(1.40, 4.15, 0.12), Vector3(-0.675, 2.075, 27.20), glass_mat, true)
    _add_box("EntryGlassSlidingRight", Vector3(1.40, 4.15, 0.12), Vector3(0.675, 2.075, 27.20), glass_mat, true)
    _add_box("EntryGlassFixedRight", Vector3(2.65, 4.15, 0.12), Vector3(2.675, 2.075, 27.20), glass_mat, true)
    _add_box("EntryDoorHeader", Vector3(8.0, 0.22, 0.32), Vector3(0.0, 4.22, 27.20), trim_mat, true)
    _add_box("EntryDoorHandleLeft", Vector3(0.035, 0.48, 0.08), Vector3(-0.12, 1.35, 27.10), light_strip, false)
    _add_box("EntryDoorHandleRight", Vector3(0.035, 0.48, 0.08), Vector3(0.12, 1.35, 27.10), light_strip, false)
    _add_label("MAIN ENTRANCE  /  GLASS SECURITY DOORS", Vector3(0.0, 3.45, 26.2))

    # Enclosed Security Control Room on the southeast side of the central hall.
    _add_box("SecurityRoomCarpet", Vector3(10.4, 0.035, 11.2), Vector3(10.2, 0.02, 22.1), carpet_mat, false)
    _add_box("SecurityRoomNorthWall", Vector3(10.8, 4.0, 0.22), Vector3(10.2, 1.95, 16.55), trim_mat, true)
    _add_box("SecurityRoomEastWall", Vector3(0.22, 4.0, 11.4), Vector3(15.55, 1.95, 22.2), trim_mat, true)
    _add_box("SecurityRoomSouthWall", Vector3(10.8, 4.0, 0.22), Vector3(10.2, 1.95, 27.85), trim_mat, true)
    # West wall has a 3.4 m open doorway; the player starts inside and exits to patrol.
    _add_box("SecurityRoomWestWallNorth", Vector3(0.22, 4.0, 3.7), Vector3(4.95, 1.95, 18.4), trim_mat, true)
    _add_box("SecurityRoomWestWallSouth", Vector3(0.22, 4.0, 4.2), Vector3(4.95, 1.95, 25.0), trim_mat, true)
    _add_box("SecurityRoomGlassPartition", Vector3(0.08, 2.55, 4.5), Vector3(15.40, 1.55, 20.0), interior_glass_mat, false)
    _add_box("SecurityDeskShell", Vector3(4.6, 0.16, 1.55), Vector3(10.2, 0.88, 20.4), desk_edge, true)
    for leg_x in [8.15, 12.25]:
        for leg_z in [19.85, 20.95]:
            _add_box("SecurityDeskLeg", Vector3(0.15, 0.88, 0.15), Vector3(leg_x, 0.44, leg_z), trim_mat, true)
    _add_box("SecurityRoomNoticeBoard", Vector3(2.9, 1.35, 0.10), Vector3(10.2, 2.55, 16.72), desk_edge, false)
    for bench_x in [-8.0, 8.0]:
        _add_box("LobbyBenchSeat", Vector3(3.8, 0.18, 0.72), Vector3(bench_x, 0.52, 24.0), chair_mat, true)
        _add_box("LobbyBenchBack", Vector3(3.8, 0.80, 0.16), Vector3(bench_x, 0.98, 24.28), chair_mat, false)

    # Architectural details: columns, planters, ceiling panels, signs and glass windows.
    for x in [-23.5, 23.5]:
        for z in [-23.5, -5.0, 14.0, 24.0]:
            _add_box("StructuralColumn", Vector3(0.65, 4.0, 0.65), Vector3(x, 2.0, z), wall_light, true)
    for plant_position in [Vector3(-24.0, 0.0, -3.0), Vector3(-5.6, 0.0, -25.0), Vector3(24.0, 0.0, 1.8), Vector3(18.0, 0.0, 25.0), Vector3(-24.0, 0.0, 24.0)]:
        _add_plant(plant_position, trim_mat, plant_mat)

    # Visible morning sun disc is created outside the east glazing and revealed at 06:00.
    _morning_sun_disc = MeshInstance3D.new()
    _morning_sun_disc.name = "MorningSunDisc"
    var sun_sphere := SphereMesh.new()
    sun_sphere.radius = 2.2
    sun_sphere.height = 4.4
    sun_sphere.radial_segments = 20
    sun_sphere.rings = 10
    _morning_sun_disc.mesh = sun_sphere
    _morning_sun_disc.position = Vector3(38.0, 2.55, 20.0)
    var sun_material := StandardMaterial3D.new()
    sun_material.albedo_color = Color(1.0, 0.76, 0.43, 1.0)
    sun_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    sun_material.emission_enabled = true
    sun_material.emission = Color(1.0, 0.58, 0.25, 1.0)
    sun_material.emission_energy_multiplier = 2.2
    _morning_sun_disc.material_override = sun_material
    _morning_sun_disc.visible = false
    add_child(_morning_sun_disc)

    _morning_window_light = OmniLight3D.new()
    _morning_window_light.name = "MovingSunWindowWash"
    _morning_window_light.light_color = Color(1.0, 0.72, 0.48)
    _morning_window_light.light_energy = 1.15
    _morning_window_light.omni_range = 15.0
    _morning_window_light.shadow_enabled = false
    _morning_window_light.visible = false
    add_child(_morning_window_light)

    # Invisible catch floor sits just below the designed floor plate. It is a final
    # safety net for any future room/layout edits that accidentally leave a collision gap.
    var safety_body := StaticBody3D.new()
    safety_body.name = "WorldSafetyFloor"
    safety_body.position = Vector3(0.0, -0.28, 0.0)
    safety_body.collision_layer = 1
    safety_body.collision_mask = 1
    add_child(safety_body)
    var safety_collision := CollisionShape3D.new()
    var safety_shape := BoxShape3D.new()
    safety_shape.size = Vector3(180.0, 0.16, 180.0)
    safety_collision.shape = safety_shape
    safety_body.add_child(safety_collision)

    # Large readable signs over the four zones and at the patrol destination.
    _add_label("CUBICLE FARM  /  OPEN OFFICE", Vector3(-16.0, 3.15, -2.1))
    _add_label("SERVER ROOM  /  RESTRICTED", Vector3(16.0, 3.15, -2.1))
    _add_label("BREAKROOM  /  STAFF ONLY", Vector3(-16.0, 3.1, 3.2))
    _add_label("EXECUTIVE SUITE  /  BOARDROOM", Vector3(16.0, 3.1, 3.2))
    _add_label("SECURITY CONTROL ROOM  •  AUTHORIZED STAFF", Vector3(10.2, 3.45, 17.0))
    _add_label("EXIT TO MAIN OFFICE  /  PATROL", Vector3(5.85, 2.95, 21.55))
    _add_label("DUAL CCTV SECURITY CONSOLE", Vector3(10.2, 2.55, 19.45))
    _add_label("NORTH ACCESS  /  KEYCARD SCAN", Vector3(0.0, 3.0, -25.9))
    _add_label("SIDE BYPASS  /  RIGHT CLICK TO OPEN", Vector3(6.0, 2.9, -8.9))
    _add_label("REJOIN MAIN HALL", Vector3(6.0, 2.9, -19.3))

    # Cool fluorescent light grid. All lights have shadows disabled for Web performance.
    for x in [-18.0, 0.0, 18.0]:
        for z in [-20.0, 0.0, 20.0]:
            var light_color := Color(0.72, 0.84, 1.0)
            var energy := 0.58
            if absf(x) < 1.0:
                energy = 0.82
            _add_light(Vector3(x, 3.85, z), energy, light_color, 9.0)

func _build_workstation(position: Vector3, desk_material: Material, desk_edge: Material, chair_material: Material, screen_material: Material, partition_material: Material) -> void:
    _add_box("WorkstationDesk", Vector3(2.1, 0.14, 1.0), position + Vector3(0, 0.82, 0), desk_material, true)
    _add_box("WorkstationEdge", Vector3(2.12, 0.08, 0.08), position + Vector3(0, 0.77, -0.48), desk_edge, false)
    _add_box("MonitorStand", Vector3(0.12, 0.42, 0.12), position + Vector3(0, 1.08, -0.24), desk_edge, false)
    _add_box("WorkstationMonitor", Vector3(0.92, 0.60, 0.08), position + Vector3(0, 1.42, -0.25), screen_material, false)
    _add_box("Keyboard", Vector3(0.75, 0.035, 0.24), position + Vector3(0, 0.92, 0.18), desk_edge, false)
    _add_chair(position + Vector3(0, 0, 1.08), chair_material, partition_material)

func _add_chair(position: Vector3, seat_material: Material, frame_material: Material) -> void:
    _add_box("OfficeChairSeat", Vector3(0.72, 0.16, 0.66), position + Vector3(0, 0.55, 0), seat_material, true)
    _add_box("OfficeChairBack", Vector3(0.72, 0.80, 0.15), position + Vector3(0, 1.0, -0.27), seat_material, false)
    _add_box("OfficeChairStem", Vector3(0.12, 0.48, 0.12), position + Vector3(0, 0.28, 0), frame_material, false)
    for leg_x in [-0.26, 0.26]:
        for leg_z in [-0.23, 0.23]:
            _add_box("OfficeChairLeg", Vector3(0.09, 0.08, 0.09), position + Vector3(leg_x, 0.06, leg_z), frame_material, false)

func _add_plant(position: Vector3, pot_material: Material, leaf_material: Material) -> void:
    _add_box("PlanterPot", Vector3(0.72, 0.62, 0.72), position + Vector3(0, 0.31, 0), pot_material, true)
    var leaf := MeshInstance3D.new()
    leaf.name = "PlanterLeaves"
    var sphere := SphereMesh.new()
    sphere.radius = 0.58
    sphere.height = 1.2
    leaf.mesh = sphere
    leaf.position = position + Vector3(0, 1.05, 0)
    leaf.material_override = leaf_material
    add_child(leaf)

func _add_box(node_name: String, size: Vector3, position: Vector3, material: Material, solid: bool) -> void:
    var container: Node3D
    if solid:
        var body := StaticBody3D.new()
        body.name = node_name
        body.position = position
        body.collision_layer = 1
        body.collision_mask = 1
        container = body
        add_child(body)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        body.add_child(collision)
    else:
        var holder := Node3D.new()
        holder.name = node_name
        holder.position = position
        container = holder
        add_child(holder)

    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.material_override = material
    container.add_child(mesh_instance)

func _add_label(text_value: String, position: Vector3) -> void:
    var label := Label3D.new()
    label.text = text_value
    label.position = position
    label.font_size = 24
    label.pixel_size = 0.0055
    label.modulate = Color(0.72, 0.88, 0.96, 1.0)
    label.outline_size = 5
    label.outline_modulate = Color(0.015, 0.025, 0.035, 1.0)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(label)

func _add_light(position: Vector3, energy: float, color: Color, light_range: float) -> void:
    var light := OmniLight3D.new()
    light.position = position
    light.light_energy = energy
    light.light_color = color
    light.omni_range = light_range
    light.shadow_enabled = false
    add_child(light)
    _ceiling_lights.append(light)

func _material(color: Color, roughness: float, emissive: bool = false) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    if color.a < 0.999:
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    if emissive:
        material.emission_enabled = true
        material.emission = Color(color.r, color.g, color.b, 1.0)
        material.emission_energy_multiplier = 0.35
    return material

func set_morning(enabled: bool) -> void:
    for light in _ceiling_lights:
        if enabled:
            light.light_energy = 0.58
            light.light_color = Color(1.0, 0.84, 0.68)
        else:
            light.light_energy = 0.58
            light.light_color = Color(0.72, 0.84, 1.0)

    if enabled:
        if _morning_light == null:
            _morning_light = DirectionalLight3D.new()
            _morning_light.name = "MorningSunlight"
            add_child(_morning_light)
        _morning_light.light_color = Color(1.0, 0.67, 0.43)
        _morning_light.light_energy = 0.0
        _morning_light.shadow_enabled = true
        _morning_light.directional_shadow_max_distance = 42.0
        _morning_light.shadow_bias = 0.08
        if is_instance_valid(_morning_sun_disc):
            _morning_sun_disc.visible = true
        if is_instance_valid(_morning_window_light):
            _morning_window_light.visible = true
        set_morning_progress(_morning_progress)
    else:
        if _morning_light != null:
            _morning_light.queue_free()
            _morning_light = null
        if is_instance_valid(_morning_sun_disc):
            _morning_sun_disc.visible = false
        if is_instance_valid(_morning_window_light):
            _morning_window_light.visible = false

func set_morning_progress(progress: float) -> void:
    # A visible sunrise begins around 05:30. It rises above the horizon with only
    # slight east-to-west drift, rather than sliding sideways across the windows.
    _morning_progress = clampf(progress, 0.0, 1.0)
    if not is_instance_valid(_morning_sun_disc):
        return

    # Keep the sun in the same window bank and move it upward through the sky.
    var arc := sin(_morning_progress * PI * 0.5)
    var eased_daylight := smoothstep(0.0, 1.0, _morning_progress)
    for ceiling_light in _ceiling_lights:
        ceiling_light.light_energy = lerpf(0.58, 0.22, eased_daylight)
        ceiling_light.light_color = Color(0.72, 0.84, 1.0).lerp(Color(1.0, 0.84, 0.68), eased_daylight)
    var sun_position := Vector3(
        lerpf(38.0, 36.8, _morning_progress),
        lerpf(1.75, 8.5, arc),
        lerpf(17.0, 15.8, _morning_progress)
    )
    _morning_sun_disc.position = sun_position
    if is_instance_valid(_morning_window_light):
        _morning_window_light.position = Vector3(24.0, lerpf(2.5, 5.5, arc), lerpf(14.0, 8.0, _morning_progress))
        _morning_window_light.light_energy = lerpf(0.02, 0.95, _morning_progress)

    if is_instance_valid(_morning_light):
        _morning_light.position = sun_position
        _morning_light.look_at(Vector3(0.0, 1.2, 0.0), Vector3.UP)
        var eased := smoothstep(0.0, 1.0, _morning_progress)
        _morning_light.light_energy = lerpf(0.04, 1.35, eased)
        _morning_light.light_color = Color(1.0, lerpf(0.55, 0.86, eased), lerpf(0.34, 0.68, eased))
