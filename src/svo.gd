## Sparse Voxel Octree 
## [br][br]
## Represents the solid/free states of volumes in 3D space.
##
## Sparse Voxel Octree has the following properties:
## [br][br]
## - Tightly packed: Each layer contains only nodes that has some solid volume, and
## they are serialized in increasing Morton order.
## [br][br]
## - Tightly-coupled: Each node contains [SVOLink] to other neighbor nodes in tree
## for fast traversal between nodes.
## [br][br]
## [b]CONCEPTS[/b]
## [br][br]
## An SVO of depth 9 means 9 layers of SVONode. 

@tool
extends ASvo
class_name SVO

@export var depth: int:
	get:
		return morton.size()

@export var morton: Array[PackedInt64Array] = []
layer.
@export var parent: Array[PackedInt64Array] = []

@export var first_child: Array[PackedInt64Array] = []

@export var subgrid: PackedInt64Array = []

@export var xp: Array[PackedInt64Array] = []

@export var yp: Array[PackedInt64Array] = []

@export var zp: Array[PackedInt64Array] = []

@export var xn: Array[PackedInt64Array] = []

@export var yn: Array[PackedInt64Array] = []

@export var zn: Array[PackedInt64Array] = []

@export var support_inside: bool:
	get:
		return inside.size() > 0

@export var inside: Array[PackedByteArray] = []

@export var flip: Array[PackedByteArray] = []

@export var support_coverage: bool:
	get:
		return coverage.size() > 0
		

@export var coverage: Array[PackedFloat64Array] = []

func _init():
	pass



func support_query_solid() -> bool:
	return support_inside


func support_query_coverage() -> bool:
	return support_coverage


func get_layer_count() -> int:
	return depth


func set_layer_count(layer_count: int):
	morton.resize(layer_count)
	parent.resize(layer_count)
	first_child.resize(layer_count)
	xp.resize(layer_count)
	yp.resize(layer_count)
	zp.resize(layer_count)
	xn.resize(layer_count)
	yn.resize(layer_count)
	zn.resize(layer_count)
	inside.resize(layer_count)
	flip.resize(layer_count)
	coverage.resize(layer_count)


func get_node_count_in_layer(layer: int) -> int:
	return morton[layer].size()


func set_node_count_in_layer(layer: int, node_count: int):
	morton[layer].resize(node_count)
	parent[layer].resize(node_count)
	first_child[layer].resize(node_count)
	xp[layer].resize(node_count)
	yp[layer].resize(node_count)
	zp[layer].resize(node_count)
	xn[layer].resize(node_count)
	yn[layer].resize(node_count)
	zn[layer].resize(node_count)
	inside[layer].resize(node_count)
	flip[layer].resize(node_count)
	coverage[layer].resize(node_count)


func get_morton(layer: int, index: int) -> int:
	return morton[layer][index]


func set_morton(layer: int, index: int, morton3_value: int):
	morton[layer][index] = morton3_value


func get_parent(layer: int, index: int) -> int:
	return parent[layer][index]


func set_parent(layer: int, index: int, parent_svolink: int):
	parent[layer][index] = parent_svolink


func get_first_child(layer: int, index: int) -> int:
	return first_child[layer][index]


func set_first_child(layer: int, index: int, first_child_svolink: int):
	first_child[layer][index] = first_child_svolink


func get_subgrid(index: int) -> int:
	return subgrid[index]


func set_subgrid(index: int, subgrid_bitmask: int):
	subgrid[index] = subgrid_bitmask


func get_xp_neighbor(layer: int, index: int) -> int:
	return xp[layer][index]


func set_xp_neighbor(layer: int, index: int, xp_svolink: int):
	xp[layer][index] = xp_svolink


func get_yp_neighbor(layer: int, index: int) -> int:
	return yp[layer][index]


func set_yp_neighbor(layer: int, index: int, yp_svolink: int):
	yp[layer][index] = yp_svolink


func get_zp_neighbor(layer: int, index: int) -> int:
	return zp[layer][index]


func set_zp_neighbor(layer: int, index: int, zp_svolink: int):
	zp[layer][index] = zp_svolink


