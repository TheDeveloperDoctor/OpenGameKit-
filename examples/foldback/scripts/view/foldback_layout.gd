class_name FoldbackLayout
extends RefCounted
## Geometry and palette shared by every FOLDBACK view. World origin is the
## fold axis (track centre); row r sits at y = -r * ROW_HEIGHT.

const LANE_WIDTH := 150.0
const ROW_HEIGHT := 120.0
const TRACK_HALF_WIDTH := LANE_WIDTH * FoldbackPanel.LANES * 0.5
## Player sits this far below the screen centre (fraction of visible height).
const PLAYER_SCREEN_OFFSET := 0.25

const COLOR_PANEL_A := Color(0.10, 0.10, 0.16)
const COLOR_PANEL_B := Color(0.12, 0.12, 0.19)
const COLOR_ACTIVE := Color(0.23, 0.82, 1.0)
const COLOR_HAZARD := Color(1.0, 0.23, 0.36)
const COLOR_GEM := Color(1.0, 0.82, 0.25)
const COLOR_ARROW := Color(0.23, 0.82, 1.0)
const COLOR_SHIELD := Color(0.49, 1.0, 0.42)
const COLOR_PLAYER := Color(1.0, 1.0, 1.0)
const COLOR_RAIL := Color(0.23, 0.82, 1.0, 0.35)
const COLOR_GRID := Color(1.0, 1.0, 1.0, 0.04)


static func lane_x(lane: float) -> float:
	return (lane - (FoldbackPanel.LANES - 1) * 0.5) * LANE_WIDTH


static func row_y(row: float) -> float:
	return -row * ROW_HEIGHT


static func cell_position(lane: float, row: float) -> Vector2:
	return Vector2(lane_x(lane), row_y(row))
