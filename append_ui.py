import io

snippet = """
[node name="Plataformas" type="VBoxContainer" parent="MarginContainer/VBox/TabContainer"]
layout_mode = 2
visible = false
theme_override_constants/separation = 16

[node name="LblTitlePlataformas" type="Label" parent="MarginContainer/VBox/TabContainer/Plataformas"]
layout_mode = 2
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 16
text = "🛠️ Diseño de Plataformas"

[node name="LblHintPlataformas" type="Label" parent="MarginContainer/VBox/TabContainer/Plataformas"]
layout_mode = 2
theme_override_fonts/font = ExtResource("3_font_reg")
theme_override_font_sizes/font_size = 12
text = "Sube un tile 3x3 cuadrado y dibuja tu nivel."

[node name="TopBarPlataformas" type="HBoxContainer" parent="MarginContainer/VBox/TabContainer/Plataformas"]
custom_minimum_size = Vector2(0, 48)
layout_mode = 2
theme_override_constants/separation = 12

[node name="BtnUploadPlatform" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/TopBarPlataformas"]
custom_minimum_size = Vector2(160, 40)
layout_mode = 2
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 14
text = "📂 Cargar Textura"

[node name="Spacer" type="Control" parent="MarginContainer/VBox/TabContainer/Plataformas/TopBarPlataformas"]
layout_mode = 2
size_flags_horizontal = 3

[node name="BtnClearMap" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/TopBarPlataformas"]
custom_minimum_size = Vector2(120, 40)
layout_mode = 2
theme_override_colors/font_color = Color(1, 0.4, 0.4, 1)
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 14
text = "🧹 Borrar Todo"

[node name="HSplitPlataformas" type="HSplitContainer" parent="MarginContainer/VBox/TabContainer/Plataformas"]
layout_mode = 2
size_flags_vertical = 3

[node name="PanelTileset" type="VBoxContainer" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas"]
layout_mode = 2
size_flags_horizontal = 3
size_flags_stretch_ratio = 0.3
theme_override_constants/separation = 10

[node name="LblTileset" type="Label" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelTileset"]
layout_mode = 2
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 13
text = "Tileset Cargado (3x3)"

[node name="PanelTex" type="Panel" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelTileset"]
custom_minimum_size = Vector2(120, 120)
layout_mode = 2
clip_contents = true

[node name="TexTileset" type="TextureRect" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelTileset/PanelTex"]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
expand_mode = 1
stretch_mode = 5

[node name="GridLines" type="Control" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelTileset/PanelTex/TexTileset"]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="PanelEditor" type="VBoxContainer" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas"]
layout_mode = 2
size_flags_horizontal = 3
size_flags_stretch_ratio = 1.2
theme_override_constants/separation = 10

[node name="HBoxControls" type="HBoxContainer" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor"]
layout_mode = 2

[node name="LblEditor" type="Label" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls"]
layout_mode = 2
size_flags_horizontal = 3
theme_override_fonts/font = ExtResource("2_font_bold")
theme_override_font_sizes/font_size = 13
text = "Editor de Nivel (Click: Pintar | Click Der: Borrar | Inicio: I)"

[node name="BtnExpandTop" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls"]
custom_minimum_size = Vector2(40, 30)
layout_mode = 2
text = "+ Arr"

[node name="BtnExpandBottom" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls"]
custom_minimum_size = Vector2(40, 30)
layout_mode = 2
text = "+ Aba"

[node name="BtnExpandLeft" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls"]
custom_minimum_size = Vector2(40, 30)
layout_mode = 2
text = "+ Izq"

[node name="BtnExpandRight" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls"]
custom_minimum_size = Vector2(40, 30)
layout_mode = 2
text = "+ Der"

[node name="ScrollEditor" type="ScrollContainer" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor"]
layout_mode = 2
size_flags_vertical = 3

[node name="MapCanvas" type="Control" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/ScrollEditor"]
custom_minimum_size = Vector2(1000, 800)
layout_mode = 2
"""

with io.open('main.tscn', 'a', encoding='utf-8') as f:
    f.write('\n' + snippet)
print('Appended successfully')