func get_xn_neighbor(layer: int, index: int) -> int:
	return xn[layer][index]


func set_xn_neighbor(layer: int, index: int, xn_svolink: int):
	xn[layer][index] = xn_svolink


func get_yn_neighbor(layer: int, index: int) -> int:
	return yn[layer][index]


func set_yn_neighbor(layer: int, index: int, yn_svolink: int):
	yn[layer][index] = yn_svolink


func get_zn_neighbor(layer: int, index: int) -> int:
	return zn[layer][index]


func set_zn_neighbor(layer: int, index: int, zn_svolink: int):
	zn[layer][index] = zn_svolink


func get_flag_inside(layer: int, index: int) -> bool:
	if not support_inside:
		return false
	return inside[layer][index]


func set_flag_inside(layer: int, index: int, is_inside: bool):
	inside[layer][index] = is_inside


func get_flag_flip(layer: int, index: int) -> bool:
	if flip.is_empty():
		return false
	return flip[layer][index]


func set_flag_flip(layer: int, index: int, flip_value: bool):
	flip[layer][index] = flip_value


func get_coverage(layer: int, index: int) -> float:
	
	return coverage[layer][index]


func set_coverage(layer: int, index: int, coverage_value: float):
	coverage[layer][index] = coverage_value


func get_node_center(svolink: int) -> Vector3:
	var layer = SvoLink64.singleton.get_layer(svolink)
	var offset = SvoLink64.singleton.get_offset(svolink)
	var node_size = 1 << (layer + 2)
	var node_corner_position = Morton3.decode_vec3(morton[layer][offset])
	var half_a_node = Vector3(0.5, 0.5, 0.5)
	return (node_corner_position + half_a_node) * node_size


func get_voxel_center(svolink: int) -> Vector3:
	return get_center(svolink)


func get_voxels_and_nodes_on_face_xp(svolink: int) -> PackedInt64Array:
	return _get_voxels_on_face(xp, svolink)


func get_voxels_and_nodes_on_face_yp(svolink: int) -> PackedInt64Array:
	return _get_voxels_on_face(yp, svolink)


func get_voxels_and_nodes_on_face_zp(svolink: int) -> PackedInt64Array:
	return _get_voxels_on_face(zp, svolink)


func get_voxels_and_nodes_on_face_xn(svolink: int) -> PackedInt64Array:
	return _get_voxels_on_face(xn, svolink)


func get_voxels_and_nodes_on_face_yn(svolink: int) -> PackedInt64Array:
	return _get_voxels_on_face(yn, svolink)


func get_voxels_and_nodes_on_face_zn(svolink: int) -> PackedInt64Array:
	return _get_voxels_on_face(zn, svolink)


func get_svolink_from_node_morton(layer: int, morton3_value: int) -> int:
	var morton_layer = morton[layer]
	var offset = morton_layer.bsearch(morton3_value)
	if offset >= morton_layer.size() or morton_layer[offset] != morton3_value:
		return SvoLink64.singleton.null_link()
	return SvoLink64.singleton.create(layer, offset)


func get_svolink_from_voxel_morton(morton3_value: int) -> int:
	var layer0_morton_idx = morton3_value >> 6
	var subgrid_idx = morton3_value & 0b11_1111
	var morton_layer = morton[0]
	var offset = morton_layer.bsearch(layer0_morton_idx)
	if offset >= morton_layer.size() or morton_layer[offset] != layer0_morton_idx:
		return SvoLink64.singleton.null_link()
	return SvoLink64.singleton.create(0, offset, subgrid_idx)

