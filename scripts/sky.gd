extends Node
# Ciclo de día y noche + clima (lluvia).

const DAY_LEN: float = 420.0

var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var env: Environment
var tod: float = 0.35
var rain: float = 0.0
var rain_target: float = 0.0
var weather_timer: float = 120.0
var day: float = 1.0
var night: float = 0.0
var warm: float = 0.0
var _col_t: float = 0.0

func setup(p_sun: DirectionalLight3D, p_moon: DirectionalLight3D, p_sky_mat: ProceduralSkyMaterial, p_env: Environment, start_tod: float) -> void:
	sun = p_sun
	moon = p_moon
	sky_mat = p_sky_mat
	env = p_env
	tod = start_tod
	update(0.0, false)

func hour_text() -> String:
	var h: float = fposmod(tod * 24.0, 24.0)
	var hh: int = int(h)
	var mm: int = int((h - float(hh)) * 60.0)
	return "%02d:%02d" % [hh, mm]

func update(delta: float, golden: bool) -> void:
	_col_t -= delta
	tod = fposmod(tod + delta / DAY_LEN, 1.0)
	weather_timer -= delta
	if weather_timer <= 0.0:
		weather_timer = randf_range(90.0, 240.0)
		if randf() < 0.35:
			rain_target = 1.0
		else:
			rain_target = 0.0
	rain = move_toward(rain, rain_target, delta * 0.15)

	var elev: float = -cos(tod * TAU)
	day = smoothstep(-0.08, 0.25, elev)
	night = 1.0 - day
	warm = 1.0 - smoothstep(0.0, 0.35, absf(elev))

	var elev_deg: float = rad_to_deg(asin(clampf(elev, -1.0, 1.0)))
	sun.rotation_degrees = Vector3(-elev_deg, (tod - 0.5) * 140.0, 0.0)
	moon.rotation_degrees = Vector3(elev_deg, (tod - 0.5) * 140.0 + 180.0, 0.0)
	var sun_col: Color = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.55, 0.25), warm * 0.8)
	var energy: float = 1.15 * day * (1.0 - 0.55 * rain)
	if golden:
		sun_col = sun_col.lerp(Color(1.0, 0.8, 0.3), 0.5)
		energy *= 1.15
	sun.light_color = sun_col
	sun.light_energy = energy
	moon.light_energy = night * 0.18 * (1.0 - 0.5 * rain)

	if _col_t <= 0.0:
		_col_t = 0.5
		var top: Color = Color(0.02, 0.03, 0.1).lerp(Color(0.3, 0.5, 0.85), day)
		var hor: Color = Color(0.05, 0.06, 0.14).lerp(Color(0.75, 0.85, 0.95), day)
		hor = hor.lerp(Color(1.0, 0.55, 0.3), warm * 0.7 * (1.0 - rain))
		var gray: Color = Color(0.45, 0.48, 0.52) * (0.15 + 0.85 * day)
		top = top.lerp(gray, rain * 0.7)
		hor = hor.lerp(gray, rain * 0.7)
		sky_mat.sky_top_color = top
		sky_mat.sky_horizon_color = hor
		sky_mat.ground_horizon_color = hor
		sky_mat.ground_bottom_color = Color(0.05, 0.07, 0.05).lerp(Color(0.4, 0.5, 0.4), day)
		env.ambient_light_color = top.lerp(hor, 0.5)
		env.ambient_light_energy = lerpf(0.18, 0.9, day) * (1.0 - 0.3 * rain)
		env.fog_light_color = hor
		env.fog_density = lerpf(0.0035, 0.011, rain) + 0.003 * night
