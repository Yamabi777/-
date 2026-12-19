extends SceneTree
func _init():
    call_deferred("_run")
func _run():
    print("RUN char test")
    var rig = CharacterRig.new()
    root.add_child(rig)
    var data = load("res://resources/characters/igor.tres")
    print("data ", data, " name ", data.display_name if data else "null")
    rig.setup(data, true)
    print("rig ready ", rig.is_ready_rig, " bones ", rig.skeleton.get_bone_count(), " state ", rig.state)
    var mi: MeshInstance3D = rig.visual.find_child("mesh", true, false) as MeshInstance3D
    if mi != null and mi.mesh != null:
        var arr: Array = mi.mesh.surface_get_arrays(0)
        print("MESH verts=", arr[Mesh.ARRAY_VERTEX].size(), " tris=", arr[Mesh.ARRAY_INDEX].size() / 3, " colors=", arr[Mesh.ARRAY_COLOR].size() if arr[Mesh.ARRAY_COLOR] != null else 0, " surfaces=", mi.mesh.get_surface_count())
    await create_timer(0.5).timeout
    print("IDLE spine=", rig.get_bone_rotation_deg("spine"), " upper_arm.L=", rig.get_bone_rotation_deg("upper_arm.L"), " shin.L=", rig.get_bone_rotation_deg("shin.L"))
    rig.set_air_state(false)
    await create_timer(0.25).timeout
    print("JUMP state=", rig.state, " upper_arm.L=", rig.get_bone_rotation_deg("upper_arm.L"), " thigh.L=", rig.get_bone_rotation_deg("thigh.L"))
    rig.on_land()
    await create_timer(0.12).timeout
    print("LAND state=", rig.state, " spinePos=", rig.skeleton.get_bone_pose_position(rig.skeleton.find_bone("spine")), " shin.L=", rig.get_bone_rotation_deg("shin.L"))
    await create_timer(0.4).timeout
    rig.set_locomotion(2.0, true, 0.0)
    await create_timer(0.3).timeout
    print("WALK state=", rig.state, " upper_arm.L=", rig.get_bone_rotation_deg("upper_arm.L"), " upper_arm.R=", rig.get_bone_rotation_deg("upper_arm.R"), " thigh.L=", rig.get_bone_rotation_deg("thigh.L"))
    rig.set_locomotion(5.0, true, 0.0)
    await create_timer(0.3).timeout
    print("RUN state=", rig.state, " upper_arm.L=", rig.get_bone_rotation_deg("upper_arm.L"), " thigh.L=", rig.get_bone_rotation_deg("thigh.L"))
    rig.set_locomotion(0.0, true, 0.0)
    await create_timer(0.3).timeout
    print("EMOTE joy=", rig.play_emotion("joy"), " state=", rig.state)
    await create_timer(0.8).timeout
    print("EMOTE state=", rig.state, " bubble=", rig.bubble.visible, " expr=", rig.face_expr, " upper_arm.L=", rig.get_bone_rotation_deg("upper_arm.L"))
    rig.cancel_emotion()
    print("CANCEL state=", rig.state, " active=", rig.emotion_active, " bubble=", rig.bubble.visible)
    await create_timer(0.3).timeout
    rig.set_seated(true)
    await create_timer(0.4).timeout
    print("SEATED=", rig.seated, " state=", rig.state, " visual_pos=", rig.visual.position)
    rig.set_seated(false)
    await create_timer(0.3).timeout
    print("AFTER CANCEL state=", rig.state, " seated=", rig.seated, " visual_pos=", rig.visual.position)
    quit()