func get_neighbors_of(svolink: int) -> PackedInt64Array:
	var neighbors: PackedInt64Array = []
	var layer = SvoLink64.singleton.get_layer(svolink)
	var offset = SvoLink64.singleton.get_offset(svolink)
	#var linkstr = SvoLink64.singleton.get_format_string(svolink)
	# Get neighbors of subgrid voxel
	if layer == 0:
		var current_svolink_subgrid = SvoLink64.singleton.get_subgrid(svolink)
		
		var promising_neighbors = [
			# neighbor_expected_subgrid, neighbor_direction, neighbor_actual_subgrid (in case neighbor is of different parent)
			[Morton3.dec_x(current_svolink_subgrid), xn, Morton3.set_x(current_svolink_subgrid, 3)],
			[Morton3.inc_x(current_svolink_subgrid), xp, Morton3.set_x(current_svolink_subgrid, 0)],
			[Morton3.dec_y(current_svolink_subgrid), yn, Morton3.set_y(current_svolink_subgrid, 3)],
			[Morton3.inc_y(current_svolink_subgrid), yp, Morton3.set_y(current_svolink_subgrid, 0)],
			[Morton3.dec_z(current_svolink_subgrid), zn, Morton3.set_z(current_svolink_subgrid, 3)],
			[Morton3.inc_z(current_svolink_subgrid), zp, Morton3.set_z(current_svolink_subgrid, 0)]
		]
		for neighbor_info in promising_neighbors:
			var neighbor_expected_subgrid = neighbor_info[0]
			
			var neighbor_is_a_leaf_voxel_of_same_parent = \
				Morton3.ge(neighbor_expected_subgrid, 0)\
				and Morton3.le(neighbor_expected_subgrid, 63)
				
			if neighbor_is_a_leaf_voxel_of_same_parent:
				neighbors.push_back(SvoLink64.singleton.set_subgrid(svolink, neighbor_expected_subgrid))
				continue
				
			var neighbor_direction = neighbor_info[1]
			var neighbor_svolink = neighbor_direction[layer][offset]
			# There is no neighbor on this side
			if neighbor_svolink == SvoLink64.singleton.null_link():
				continue
			
			var neighbor_layer = SvoLink64.singleton.get_layer(neighbor_svolink)
			var neighbor_is_not_subgrid_voxel = neighbor_layer > 0
			if neighbor_is_not_subgrid_voxel:
				neighbors.push_back(neighbor_svolink)
				continue
			
			var neighbor_actual_subgrid = neighbor_info[2]
			neighbors.push_back(SvoLink64.singleton.set_subgrid(neighbor_svolink, neighbor_actual_subgrid))
	# Get neighbors of a node
	else:
		
		for neighbor in [[xp, xn], [xn, xp], [yp, yn], [yn, yp], [zp, zn], [zn, zp]]:
			var neighbor_svolink = neighbor[0][layer][offset]
			if neighbor_svolink == SvoLink64.singleton.null_link():
				continue
			var neighbor_face = neighbor[1]
			var smos = _get_voxels_on_face(neighbor_face, neighbor_svolink)
			neighbors.append_array(smos)
			
	return neighbors


func get_offsets_of_head_nodes_in_x_direction_of_layer(
	layer: int) -> PackedInt64Array:
	var list_size = 0
	var xn_layer = xn[layer]
	for i in range(0, xn_layer.size(), 2):
		var xn_layer_neighbor_svolink = xn_layer[i]
		if xn_layer_neighbor_svolink == SvoLink64.singleton.null_link():
			list_size += 1
			continue
		var xn_layer_neighbor_layer = SvoLink64.singleton.get_layer(
			xn_layer_neighbor_svolink)
		if xn_layer_neighbor_layer > layer:
			list_size += 1
			continue
			
	var list_head_node_offset: PackedInt64Array = []
	list_head_node_offset.resize(list_size)
	
	# Identify head nodes
	var insert_index = 0
	for i in range(0, xn_layer.size(), 2):
		var xn_layer_neighbor_svolink = xn_layer[i]
		if xn_layer_neighbor_svolink == SvoLink64.singleton.null_link():
			list_head_node_offset[insert_index] = i
			insert_index += 1
			continue
		var xn_layer_neighbor_layer = SvoLink64.singleton.get_layer(
			xn_layer_neighbor_svolink)
		if xn_layer_neighbor_layer > layer:
			list_head_node_offset[insert_index] = i
			insert_index += 1
			continue
	return list_head_node_offset


