extends Node2D
## Commands drive Godot's 2D renderer as well as the optional headless review tool.
var host
var font
var commands: Array = []
func attach(world):
	host=world
	font=load("res://fonts/NotoSansHebrew-Bold.ttf")
	font.fallbacks=[load("res://fonts/NotoSans-Bold.ttf")]
func _draw():
	for a in commands:
		if a[0]=="$":
			draw_string(font,Vector2(a[2]-a[5]*.5,a[3]+a[4]*.32),a[1],HORIZONTAL_ALIGNMENT_CENTER,a[5],a[4],Color(a[6]),3,TextServer.DIRECTION_RTL)
		else:
			draw_set_transform(Vector2(a[1],a[2]),a[6])
			draw_texture_rect(host.assets[a[0]],Rect2(-a[3]/2.0,-a[4]/2.0,a[3],a[4]),false,Color(1,1,1,a[5]))
			draw_set_transform(Vector2.ZERO,0)
