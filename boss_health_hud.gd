extends Control
## Cosmetic, encounter-local meter. The only inputs are the accepted host
## discovery flag and the existing leader HP and maximum. No combat mutation.
const Catalog = preload("res://enemy_catalog.gd")
const INTRO_SLOTS = {20:&"",21:&"",22:&"",23:&""}
signal awakening_requested(kind: int, identity: String, presentation: StringName)
const PALETTES = {
	20:[Color("#2e1913"),Color("#9f6e45"),Color("#a46a2b"),Color("#ffd178"),Color("#f3bc89")],
	21:[Color("#132b29"),Color("#56998d"),Color("#287e68"),Color("#a6edbb"),Color("#c1e6cd")],
	22:[Color("#231f29"),Color("#b7b8aa"),Color("#446c91"),Color("#c9e8ff"),Color("#f0e3d9")],
	23:[Color("#2c1d35"),Color("#9371a5"),Color("#8054a8"),Color("#e6baff"),Color("#edc8ef")],
}
var view: Dictionary = {}
var last_reveal := ""

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	hide()

func update_view(next: Dictionary) -> void:
	if next == view: return
	var previous := view
	view = next.duplicate()
	visible = not view.is_empty() and view.get("discovered",false) and int(view.get("hp",0)) > 0 and int(view.get("maximum",0)) > 0
	if not visible:
		last_reveal = ""
	elif previous.get("identity","") != view.identity or not previous.get("discovered",false):
		# A late first snapshot (rejoin/resume) is restoration, not an intro.
		last_reveal = "discovered" if previous.get("identity","") == view.identity else "restored"
		if last_reveal == "discovered":
			var slot: StringName = INTRO_SLOTS.get(int(view.kind),&"")
			if not slot.is_empty(): awakening_requested.emit(view.kind,view.identity,slot)
	queue_redraw()

static func bounds(viewport: Vector2) -> Rect2:
	# The floor legend ends at y=104. Leave both party cards and the chart
	# their existing gutters, including the compact window layout.
	var width := minf(430.0,maxf(120.0,viewport.x-432.0))
	return Rect2(Vector2((viewport.x-width)*.5,112.0),Vector2(width,58.0))

static func contour(kind: int, x: float) -> float:
	var taper := smoothstep(0.0,.10,minf(x,1.0-x))
	match kind:
		20: return lerpf(.22,1.0,taper)*(.91+.05*sin(x*39.0)+.04*sin(x*87.0))
		21: return lerpf(.28,.90,taper)+.10*sin(x*TAU*8.0)
		22: return lerpf(.42,.90,taper)+.035*cos(x*TAU*7.0)
		23: return lerpf(.13,.98,taper)*(.91+.09*cos(x*TAU*5.0))
	return taper

static func outline(r: Rect2,kind: int) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for side in [1.0,-1.0]:
		for i in 49:
			var x := float(i if side>0 else 48-i)/48.0
			poly.append(Vector2(r.position.x+x*r.size.x,r.get_center().y-side*r.size.y*.5*contour(kind,x)))
	return poly