func get_solid_bit_counts_by_subgrid() -> PackedInt32Array:
	var bit_counts64 = get_list_solid_bit_count_by_subgrid()
	var bit_counts: PackedInt32Array = []
	bit_counts.resize(bit_counts64.size())
	for i in range(bit_counts64.size()):
		bit_counts[i] = bit_counts64[i]
	return bit_counts


func parallel_get_solid_bit_counts_by_subgrid(
	async_context: Signal,
	thread_priority: Thread.Priority) -> PackedInt32Array:
	var bit_counts64 = await parallel_get_list_solid_bit_count_by_subgrid(
		async_context,
		thread_priority
	)
	var bit_counts: PackedInt32Array = []
	bit_counts.resize(bit_counts64.size())
	for i in range(bit_counts64.size()):
		bit_counts[i] = bit_counts64[i]
	return bit_counts

## Return true iff all exported variables have identical content to [param other].
## This performs a deep structural comparison of all arrays.
func deep_compare(other: SVO) -> bool:
	if other == null:
		return false
	if depth != other.depth:
		return false
	if not _equal_array_of_arrays(morton, other.morton):
		return false
	if not _equal_array_of_arrays(parent, other.parent):
		return false
	if not _equal_array_of_arrays(first_child, other.first_child):
		return false
	if not _equal_array(subgrid, other.subgrid):
		return false
	if not _equal_array_of_arrays(xp, other.xp):
		return false
	if not _equal_array_of_arrays(yp, other.yp):
		return false
	if not _equal_array_of_arrays(zp, other.zp):
		return false
	if not _equal_array_of_arrays(xn, other.xn):
		return false
	if not _equal_array_of_arrays(yn, other.yn):
		return false
	if not _equal_array_of_arrays(zn, other.zn):
		return false
	if not _equal_array_of_arrays(inside, other.inside):
		return false
	if not _equal_array_of_arrays(flip, other.flip):
		return false
	if not _equal_array_of_arrays(coverage, other.coverage):
		return false
	return true


static func _equal_array(a, b) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i] != b[i]:
			return false
	return true


