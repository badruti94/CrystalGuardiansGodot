extends Node
## Grid Manager - Singleton (Autoload)
## Manages the game grid (5 lanes x 9 columns)

@export var rows := 5  # lanes
@export var columns := 9
@export var tile_size := 1.0
@export var grid_origin := Vector3.ZERO

enum TileState { EMPTY, OCCUPIED, BLOCKED, WATER }

class GridTile:
	var row: int
	var column: int
	var world_position: Vector3
	var state: TileState
	var occupying_gem: Node3D
	var visual_object: Node3D
	
	func _init(r: int, c: int, world_pos: Vector3) -> void:
		row = r
		column = c
		world_position = world_pos
		state = TileState.EMPTY
		occupying_gem = null
		visual_object = null

var tiles: Array[Array] = []
var tile_map: Dictionary = {}

# Signals
signal tile_highlighted(row: int, col: int, valid: bool)
signal gem_placed(row: int, col: int, gem: Node3D)
signal gem_removed(row: int, col: int)

func _ready() -> void:
	initialize_grid()

func initialize_grid() -> void:
	tiles.clear()
	tile_map.clear()
	
	for row in range(rows):
		var row_array: Array[GridTile] = []
		for col in range(columns):
			var world_pos := grid_to_world_position(row, col)
			var tile := GridTile.new(row, col, world_pos)
			row_array.append(tile)
			tile_map[Vector2i(row, col)] = tile
			
			# Create visual tile (optional)
			# TODO: Spawn tile mesh instance here
		tiles.append(row_array)
	
	print("Grid initialized: %dx%d" % [rows, columns])

func grid_to_world_position(row: int, col: int) -> Vector3:
	return grid_origin + Vector3(col * tile_size, 0, row * tile_size)

func world_to_grid_position(world_pos: Vector3) -> Vector2i:
	var local_pos := world_pos - grid_origin
	var col := roundi(local_pos.x / tile_size)
	var row := roundi(local_pos.z / tile_size)
	return Vector2i(row, col)

func is_valid_position(row: int, col: int) -> bool:
	return row >= 0 and row < rows and col >= 0 and col < columns

func can_place_gem(row: int, col: int) -> bool:
	if not is_valid_position(row, col):
		return false
	
	var tile: GridTile = tiles[row][col]
	return tile.state == TileState.EMPTY or tile.state == TileState.OCCUPIED  # Occupied allows fusion

func place_gem(row: int, col: int, gem: Node3D) -> bool:
	if not can_place_gem(row, col):
		return false
	
	var tile: GridTile = tiles[row][col]
	
	# Check if fusion scenario
	if tile.occupying_gem != null:
		# Fusion logic handled by FusionController
		return false
	
	tile.occupying_gem = gem
	tile.state = TileState.OCCUPIED
	gem.global_position = tile.world_position
	gem_placed.emit(row, col, gem)
	
	return true

func remove_gem(row: int, col: int) -> void:
	if not is_valid_position(row, col):
		return
	
	var tile: GridTile = tiles[row][col]
	tile.occupying_gem = null
	tile.state = TileState.EMPTY
	gem_removed.emit(row, col)

func get_tile(row: int, col: int) -> GridTile:
	if not is_valid_position(row, col):
		return null
	return tiles[row][col]

func get_lane(row: int) -> Array[GridTile]:
	var lane: Array[GridTile] = []
	if row < 0 or row >= rows:
		return lane
	
	for col in range(columns):
		lane.append(tiles[row][col])
	return lane

func get_tiles_in_radius(center_row: int, center_col: int, radius: float) -> Array[GridTile]:
	var result: Array[GridTile] = []
	
	for row in range(rows):
		for col in range(columns):
			var distance := Vector2(center_row, center_col).distance_to(Vector2(row, col))
			if distance <= radius:
				result.append(tiles[row][col])
	
	return result

func highlight_tile(row: int, col: int, valid: bool) -> void:
	if not is_valid_position(row, col):
		return
	tile_highlighted.emit(row, col, valid)

func clear_highlights() -> void:
	# Emit signal to clear all highlights
	pass
