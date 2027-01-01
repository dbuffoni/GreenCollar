class_name Tube
extends MultiplayerPeerExtension
## The network as one game sees it. Packets really travel through the single encrypted connection of Line (client) or Hall (server), which hand over only those of this game:
## two shifts on the same server cannot reach each other, because neither has a way to name the other.
signal out(to: int, packet: PackedByteArray, channel: int, flags: int)      # to: peer, 0 = everyone, negative = everyone but one
const MOST := 4096                # packets waiting: beyond this whoever sends is not playing
var id := 1
var on := true
var _in: Array[Array] = []        # [from, packet, channel]
var _seats: Array[int] = []
var _target := 0
var _mode := TRANSFER_MODE_RELIABLE
var _channel := 0


func _init(who := 1) -> void:
	id = who


## A player (again): whatever was known about their old connection is forgotten. Between a loss and the return nobody is told: what the game says to them is simply not delivered.
func seat(q: int) -> void:
	if q in _seats:
		forget(q)
		peer_disconnected.emit(q)
	else:
		_seats.append(q)
	peer_connected.emit(q)


func leave(q: int) -> void:
	if q in _seats:
		_seats.erase(q)
		forget(q)
		peer_disconnected.emit(q)


## A packet has arrived for this game.
func deliver(from: int, packet: PackedByteArray, channel: int) -> bool:
	if _in.size() >= MOST:
		return false
	_in.append([from, packet, channel])
	return true


func forget(from: int) -> void:
	_in = _in.filter(func(e: Array) -> bool: return e[0] != from)


func _get_packet_script() -> PackedByteArray:
	return _in.pop_front()[1] if not _in.is_empty() else PackedByteArray()


func _put_packet_script(b: PackedByteArray) -> Error:
	var k := Wire.SURE if _mode == TRANSFER_MODE_RELIABLE else Wire.STATE if _mode == TRANSFER_MODE_UNRELIABLE_ORDERED else Wire.LOOSE
	out.emit(_target, b, k, ENetPacketPeer.FLAG_RELIABLE if k == Wire.SURE else 0 if k == Wire.STATE else ENetPacketPeer.FLAG_UNSEQUENCED)
	return OK


func _get_packet_mode() -> TransferMode:
	return TRANSFER_MODE_RELIABLE if _in[0][2] == Wire.SURE else TRANSFER_MODE_UNRELIABLE_ORDERED if _in[0][2] == Wire.STATE else TRANSFER_MODE_UNRELIABLE


func _get_available_packet_count() -> int: return _in.size()
func _get_packet_peer() -> int: return _in[0][0] if not _in.is_empty() else 0
func _get_packet_channel() -> int: return 0
func _get_max_packet_size() -> int: return 1 << 20
func _get_connection_status() -> ConnectionStatus: return CONNECTION_CONNECTED if on else CONNECTION_DISCONNECTED
func _get_unique_id() -> int: return id
func _is_server() -> bool: return id == 1
func _is_server_relay_supported() -> bool: return false
func _set_target_peer(p: int) -> void: _target = p
func _set_transfer_mode(m: TransferMode) -> void: _mode = m
func _get_transfer_mode() -> TransferMode: return _mode
func _set_transfer_channel(c: int) -> void: _channel = c
func _get_transfer_channel() -> int: return _channel
func _set_refuse_new_connections(_on: bool) -> void: pass
func _is_refusing_new_connections() -> bool: return false
func _poll() -> void: pass
func _disconnect_peer(_p: int, _force: bool) -> void: pass


func _close() -> void:
	on = false
	_in.clear()
