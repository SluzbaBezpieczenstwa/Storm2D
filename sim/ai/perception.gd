class_name Perception
extends RefCounted
## Percepcja: na razie tylko wzrok (stożek + linia wzroku).
## TODO M2: słuch (zdarzenia z sim.events, Dijkstra z kosztem za ściany i drzwi),
##          pamięć (ostatnia znana pozycja z czasem zanikania).


static func can_see(world: World, viewer: Unit, target: Unit, view_range: float, fov_deg: float) -> bool:
	var to_target: Vector2 = target.pos - viewer.pos
	var dist := to_target.length()
	if dist > view_range:
		return false
	if dist > 0.001 and absf(viewer.facing.angle_to(to_target)) > deg_to_rad(fov_deg) * 0.5:
		return false
	return LOS.has_los(world, viewer.cell(), target.cell())