static func clipped(poly: PackedVector2Array,edge: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var previous := poly[-1]
	for point in poly:
		if (point.x<=edge) != (previous.x<=edge):
			var intersection := previous.lerp(point,(edge-previous.x)/(point.x-previous.x))
			if result.is_empty() or not result[-1].is_equal_approx(intersection): result.append(intersection)
		if point.x<=edge and (result.is_empty() or not result[-1].is_equal_approx(point)): result.append(point)
		previous=point
	if result.size()>1 and result[0].is_equal_approx(result[-1]): result.remove_at(result.size()-1)
	return result

func loop_line(poly: PackedVector2Array,color: Color,width: float) -> void:
	var line := poly.duplicate()
	line.append(poly[0])
	draw_polyline(line,color,width,true)

func gradient(poly: PackedVector2Array,r: Rect2,bottom: Color,top: Color) -> void:
	if poly.size()<3: return
	var colors := PackedColorArray()
	for point in poly:
		colors.append(top.lerp(bottom,clampf((point.y-r.position.y)/r.size.y,0,1)))
	draw_polygon(poly,colors)

func petal(origin: Vector2, tip: Vector2, width: float, color: Color, rim: Color) -> void:
	var axis := tip-origin
	var normal := axis.normalized().orthogonal()*width
	var polygon := PackedVector2Array()
	for i in 13:
		var t := float(i)/12.0
		polygon.append(origin+axis*t+normal*sin(t*PI))
	for i in range(11,0,-1):
		var t := float(i)/12.0
		polygon.append(origin+axis*t-normal*sin(t*PI))
	draw_colored_polygon(polygon,color)
	loop_line(polygon,rim,1.0)
	draw_line(origin,origin.lerp(tip,.83),rim.darkened(.13),.8,true)

func ornaments(r: Rect2,kind: int,colors: Array) -> void:
	for side in [-1.0,1.0]:
		var at := Vector2(r.get_center().x+side*r.size.x*.48,r.get_center().y)
		var outward := Vector2(side,0)
		match kind:
			20:
				# Jagged overlapping bark tongues and amber-veined root tips.
				for i in 3:
					var root := at-Vector2(side*(25+i*8),0)
					var tip := at+outward*(18.0+i*3.0)+Vector2(0,(i-1)*15.0)
					petal(root,tip,5.3,colors[0].lightened(.10+i*.04),colors[1])
					draw_line(root.lerp(tip,.49),root.lerp(tip,.77),colors[3].darkened(.35),1,true)
			21:
				# Scalloped translucent membrane cells, without a hard shield rim.
				for i in 4:
					var cell := at+Vector2(side*(i%2)*8.0,(i/2.0-0.75)*15.0)
					draw_circle(cell,7.5,Color("#274a43"))
					draw_arc(cell,6.8,0,TAU,20,colors[1],1.2,true)
					draw_arc(cell-Vector2(1,1),3.7,.9,3.5,12,colors[4].darkened(.2),.9,true)
			22:
				# Pale curved hooks wrap the dark track like exposed ribs.
				for i in 4:
					var base := at-Vector2(side*i*12.0,0)
					for vertical in [-1.0,1.0]:
						var path := PackedVector2Array()
						for step in 14:
							var t := float(step)/13.0
							path.append(base+Vector2(side*(13*sin(t*PI)-5*t),vertical*(16.0-11.0*sin(t*PI*.9))))
						draw_polyline(path,colors[0],5.8,true)
						draw_polyline(path,colors[1].darkened(i*.065),3.3,true)
						draw_line(path[4],path[5],colors[4],1.0,true)
			23:
				# Layered pointed petals vent the luminous veins outward.
				for i in 5:
					var tip := at+Vector2(side*(19.0-absf(i-2)*5.0),(i-2)*9.8)
					petal(at-outward*(15+absf(i-2)*4.0),tip,6.7,colors[0].lightened(.13+i*.055),colors[1].lightened(.10))

func text_center(at: Vector2, label: String, font_size: int, available: float,color: Color) -> void:
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	font_size = mini(font_size,maxi(8,floori(font_size*available/maxf(wide,1))))
	wide = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var origin := at-Vector2(wide*.5,0)
	draw_string_outline(font,origin,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color("#100e11ee"))
	draw_string(font,origin,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _draw() -> void:
	if view.is_empty() or not visible: return
	var kind := int(view.kind)
	var colors: Array = PALETTES[kind]
	var area := bounds(size)
	var center := area.get_center().x
	var r := Rect2(area.position+Vector2(27,29),Vector2(area.size.x-54,24))
	var title := str(Catalog.get_kind(kind).name)
	text_center(Vector2(center,area.position.y+19),title,18,area.size.x-8,colors[4])
	var back := outline(r.grow(4.0),kind)
	draw_colored_polygon(back,colors[0])
	loop_line(back,colors[1],2.0)
	ornaments(r,kind,colors)
	var track := outline(r,kind)
	draw_colored_polygon(track,colors[0].darkened(.54))
	var fraction := clampf(float(view.hp)/float(view.maximum),0.0,1.0)
	var edge := r.position.x+r.size.x*fraction
	var filled := clipped(track,edge)
	gradient(filled,r,colors[2],colors[3])
	# Delicate surface marks remain within accepted fill, not the empty track.
	for i in range(1,mini(24,ceili(fraction*24))):
		var x := float(i)/24
		var a := Vector2(r.position.x+x*r.size.x,r.get_center().y)
		var b := a+Vector2(minf(5,edge-a.x),-contour(kind,x)*5.0)
		if kind==20: b=Vector2(minf(a.x+8.0,edge),a.y+sin(i*1.7)*2.5)
		if kind==21: b=Vector2(minf(a.x+9.0,edge),a.y+sin(i*1.1)*4.0)
		if kind==22: b.y=a.y+contour(kind,x)*5.0
		if kind==23: b.y=a.y+(1.0 if i%2==0 else -1.0)*contour(kind,x)*6.0
		if Geometry2D.is_point_in_polygon(a,track) and Geometry2D.is_point_in_polygon(b,track):
			draw_line(a,b,colors[3].lightened(.18),.8,true)
	loop_line(track,colors[1].darkened(.25),1.0)
	if fraction<1.0:
		var half := r.size.y*.5*contour(kind,fraction)
		draw_line(Vector2(edge,r.get_center().y-half),Vector2(edge,r.get_center().y+half),colors[4],1.5,true)
	text_center(Vector2(center,r.get_center().y+4),"%d / %d"%[view.hp,view.maximum],13,r.size.x-8,Color("#fff5df"))
