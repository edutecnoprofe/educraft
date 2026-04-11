import sys

with open('main.tscn', 'r', encoding='utf-8') as f:
    content = f.read()

target = """[node name="BtnExpandTop" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls"]
custom_minimum_size = Vector2(40, 30)
layout_mode = 2
text = "+ Arr"

[node name="BtnExpandBottom" type="Button" parent="MarginContainer/VBox/TabContainer/Plataformas/HSplitPlataformas/PanelEditor/HBoxControls"]
custom_minimum_size = Vector2(40, 30)
layout_mode = 2
text = "+ Aba"

"""

# It might have CRLF
if target not in content:
    target = target.replace('\n', '\r\n')

if target in content:
    content = content.replace(target, '')
    print("Replaced!")
else:
    print("Not found either.")

with open('main.tscn', 'w', encoding='utf-8') as f:
    f.write(content)
