## Interface for various path finding algorithms.
##
## 
@abstract
extends Resource
class_name AFlightPathFinder

static var _did_warn_closest_faces_unimplemented: bool = false

## Return a path of [SVOLink]s connecting [param from] and [param to] through [param svo].[br]
##
## If no path is found, an empty array is returned.[br]
##
## [b]NOTE:[/b] This method [b]MUST[/b] be overridden[br]
func find_path(from: int, to: int, svo: SVO) -> PackedInt64Array:
	return _find_path(from, to, svo)


## Calculate the cost to travel from [param start] to [param destination].[br]
## [param start], [param destination] are [SVOLink]s[br]
func compute_cost(start: int, destination: int, svo: SVO) -> float:
	return _compute_cost(start, destination, svo)


func estimate_cost(start: int, destination: int, svo: SVO) -> float:
	return _estimate_cost(start, destination, svo)

func _find_path(_from: int, _to: int, _svo: SVO) -> PackedInt64Array:
	assert(false, "Not implemented")
	return []

func _compute_cost(start: int, destination: int, svo: SVO) -> float:
	return AFlightPathFinder.euclidean(svo.get_center(start), svo.get_center(destination))


func _estimate_cost(start: int, destination: int, svo: SVO) -> float:
	return AFlightPathFinder.euclidean(svo.get_center(start), svo.get_center(destination))

func compute_size_compensation_factor(node_layer: int, svo_depth: int) -> float:
	return float(svo_depth - node_layer) / (svo_depth + 2.0)

static func euclidean(pos1: Vector3, pos2: Vector3) -> float:
	return pos1.distance_to(pos2)


static func manhattan(pos1: Vector3, pos2: Vector3) -> float:
	var manhattan_diff = (pos1-pos2).abs()#
	return manhattan_diff.x + manhattan_diff.y + manhattan_diff.z


static func get_closest_faces(svolink1: int, svolink2: int, svo: SVO) -> PackedVector3Array:
	if not _did_warn_closest_faces_unimplemented:
		push_warning(
			"AFlightPathFinder.get_closest_faces() is not implemented yet; falling back to centers."
		)
		_did_warn_closest_faces_unimplemented = true
	return get_centers(svolink1, svolink2, svo)


static func get_centers(svolink1: int, svolink2: int, svo: SVO) -> PackedVector3Array:
	return [svo.get_center(svolink1), svo.get_center(svolink2)]
