class_name AnticipateTargetAvoidForbiddenZonesMovementBehavior
extends AnticipateTargetMovementBehavior

export (float) var avoidance_margin: = 30.0
export (float) var avoidance_lookahead: = 150.0
export (float) var avoidance_strength: = 2.0

var _avoidance_direction: = Vector2.ZERO


func get_movement() -> Vector2:
	var movement = .get_movement()

	if movement == Vector2.ZERO:
		_avoidance_direction = Vector2.ZERO
		return Vector2.ZERO

	var desired_direction = movement.normalized()
	var position = _parent.global_position
	var avoidance = Vector2.ZERO

	for circle in ZoneService.forbidden_circles:
		var offset = position - circle.center
		var radius = sqrt(circle.radius_sq) + avoidance_margin
		var distance = offset.length()

		
		if distance < radius:
			if distance > 0.001:
				avoidance += offset.normalized() * (radius - distance + 1.0)
			else:
				avoidance += Vector2.RIGHT * (radius + 1.0)
			continue

		
		var along = offset.dot(desired_direction)

		if along >= 0.0:
			continue

		var closest_point = position - desired_direction * along
		var closest_distance = closest_point.distance_to(circle.center)

		if closest_distance < radius:
			
			var tangent_a = Vector2( - offset.y, offset.x).normalized()
			var tangent_b = - tangent_a

			var score_a = tangent_a.dot(desired_direction)
			var score_b = tangent_b.dot(desired_direction)

			var tangent = tangent_a if score_a > score_b else tangent_b

			avoidance += tangent * avoidance_strength

	var final_direction = desired_direction

	if avoidance.length_squared() > 0.001:
		final_direction = (desired_direction + avoidance).normalized()

	
	var next_position = position + final_direction * min(
		avoidance_lookahead, 
		max(movement.length(), 1.0)
	)

	if ZoneService.is_in_forbidden_zone(next_position):
		var found_safe_direction = false

		for i in range(1, 9):
			for side in [ - 1, 1]:
				var candidate = final_direction.rotated(
					deg2rad(15.0 * i * side)
				)
				var candidate_position = position + candidate * avoidance_lookahead

				if not ZoneService.is_in_forbidden_zone(candidate_position):
					final_direction = candidate
					found_safe_direction = true
					break

			if found_safe_direction:
				break

		if not found_safe_direction:
			return Vector2.ZERO

	return final_direction * movement.length()
