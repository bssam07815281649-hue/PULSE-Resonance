extends SceneTree
# Run with an isolated XDG_DATA_HOME and an actual display.
var game
var output
func _initialize():call_deferred("run")

func capture(name):
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png(output.path_join(name+".png"))

func run():
	output=OS.get_environment("PULSE_CAPTURE_DIR")
	if output.is_empty():quit(2);return
	DirAccess.make_dir_recursive_absolute(output)
	game=load("res://main.tscn").instantiate()
	game.profile_path="user://qa-"+str(Time.get_ticks_usec())+".json"
	root.add_child(game)
	await process_frame
	game.data.arabic=true
	game.data.sound=false
	game.data.music=0
	game.rng.seed=117
	game.go("menu")
	await capture("menu-ar")
	game.start_game("campaign",0,1,true)
	while game.r.hits<7:
		game._process(1./120)
		if game.r.guard<=0 and game.r.distance(game.r.t,game.r.target)<game.r.hit_width()*.12:game.play_tap()
	await capture("play-ar")
	game.start_game("campaign",3,20,true)
	await capture("boss-ar")
	game.gallery=15
	game.go("shop")
	await capture("gallery-ar")
	game.data.arabic=false
	game.data.theme=2
	game.go("settings")
	await capture("settings-en")
	game.go("menu")
	await capture("menu-en")
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(game.profile_path+suffix):DirAccess.remove_absolute(game.profile_path+suffix)
	game.free()
	quit()
