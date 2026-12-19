extends SceneTree
func _init():
    call_deferred("_run")
func _run():
    var t0 = Time.get_ticks_msec()
    var w = WorldBuilder.new()
    root.add_child(w)
    print("BUILD start")
    w.build_all(Callable(self, "_progress"))
    print("BUILD done ms=", Time.get_ticks_msec() - t0, " chunks=", w.chunks.size(), " lamps=", w.lamps.size(), " signs=", w.sign_labels.size())
    print("ENTR nodes=", w.enterable_nodes.size(), " parked=", w.parked_spots.size(), " windows=", w.window_transforms.size())
    for i in 61:
        await process_frame
    print("frames ok; lights=", w.lamps.size())
    quit()
func _progress(frac, label):
    print("PROGRESS ", int(frac*100), " ", label, " t=", Time.get_ticks_msec())
