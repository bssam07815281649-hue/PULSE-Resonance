extends RefCounted

const THEMES = [
	["e8e8f4","9daecf","6b579f","24223f"],
	["e8dff5","ae96c9","765099","31213f"],
	["e1f5f0","91c1c5","247d84","14383e"],
	["ffede5","d8a3b2","a45466","422536"]
]
const ORB_HUES = [0.72,0.035,0.54,0.68,0.11,0.77,0.59,0.43,0.97,0.075,0.85,0.64,0.53,0.79,0.41,0.59,0.09,0.83,0.66,0.91]
var background = ColorRect.new()
var core = Polygon2D.new()
var satellite = Polygon2D.new()
var veil = ColorRect.new()
var near_ring=NearRing.new()
var styles = {}
var palette = []
var theme_id = -1

func install(parent):
	background.material = ShaderMaterial.new()
	background.material.shader = preload("res://art/pearl.gdshader")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.z_index = -5
	parent.add_child(background)
	core.polygon=PackedVector2Array([Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)])
	core.material=ShaderMaterial.new()
	core.material.shader=preload("res://art/core.gdshader")
	parent.add_child(core)
	core.visible=false
	parent.add_child(near_ring)
	near_ring.visible=false
	satellite.polygon=core.polygon
	satellite.material=core.material.duplicate()
	satellite.z_index=4
	parent.add_child(satellite)
	satellite.visible=false
	veil.material=ShaderMaterial.new()
	veil.material.shader=preload("res://art/pearl.gdshader")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.z_index=1
	parent.add_child(veil)
	veil.visible=false

func theme(k):
	if theme_id == k: return
	theme_id=k
	palette=[]
	for hex in THEMES[k]: palette.append(Color(hex))
	for i in range(3):
		background.material.set_shader_parameter(["sky","dusk","ink"][i],palette[i])
		veil.material.set_shader_parameter(["sky","dusk","ink"][i],palette[i])
	styles.clear()

func orb_color(i):
	return palette[2] if i==0 else Color.from_hsv(ORB_HUES[i],0.48+0.15*(i%3),0.78)

func sphere(p,radius,i,clock):
	core.visible=true
	core.position=p
	core.scale=Vector2.ONE*radius
	core.material.set_shader_parameter("spin",fmod(clock*0.16,TAU))
	core.material.set_shader_parameter("mineral",float(i))
	core.material.set_shader_parameter("tint",orb_color(i))

func glass(primary,enabled,pressed):
	var key=int(primary)*4+int(enabled)*2+int(pressed)
	if styles.has(key):return styles[key]
	var box=StyleBoxTexture.new()
	var variants=[preload("res://art/pearl.png"),preload("res://art/violet.png"),preload("res://art/tide.png"),preload("res://art/dawn.png")]
	box.texture=variants[theme_id] if primary else preload("res://art/glass.png")
	box.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		box.set_texture_margin(side,31)
		box.set_expand_margin(side,7)
	box.set_texture_margin(SIDE_TOP,26)
	box.set_texture_margin(SIDE_BOTTOM,32)
	box.set_expand_margin(SIDE_TOP,3)
	box.set_expand_margin(SIDE_BOTTOM,10)
	box.modulate_color=Color(.94,.94,.98,1) if pressed else Color(1,1,1,1 if enabled else .58)
	styles[key]=box
	return box

class NearRing extends Node2D:
	var radius=0.0
	var tilt=0.0
	func _draw():
		var points=PackedVector2Array()
		for i in range(61):
			var a=i*PI/60.0
			points.append(Vector2(cos(a)*radius*1.66,sin(a)*radius*.47).rotated(tilt))
		draw_polyline(points,Color(1,1,1,.87),2.4,true)

func orbit_player(p,radius,i,clock):
	satellite.visible=true
	satellite.position=p
	satellite.scale=Vector2.ONE*radius
	satellite.material.set_shader_parameter("spin",fmod(clock*.16,TAU))
	satellite.material.set_shader_parameter("mineral",float(i))
	satellite.material.set_shader_parameter("tint",orb_color(i))
