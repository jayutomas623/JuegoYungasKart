extends VehicleBody3D

# === CONFIGURACIÓN DE CONDUCCIÓN ARCADE ===
@export_group("Motor")
@export var max_engine_force = 400.0
@export var max_reverse_force = 200.0
@export var acceleration_curve = 2.0  # Curva de aceleración (mayor = más rápido al inicio)
@export var max_speed = 80.0  # Velocidad máxima en km/h

@export_group("Dirección")
@export var max_steering_angle = 0.5
@export var steering_speed = 3.0  # Qué tan rápido gira el volante
@export var counter_steer_factor = 1.5  # Ayuda al contravolante

@export_group("Frenos")
@export var brake_force = 15.0
@export var handbrake_force = 8.0

@export_group("Derrape")
@export var drift_threshold = 10.0  # Velocidad mínima para derrapar (REDUCIDO)
@export var drift_friction_multiplier = 0.3  # MUCHO menos agarre al derrapar (era 0.6)
@export var drift_steering_boost = 1.8  # Mayor ángulo de dirección al derrapar
@export var drift_force_multiplier = 0.7  # Reduce la potencia del motor al derrapar

@export_group("Cámara")
@export var camera_offset = Vector3(0, 2.5, 6)
@export var camera_smoothness = 8.0
@export var camera_fov_boost = 5.0  # FOV extra a alta velocidad

# Referencias
@onready var camera = $Camera3D
@onready var wheel_fl = $VehicleWheel3D  # Front Left
@onready var wheel_fr = $VehicleWheel3D2  # Front Right
@onready var wheel_rl = $VehicleWheel3D3  # Rear Left
@onready var wheel_rr = $VehicleWheel3D4  # Rear Right

# Variables internas
var current_steering = 0.0
var is_drifting = false
var base_camera_fov = 75.0
var drift_angle = 0.0  # Ángulo de derrape acumulado

func _ready():
	if camera:
		camera.top_level = true
		base_camera_fov = camera.fov
	
	# Mostrar controles en consola
	print("=== CONTROLES DEL VEHÍCULO ===")
	print("Acelerar: W o Flecha Arriba")
	print("Reversa/Frenar: S o Flecha Abajo")
	print("Girar Izquierda: A o Flecha Izquierda")
	print("Girar Derecha: D o Flecha Derecha")
	print("Derrapar: Espacio (freno de mano)")
	print("=============================")

func _physics_process(delta: float) -> void:
	handle_input(delta)
	update_camera(delta)
	apply_speed_effects()

func handle_input(delta: float) -> void:
	var speed_kmh = linear_velocity.length() * 3.6
	
	# === ACELERACIÓN ===
	var throttle = 0.0
	# Detectar W o Flecha Arriba
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		# Curva de aceleración arcade
		var speed_factor = clamp(1.0 - (speed_kmh / max_speed), 0.0, 1.0)
		throttle = max_engine_force * pow(speed_factor, 1.0 / acceleration_curve)
		
		# NUEVO: Reducir potencia durante derrape para más control
		if is_drifting:
			throttle *= drift_force_multiplier
	
	# === REVERSA / FRENO ===
	# Detectar S o Flecha Abajo
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		if speed_kmh < 5.0:  # Solo reversa si está casi detenido
			throttle = -max_reverse_force
		else:  # Si va hacia adelante, frena
			wheel_fl.brake = brake_force
			wheel_fr.brake = brake_force
	
	# Aplicar motor a ruedas traseras
	wheel_rl.engine_force = throttle
	wheel_rr.engine_force = throttle
	
	# === DIRECCIÓN ===
	var steer_input = 0.0
	# Detectar A o Flecha Izquierda
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer_input = 1.0
	# Detectar D o Flecha Derecha
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer_input = -1.0
	
	# Dirección progresiva (más suave)
	var target_steering = steer_input * max_steering_angle
	
	# MODIFICADO: Mayor ángulo de dirección durante derrape
	if is_drifting:
		target_steering *= drift_steering_boost
	else:
		# A mayor velocidad, menos ángulo de dirección (más realista)
		var speed_steering_factor = clamp(1.0 - (speed_kmh / 100.0), 0.3, 1.0)
		target_steering *= speed_steering_factor
	
	# Interpolar dirección suavemente
	current_steering = lerp(current_steering, target_steering, steering_speed * delta)
	
	wheel_fl.steering = current_steering
	wheel_fr.steering = current_steering
	
	# === FRENO DE MANO (DERRAPAJE) ===
	# Detectar Espacio
	if Input.is_key_pressed(KEY_SPACE):
		wheel_rl.brake = handbrake_force
		wheel_rr.brake = handbrake_force
		wheel_fl.brake = handbrake_force / 2
		wheel_fr.brake = handbrake_force / 2
		
		# Activar derrape si va rápido
		if speed_kmh > drift_threshold:
			is_drifting = true
			apply_drift_physics()
			
			# NUEVO: Aplicar fuerza lateral para hacer el derrape más pronunciado
			if steer_input != 0.0:
				var drift_push = -global_transform.basis.x * steer_input * 800.0 * delta
				apply_central_force(drift_push)
	else:
		wheel_rl.brake = 0
		wheel_rr.brake = 0
		wheel_fl.brake = 0
		wheel_fr.brake = 0
		is_drifting = false
		reset_drift_physics()

func apply_drift_physics():
	# MODIFICADO: Mucho menos fricción para deslizar más
	wheel_rl.wheel_friction_slip = 0.8 * drift_friction_multiplier
	wheel_rr.wheel_friction_slip = 0.8 * drift_friction_multiplier
	
	# NUEVO: También reducir fricción en ruedas delanteras
	wheel_fl.wheel_friction_slip = 1.2 * drift_friction_multiplier
	wheel_fr.wheel_friction_slip = 1.2 * drift_friction_multiplier

func reset_drift_physics():
	# Restaurar fricción normal
	wheel_rl.wheel_friction_slip = 1.0
	wheel_rr.wheel_friction_slip = 1.0
	wheel_fl.wheel_friction_slip = 1.0
	wheel_fr.wheel_friction_slip = 1.0

func update_camera(delta: float) -> void:
	if not camera:
		return
	
	# Posición objetivo detrás del vehículo
	var target_pos = global_transform.origin - global_transform.basis.z * camera_offset.z
	target_pos += Vector3.UP * camera_offset.y
	
	# Seguimiento suave
	camera.global_position = camera.global_position.lerp(target_pos, camera_smoothness * delta)
	
	# Mirar hacia el vehículo
	var look_target = global_transform.origin + Vector3.UP * 0.5
	camera.look_at(look_target, Vector3.UP)

func apply_speed_effects():
	if not camera:
		return
	
	# FOV dinámico según velocidad
	var speed_kmh = linear_velocity.length() * 3.6
	var speed_factor = clamp(speed_kmh / max_speed, 0.0, 1.0)
	var target_fov = base_camera_fov + (camera_fov_boost * speed_factor)
	camera.fov = lerp(camera.fov, target_fov, 0.1)