static func _equal_array_of_arrays(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if not _equal_array(a[i], b[i]):
			return false
	return true


## Return true if [param svolink] refers to a solid voxel or a solid node.
func is_solid(layer_or_svolink: int, index: int = -1) -> bool:
	var layer = layer_or_svolink
	var offset = index
	var subgrid_index = 0
	if index < 0:
		layer = SvoLink64.singleton.get_layer(layer_or_svolink)
		offset = SvoLink64.singleton.get_offset(layer_or_svolink)
		subgrid_index = SvoLink64.singleton.get_subgrid(layer_or_svolink)
	if layer == 0 and index >= 0:
		if not support_inside:
			return false
		return inside[0][offset]
	if layer == 0:
		return subgrid[offset] & (1 << subgrid_index)
	return inside[layer][offset] and \
		first_child[layer][offset] == \
		SvoLink64.singleton.null_link()

func get_center(svolink: int) -> Vector3:
	var layer = SvoLink64.singleton.get_layer(svolink)
	var offset = SvoLink64.singleton.get_offset(svolink)
	var node_size = 1 << (layer + 2)
	var node_corner_position = Morton3.decode_vec3(morton[layer][offset])
	
	if layer == 0:
		var subgrid_index: int = SvoLink64.singleton.get_subgrid(svolink)
		var voxel_corner_position = Morton3.decode_vec3(subgrid_index)
		var half_a_voxel = Vector3(0.5, 0.5, 0.5)
		return node_corner_position * node_size + voxel_corner_position + half_a_voxel
	
	var half_a_node = Vector3(0.5, 0.5, 0.5)
	return (node_corner_position + half_a_node) * node_size 


func _get_voxels_on_face(
	face: Array[PackedInt64Array], # SVO.nx/ny/nz/px/py/pz
	svolink: int) -> PackedInt64Array:
	if svolink == SvoLink64.singleton.null_link():
		return []
	
	var layer = SvoLink64.singleton.get_layer(svolink)
	var offset = SvoLink64.singleton.get_offset(svolink)
	
	if layer == 0:
		var subgrid_voxels: PackedInt32Array
		if face == xn:
			subgrid_voxels = Fn3dLookupTable.subgrid_voxel_indexes_on_face[&"xn"]
		elif face == xp:
			subgrid_voxels = Fn3dLookupTable.subgrid_voxel_indexes_on_face[&"xp"]
		elif face == yn:
			subgrid_voxels = Fn3dLookupTable.subgrid_voxel_indexes_on_face[&"yn"]
		elif face == yp:
			subgrid_voxels = Fn3dLookupTable.subgrid_voxel_indexes_on_face[&"yp"]
		elif face == zn:
			subgrid_voxels = Fn3dLookupTable.subgrid_voxel_indexes_on_face[&"zn"]
		elif face == zp:
			subgrid_voxels = Fn3dLookupTable.subgrid_voxel_indexes_on_face[&"zp"]
		var subgrid_voxel_on_face: PackedInt64Array = []
		subgrid_voxel_on_face.resize(subgrid_voxels.size())
		for i in range(subgrid_voxels.size()):
			subgrid_voxel_on_face[i] = SvoLink64.singleton.set_subgrid(svolink, subgrid_voxels[i]) 
		return subgrid_voxel_on_face
	
	var first_child_svolink = first_child[layer][offset]

	if first_child_svolink == SvoLink64.singleton.null_link():
		return [svolink]

	var children_on_face: PackedInt64Array = \
		[first_child_svolink, first_child_svolink, first_child_svolink, first_child_svolink]
	var children_indexes: PackedInt64Array
	if face == xn:
		children_indexes = Fn3dLookupTable.children_node_by_face[&"xn"]
	elif face == xp:
		children_indexes = Fn3dLookupTable.children_node_by_face[&"xp"]
	elif face == yn:
		children_indexes = Fn3dLookupTable.children_node_by_face[&"yn"]
	elif face == yp:
		children_indexes = Fn3dLookupTable.children_node_by_face[&"yp"]
	elif face == zn:
		children_indexes = Fn3dLookupTable.children_node_by_face[&"zn"]
	elif face == zp:
		children_indexes = Fn3dLookupTable.children_node_by_face[&"zp"]
	
	var voxels_on_face: PackedInt64Array = []
	for i in range(4):
		var children_voxels_on_face = _get_voxels_on_face(face, children_on_face[i] + children_indexes[i])
		voxels_on_face.append_array(children_voxels_on_face)
	
	return voxels_on_face


func parallel_get_list_solid_bit_count_by_subgrid(
	async_context: Signal, 
	thread_priority: Thread.Priority) -> PackedInt64Array:
	var list_solid_bit_count_by_subgrid: PackedInt64Array = \
		subgrid.duplicate()
	list_solid_bit_count_by_subgrid.fill(0)
	await Parallel.execute_batched(
		async_context, 
		list_solid_bit_count_by_subgrid.size(),
		thread_priority,
		100000,
		_parallel_batched_count_solid_bit_by_subgrid.bind(
			subgrid,
			list_solid_bit_count_by_subgrid
			))
	return list_solid_bit_count_by_subgrid


func get_list_solid_bit_count_by_subgrid() -> PackedInt64Array:
	var list_solid_bit_count_by_subgrid: PackedInt64Array = \
		subgrid.duplicate()
	list_solid_bit_count_by_subgrid.fill(0)
	_parallel_batched_count_solid_bit_by_subgrid(
		0,
		0,
		list_solid_bit_count_by_subgrid.size(),
		subgrid,
		list_solid_bit_count_by_subgrid
	)
	return list_solid_bit_count_by_subgrid


static func _parallel_batched_count_solid_bit_by_subgrid(
	_batch_index: int,
	batch_start: int,
	batch_end: int,
	svo_subgrid: PackedInt64Array,
	list_solid_bit_count_by_subgrid: PackedInt64Array):
		for layer0_offset in range(batch_start, batch_end):
			list_solid_bit_count_by_subgrid[layer0_offset] = \
				Fn3dUtility.count_bit_1(svo_subgrid[layer0_offset])
	
