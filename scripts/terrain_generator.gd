extends Node3D
## First milestone: a large, natural, terrain-only world.
## No buildings, castles, soldiers, props, or gameplay systems yet.

const WORLD_SIZE: float = 4096.0
const GRID_CELLS: int = 256
const HALF_WORLD: float = WORLD_SIZE * 0.5

var height_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var ridge_noise := FastNoiseLite.new()

func _ready() -> void:
    _configure_noise()
    _create_environment()
    _create_terrain()
    _create_camera()
    _create_sun()

func _configure_noise() -> void:
    height_noise.seed = 38127
    height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    height_noise.frequency = 0.00075
    height_noise.fractal_octaves = 5
    height_noise.fractal_gain = 0.48

    detail_noise.seed = 8129
    detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    detail_noise.frequency = 0.004
    detail_noise.fractal_octaves = 3
    detail_noise.fractal_gain = 0.42

    ridge_noise.seed = 9941
    ridge_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
    ridge_noise.frequency = 0.0011
    ridge_noise.fractal_octaves = 3

func _terrain_height(x: float, z: float) -> float:
    var broad := height_noise.get_noise_2d(x, z)
    var detail := detail_noise.get_noise_2d(x, z)
    var ridges := 1.0 - absf(ridge_noise.get_noise_2d(x, z))
    var mountain_mask := clampf((broad + 0.12) * 1.8, 0.0, 1.0)
    var hills := broad * 105.0 + detail * 20.0
    var mountains := pow(ridges, 2.2) * mountain_mask * 390.0
    return hills + mountains - 28.0

func _terrain_color(height: float, slope: float) -> Color:
    if height > 330.0:
        return Color(0.78, 0.80, 0.78)
    if height > 205.0:
        return Color(0.43, 0.44, 0.39)
    if slope > 0.62:
        return Color(0.39, 0.38, 0.31)
    if height < -12.0:
        return Color(0.48, 0.53, 0.36)
    return Color(0.34, 0.48, 0.29)

func _create_terrain() -> void:
    var vertices := PackedVector3Array()
    var colors := PackedColorArray()
    var indices := PackedInt32Array()
    var step_size := WORLD_SIZE / float(GRID_CELLS)

    for z_index in range(GRID_CELLS + 1):
        for x_index in range(GRID_CELLS + 1):
            var x := -HALF_WORLD + float(x_index) * step_size
            var z := -HALF_WORLD + float(z_index) * step_size
            var y := _terrain_height(x, z)
            vertices.append(Vector3(x, y, z))

            var left := _terrain_height(x - step_size, z)
            var right := _terrain_height(x + step_size, z)
            var back := _terrain_height(x, z - step_size)
            var front := _terrain_height(x, z + step_size)
            var slope := absf(right - left) + absf(front - back)
            colors.append(_terrain_color(y, slope / maxf(step_size, 0.001)))

    for z_index in range(GRID_CELLS):
        for x_index in range(GRID_CELLS):
            var a := z_index * (GRID_CELLS + 1) + x_index
            var b := a + 1
            var c := a + GRID_CELLS + 1
            var d := c + 1
            indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = indices

    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 1.0
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    mesh.surface_set_material(0, material)

    var terrain := MeshInstance3D.new()
    terrain.name = "NaturalTerrain"
    terrain.mesh = mesh
    add_child(terrain)

func _create_environment() -> void:
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_energy = 0.65
    world.environment = environment
    add_child(world)

func _create_camera() -> void:
    var camera := Camera3D.new()
    camera.name = "WorldCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 5000.0
    camera.position = Vector3(0.0, 4300.0, 4300.0)
    camera.far = 12000.0
    add_child(camera)
    camera.look_at(Vector3.ZERO, Vector3.UP)
    camera.current = true

func _create_sun() -> void:
    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)
