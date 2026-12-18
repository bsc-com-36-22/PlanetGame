@tool
extends AFlightPathFinder
class_name GreedyAStar

@export_enum("Voxel Centers") var endpoints: String = "Voxel Centers":
	set(value):
		_endpoint_mode = _parse_endpoint_mode(value)
		endpoints = _stringify_endpoint_mode(_endpoint_mode)
		_get_endpoints = _resolve_endpoint_callable(_endpoint_mode)

var _get_endpoints: Callable = AFlightPathFinder.get_centers
var _endpoint_mode: EndpointMode.Enum = EndpointMode.Enum.VOXEL_CENTERS


@export_enum("Euclidean", "Manhattan") var distance_function: String = "Euclidean":
	set(value):
		_distance_mode = _parse_distance_mode(value)
		distance_function = _stringify_distance_mode(_distance_mode)
		_get_distance = _resolve_distance_callable(_distance_mode)

var _get_distance: Callable = AFlightPathFinder.euclidean
var _distance_mode: DistanceMode.Enum = DistanceMode.Enum.EUCLIDEAN


@export var w: float = 1.0

@export var use_size_compensation_factor: bool = true

@export var use_unit_cost: bool = true

@export var unit_cost: float = 1.0

func _init() -> void:
	endpoints = endpoints
	distance_function = distance_function

func _find_path(start: int, destination: int, svo: SVO) -> PackedInt64Array:
	if start == SvoLink64.singleton.null_link() \
		or destination == SvoLink64.singleton.null_link():
		return []

	const TOTAL_COST_ESTIMATED = 0
	const SVOLINK = 1
	var frontier := PriorityQueue.new([], 
		func (u1, u2) -> bool:
			return u1[TOTAL_COST_ESTIMATED] > u2[TOTAL_COST_ESTIMATED])
	frontier.push([INF, start])
	
	var travel_cost: Dictionary = {start: 0}
	
	var breadcrumb: Dictionary = {start: SvoLink64.singleton.null_link()}

	while frontier.size() > 0:
	
		var best_node: Array = frontier.pop()
		var best_node_link: int = int(best_node[SVOLINK])
		
	
		if best_node_link == destination:
			break
		
		var bn_neighbors: PackedInt64Array = svo.get_neighbors_of(best_node_link)
		
		for neighbor in bn_neighbors:
			# Ignore obstacles
			if svo.is_solid(neighbor):
				travel_cost[neighbor] = INF
				continue
			
			var neighbor_cost_of_current_visit: float = travel_cost[best_node_link] \
					+ compute_cost(best_node_link, neighbor, svo)
			
			if neighbor_cost_of_current_visit < travel_cost.get(neighbor, INF):
				travel_cost[neighbor] = neighbor_cost_of_current_visit
				breadcrumb[neighbor] = best_node_link
				frontier.push([neighbor_cost_of_current_visit \
					+ estimate_cost(neighbor, destination, svo)\
					, neighbor])
			
	
	if not travel_cost.has(destination):
		return []
	
		
	var path: PackedInt64Array = [destination]
	while path[-1] != start:
		path.push_back(breadcrumb[path[-1]])
	path.reverse()

	return path


func _compute_cost(start: int, destination: int, svo: SVO) -> float:
	var cost := 0.0
	if use_unit_cost:
		cost = unit_cost
	else:
		var endpoints_to_measure: PackedVector3Array = _get_endpoints.call(start, destination, svo)
		cost = _get_distance.callv(endpoints_to_measure)
	
	if use_size_compensation_factor:
		return cost * compute_size_compensation_factor(SvoLink64.singleton.get_layer(destination), svo.depth)
	return cost


func _estimate_cost(start: int, destination: int, svo: SVO) -> float:
	var endpoints_to_measure: PackedVector3Array = _get_endpoints.call(start, destination, svo)
	return w * _get_distance.callv(endpoints_to_measure)# \
			


func _parse_endpoint_mode(value: String) -> EndpointMode.Enum:
	return EndpointMode.Enum.VOXEL_CENTERS


func _stringify_endpoint_mode(_mode: EndpointMode.Enum) -> String:
	return "Voxel Centers"


func _resolve_endpoint_callable(mode: EndpointMode.Enum) -> Callable:
	match mode:
		EndpointMode.Enum.VOXEL_CENTERS:
			return AFlightPathFinder.get_centers
		_:
			return AFlightPathFinder.get_centers


func _parse_distance_mode(value: String) -> DistanceMode.Enum:
	match value:
		"Manhattan":
			return DistanceMode.Enum.MANHATTAN
		_:
			return DistanceMode.Enum.EUCLIDEAN

func _stringify_distance_mode(mode: DistanceMode.Enum) -> String:
	match mode:
		DistanceMode.Enum.MANHATTAN:
			return "Manhattan"
		DistanceMode.Enum.EUCLIDEAN:
			return "Euclidean"
		_:
			return "Euclidean"

func _resolve_distance_callable(mode: DistanceMode.Enum) -> Callable:
	match mode:
		DistanceMode.Enum.MANHATTAN:
			return AFlightPathFinder.manhattan
		DistanceMode.Enum.EUCLIDEAN:
			return AFlightPathFinder.euclidean
		_:
			return AFlightPathFinder.euclidean
