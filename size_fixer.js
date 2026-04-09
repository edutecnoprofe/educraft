const fs = require('fs');

const anims = [
    { name: 'Idle', label: 'Reposo' },
    { name: 'Walk', label: 'Andar' },
    { name: 'Jump', label: 'Saltar' },
    { name: 'Crouch', label: 'Agacharse' }
];

let out = `[gd_scene load_steps=5 format=3 uid="uid://cfa2e3jb1xjjy"]

[ext_resource type="Script" uid="uid://dr4dmxqduh3p0" path="res://main.gd" id="1_main"]
[ext_resource type="FontFile" uid="uid://plus_jakarta_bold" path="res://Assets/Fonts/PlusJakartaSans-Bold.ttf" id="2_font_bold"]
[ext_resource type="FontFile" uid="uid://plus_jakarta_reg" path="res://Assets/Fonts/PlusJakartaSans-Regular.ttf" id="3_font_reg"]
[ext_resource type="FontFile" uid="uid://be_vietnam_bold" path="res://Assets/Fonts/BeVietnamPro-SemiBold.ttf" id="4_font_vietnam"]

[node name="Main" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_main")

[node name="MarginContainer" type="MarginContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
theme_override_constants/margin_left = 20
theme_override_constants/margin_top = 20
theme_override_constants/margin_right = 20
theme_override_constants/margin_bottom = 20

[node name="VBox" type="VBoxContainer" parent="MarginContainer"]
layout_mode = 2
theme_override_constants/separation = 12

[node name="TopBar" type="HBoxContainer" parent="MarginContainer/VBox"]
custom_minimum_size = Vector2(0, 56)
layout_mode = 2
theme_override_constants/separation = 12

[node name="LblTitle" type="Label" parent="MarginContainer/VBox/TopBar"]
layout_mode = 2
size_flags_horizontal = 3
theme_override_fonts/font = ExtResource("4_font_vietnam")
theme_override_font_sizes/font_size = 28
text = "🎮 Spritesheet Viewer"

[node name="BtnTest" type="Button" parent="MarginContainer/VBox/TopBar"]
custom_minimum_size = Vector2(160, 44)
layout_mode = 2
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 14
disabled = true
text = "🎮 Probar Nivel"

[node name="TabContainer" type="TabContainer" parent="MarginContainer/VBox"]
layout_mode = 2
size_flags_vertical = 3
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_colors/font_selected_color = Color(0, 0, 0, 1)
theme_override_colors/font_unselected_color = Color(0.3, 0.3, 0.3, 1)
`;

for (let i = 0; i < anims.length; i++) {
    const anim = anims[i].name;
    const label = anims[i].label;
    
    out += `
[node name="${anim}" type="VBoxContainer" parent="MarginContainer/VBox/TabContainer"]
layout_mode = 2`;
    if (i !== 0) {
        out += `\nvisible = false`;
    }

    out += `

[node name="TopBar${anim}" type="HBoxContainer" parent="MarginContainer/VBox/TabContainer/${anim}"]
custom_minimum_size = Vector2(0, 56)
layout_mode = 2
theme_override_constants/separation = 10

[node name="BtnUpload${anim}" type="Button" parent="MarginContainer/VBox/TabContainer/${anim}/TopBar${anim}"]
custom_minimum_size = Vector2(180, 40)
layout_mode = 2
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 14
text = "Cargar ${label}"

[node name="Content${anim}" type="HBoxContainer" parent="MarginContainer/VBox/TabContainer/${anim}"]
layout_mode = 2
size_flags_vertical = 3
theme_override_constants/separation = 20

[node name="PanelSprites" type="VBoxContainer" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}"]
layout_mode = 2
size_flags_horizontal = 3
theme_override_constants/separation = 15

[node name="LabelSheet" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites"]
layout_mode = 2
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 13
text = "Spritesheet Completo"

[node name="PanelSheet" type="Panel" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites"]
custom_minimum_size = Vector2(0, 140)
layout_mode = 2
clip_contents = true

[node name="TextureSheet${anim}" type="TextureRect" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites/PanelSheet"]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
expand_mode = 1
stretch_mode = 5

[node name="HighlightRect${anim}" type="ColorRect" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites/PanelSheet/TextureSheet${anim}"]
visible = false
layout_mode = 1
color = Color(0.42, 0.39, 1, 0.35)

[node name="LabelAnim" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites"]
layout_mode = 2
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 13
text = "Previsualización Animada"

[node name="PanelAnim" type="Panel" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites"]
custom_minimum_size = Vector2(0, 140)
layout_mode = 2
clip_contents = true

[node name="AnimFrame${anim}" type="TextureRect" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites/PanelAnim"]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
expand_mode = 1
stretch_mode = 5

[node name="Spacer" type="Control" parent="MarginContainer/VBox/TabContainer/${anim}/Content${anim}/PanelSprites"]
layout_mode = 2
size_flags_vertical = 3

[node name="Controls${anim}" type="HBoxContainer" parent="MarginContainer/VBox/TabContainer/${anim}"]
custom_minimum_size = Vector2(0, 40)
layout_mode = 2
theme_override_constants/separation = 16

[node name="LblFPS${anim}" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}/Controls${anim}"]
layout_mode = 2
theme_override_fonts/font = ExtResource("3_font_reg")
theme_override_font_sizes/font_size = 14
text = "FPS: 8"
vertical_alignment = 1

[node name="SliderFPS${anim}" type="HSlider" parent="MarginContainer/VBox/TabContainer/${anim}/Controls${anim}"]
layout_mode = 2
size_flags_horizontal = 3
min_value = 1.0
max_value = 30.0
value = 8.0

[node name="InfoBar${anim}" type="HBoxContainer" parent="MarginContainer/VBox/TabContainer/${anim}"]
custom_minimum_size = Vector2(0, 50)
layout_mode = 2
theme_override_constants/separation = 4

[node name="LblDims${anim}" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}/InfoBar${anim}"]
layout_mode = 2
size_flags_horizontal = 3
theme_override_fonts/font = ExtResource("3_font_reg")
theme_override_font_sizes/font_size = 12
text = "Imagen: --"
horizontal_alignment = 1

[node name="LblFrame${anim}" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}/InfoBar${anim}"]
layout_mode = 2
size_flags_horizontal = 3
theme_override_fonts/font = ExtResource("3_font_reg")
theme_override_font_sizes/font_size = 12
text = "Frame: --"
horizontal_alignment = 1

[node name="LblCount${anim}" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}/InfoBar${anim}"]
layout_mode = 2
size_flags_horizontal = 3
theme_override_fonts/font = ExtResource("3_font_reg")
theme_override_font_sizes/font_size = 12
text = "Nº Frames: --"
horizontal_alignment = 1

[node name="LblCurrent${anim}" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}/InfoBar${anim}"]
layout_mode = 2
size_flags_horizontal = 3
theme_override_fonts/font = ExtResource("3_font_reg")
theme_override_font_sizes/font_size = 12
text = "Actual: --"
horizontal_alignment = 1

[node name="LblAdvice${anim}" type="Label" parent="MarginContainer/VBox/TabContainer/${anim}"]
visible = false
layout_mode = 2
theme_override_fonts/font = ExtResource("3_font_reg")
theme_override_font_sizes/font_size = 14
autowrap_mode = 3
`;
}

fs.writeFileSync('main.tscn', out);
