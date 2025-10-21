extends VehicleBody3D


var fuerza = 200
var frenada = 10
var direccion = 0.3
var retroceso = -200

func _physics_process(delta: float)-> void:
	if Input.is_action_pressed("ui_up"):
		$VehicleWheel3D3.engine_force = fuerza
		$VehicleWheel3D4.engine_force = fuerza
	else:
		$VehicleWheel3D3.engine_force = 0
		$VehicleWheel3D4.engine_force = 0
	if Input.is_action_pressed("ui_left"):
		$VehicleWheel3D.steering = direccion
		$VehicleWheel3D2.steering = direccion
	elif Input.is_action_pressed("ui_right"):
		$VehicleWheel3D.steering = -direccion
		$VehicleWheel3D2.steering = -direccion
	else:
		$VehicleWheel3D.steering = 0
		$VehicleWheel3D2.steering = 0
	if Input.is_action_pressed("ui_accept"):
		$VehicleWheel3D.brake = frenada
		$VehicleWheel3D2.brake = frenada
	else:
		$VehicleWheel3D.brake = 0
		$VehicleWheel3D2.brake = 0
	if Input.is_action_pressed("ui_down"):
		$VehicleWheel3D3.engine_force = retroceso
		$VehicleWheel3D4.engine_force = retroceso
