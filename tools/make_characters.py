"""Создаёт .tres ресурсы CharacterData для 7 героев и 4 NPC (внешность по фотографиям, меш male_base_mesh.glb)."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'resources/characters'
OUT.mkdir(parents=True, exist_ok=True)

CHARS = [
    # 1. Игорь: бордовый лонгслив, серые камуфляжные штаны, тёмные волосы с чёлкой
    dict(file='igor', character_id='igor', display_name='Игорь', subtitle='Терракотово-коричневый лонгслив · джинсы с серым камуфляжем',
         height_scale=0.91, shoulder_scale=1.00, skin_color='d6a184', hair_color='4a3220', top_color='9c4a2c',
         bottom_color='6c7075', accent_color='7a3a22', shoe_color='24252a', hair_style='short_fringe', outfit_style='longsleeve',
         accessories=['camo'], is_hero=True),
    # 2. Эльдар: чёрный бомбер с нашивками (флаг, эмблема, нарукавная), чёрная футболка, чёрные штаны, тёмные кудри
    dict(file='eldar', character_id='eldar', display_name='Эльдар', subtitle='Чёрный бомбер с нашивками · картонная коробка в руке',
         height_scale=0.92, shoulder_scale=1.02, skin_color='d2a280', hair_color='221a15', top_color='17181c',
         bottom_color='15161a', accent_color='2e3037', shoe_color='141518', hair_style='curly', outfit_style='bomber',
         accessories=['patches', 'tee_logo', 'box'], is_hero=True),
    # 3. ПГФ: синее худи на молнии с белым принтом «2020» и красным логотипом, серая футболка в вырезе, широкие тёмно-синие джинсы, коричневые ботинки, густая чёлка
    dict(file='pgf', character_id='pgf', display_name='ПГФ', subtitle='Тёмно-синее зип-худи с белым принтом · бежевая футболка · чёлка на глаза',
         height_scale=0.93, shoulder_scale=1.00, skin_color='d6a486', hair_color='5e4630', top_color='22365c',
         bottom_color='3c5878', accent_color='e8e8e6', shoe_color='6b4530', hair_style='shag_long', outfit_style='zip_hoodie',
         accessories=['zip', 'hoodie_print', 'hood_pull', 'jeans_wide', 'boots', 'undershirt'], is_hero=True),
    # 4. Дима: чёрная бейсболка с белым логотипом, бордовый лонгслив, тёмные брюки, лёгкая щетина на подбородке
    dict(file='dima', character_id='dima', display_name='Дима', subtitle='Тёмно-бордовый оверсайз-лонгслив · чёрная кепка с белой вышивкой',
         height_scale=0.93, shoulder_scale=1.02, skin_color='d4a183', hair_color='3a2a1c', top_color='5a2028',
         bottom_color='1e2126', accent_color='0f1115', shoe_color='1a1b1f', hair_style='cap_fringe', outfit_style='longsleeve',
         accessories=['cap', 'beard', 'oversize'], is_hero=True),
    # 5. Спартак: серая оверсайз-футболка, серые клетчатые шорты, длинные волосы с пробором, босиком
    dict(file='spartak', character_id='spartak', display_name='Спартак', subtitle='Русые волосы до плеч с пробором · серая футболка · клетчатые шорты · босиком',
         height_scale=0.92, shoulder_scale=0.92, skin_color='dcac8c', hair_color='9a7a52', top_color='989b9e',
         bottom_color='656a72', accent_color='4a4f58', shoe_color='dcac8c', hair_style='long_part', outfit_style='oversize_tee',
         accessories=['plaid', 'barefoot'], is_hero=True),
    # 6. Нарыч: чёрное худи с надетым капюшоном, тёмные штаны, тёмные кроссовки
    dict(file='narych', character_id='narych', display_name='Нарыч', subtitle='Чёрная зип-толстовка с капюшоном · лицо в тени · чёрные джинсы',
         height_scale=0.93, shoulder_scale=0.94, skin_color='d4a282', hair_color='2a2119', top_color='17181d',
         bottom_color='191b20', accent_color='2c2f36', shoe_color='15161a', hair_style='hood_up', outfit_style='hoodie',
         accessories=['hood_up', 'hood_pull', 'hoodie_pocket'], is_hero=True),
    # 7. Никита: чёрная оверсайз-футболка, тёмные шорты, волнистые тёмные волосы, босиком
    dict(file='nikita', character_id='nikita', display_name='Никита', subtitle='Длинные волнистые волосы до плеч · чёрная оверсайз-футболка · тёмно-синие шорты · босиком',
         height_scale=0.90, shoulder_scale=1.00, skin_color='d8aa8a', hair_color='3d2a20', top_color='15161a',
         bottom_color='202c47', accent_color='22242a', shoe_color='d8aa8a', hair_style='wavy', outfit_style='oversize_tee',
         accessories=['barefoot'], is_hero=True),
    # ---------- прохожие ----------
    dict(file='npc_pass1', character_id='npc_pass1', display_name='Прохожий', subtitle='Житель станицы',
         height_scale=0.95, shoulder_scale=1.00, skin_color='d29b7c', hair_color='3b2c22', top_color='3d566b',
         bottom_color='353f4d', accent_color='2c3a48', shoe_color='2b2622', hair_style='short_fringe', outfit_style='longsleeve',
         accessories=['crossbag'], is_hero=False),
    dict(file='npc_pass2', character_id='npc_pass2', display_name='Прохожая', subtitle='Жительница станицы',
         height_scale=0.89, shoulder_scale=0.93, skin_color='dfb191', hair_color='5a3a25', top_color='b49a7e',
         bottom_color='3b3f4c', accent_color='9a4a4a', shoe_color='3a2c28', hair_style='long_part', outfit_style='coat',
         accessories=['scarf'], is_hero=False),
    dict(file='npc_cossack', character_id='npc_cossack', display_name='Казак', subtitle='Потомственный казак',
         height_scale=0.98, shoulder_scale=1.03, skin_color='c08a65', hair_color='2a221d', top_color='2f4660',
         bottom_color='252930', accent_color='8b1f2b', shoe_color='1e1a18', hair_style='kubanka', outfit_style='longsleeve',
         accessories=['kubanka', 'mustache'], is_hero=False),
    dict(file='npc_schooler', character_id='npc_schooler', display_name='Школьник', subtitle='Ученик из центра',
         height_scale=0.84, shoulder_scale=0.92, skin_color='dba98a', hair_color='4e3622', top_color='35608a',
         bottom_color='2c3340', accent_color='e3a53a', shoe_color='d8d4cb', hair_style='shag', outfit_style='hoodie',
         accessories=['backpack', 'hood_pull'], is_hero=False),
]


def color(hexv):
    return f'Color({int(hexv[0:2],16)/255.0:.5f}, {int(hexv[2:4],16)/255.0:.5f}, {int(hexv[4:6],16)/255.0:.5f}, 1)'


def write_tres(c):
    acc = ', '.join(f'"{a}"' for a in c['accessories'])
    txt = f'''[gd_resource type="Resource" script_class="CharacterData" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/character_data.gd" id="1_char"]

[resource]
script = ExtResource("1_char")
character_id = "{c['character_id']}"
display_name = "{c['display_name']}"
subtitle = "{c['subtitle']}"
model_scene = null
model_note = "male_base_mesh.glb (56 костей Rigify) + vertex-color внешность (CharacterMeshBuilder)"
height_scale = {c['height_scale']}
shoulder_scale = {c['shoulder_scale']}
skin_color = {color(c['skin_color'])}
hair_color = {color(c['hair_color'])}
top_color = {color(c['top_color'])}
bottom_color = {color(c['bottom_color'])}
accent_color = {color(c['accent_color'])}
shoe_color = {color(c['shoe_color'])}
hair_style = "{c['hair_style']}"
outfit_style = "{c['outfit_style']}"
accessories = PackedStringArray({acc})
is_hero = {"true" if c['is_hero'] else "false"}
emote_names = PackedStringArray("joy", "sad", "angry", "surprise", "laugh", "greet", "dance", "bow")
'''
    (OUT / f"{c['file']}.tres").write_text(txt, encoding='utf-8')


for c in CHARS:
    write_tres(c)
valid = {c['file'] + '.tres' for c in CHARS}
for old in OUT.glob('*.tres'):
    if old.name not in valid:
        old.unlink()
        print('removed', old.name)
print('written', len(CHARS), 'characters')
