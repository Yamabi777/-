extends SceneTree
func _init():
    var a = PackedVector2Array([Vector2(0,0),Vector2(100,0),Vector2(100,100),Vector2(0,100)])
    var b = PackedVector2Array([Vector2(40,40),Vector2(60,40),Vector2(60,60),Vector2(40,60)])
    var res = Geometry2D.clip_polygons(a,b)
    print("clip inner: count=", res.size())
    for i in res.size():
        print(i, " n=", res[i].size(), " tri=", Geometry2D.triangulate_polygon(res[i]).size(), " pts=", res[i].slice(0, min(8,res[i].size())))
    var c = PackedVector2Array([Vector2(30,-20),Vector2(50,30),Vector2(70,110),Vector2(20,50)])
    var res2 = Geometry2D.clip_polygons(a,c)
    print("clip crossing: count=", res2.size())
    for i in res2.size():
        print(i, " n=", res2[i].size(), " tri=", Geometry2D.triangulate_polygon(res2[i]).size())
    var off = Geometry2D.offset_polygon(b, 10.0, Geometry2D.JOIN_MITER)
    print("offset: count=", off.size(), " n=", off[0].size() if off.size()>0 else 0)
    quit()
