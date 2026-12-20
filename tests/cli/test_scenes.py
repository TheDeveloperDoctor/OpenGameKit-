from ogk.scenes import scan_scene

SCENE = '''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://main.gd" id="1"]
[ext_resource type="PackedScene" path="res://world.tscn" id="2_ab"]

[node name="Main" type="Node2D"]
script = ExtResource("1")

[node name="World" parent="." instance=ExtResource("2_ab")]

[node name="Label" type="Label" parent="World"]
text = "hi"
'''


def test_scan_scene(tmp_path):
    path = tmp_path / "main.tscn"
    path.write_text(SCENE)
    scene = scan_scene(path)
    assert scene.kind == "scene"
    assert [r.path for r in scene.resources] == ["res://main.gd", "res://world.tscn"]
    root = scene.root()
    assert root.name == "Main" and root.script == "res://main.gd"
    world = scene.nodes[1]
    assert world.instance == "res://world.tscn" and world.parent == "."
    assert scene.nodes[2].type == "Label" and scene.nodes[2].instance is None
