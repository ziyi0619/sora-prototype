"""Makes the static font files the app bundles, from the Google Fonts variable fonts.

Manrope Bold/ExtraBold and DM Sans Regular/Medium/SemiBold/Bold (optical size 14, the
named instances Figma uses). Run: python tools/make_fonts.py <Manrope-VF.ttf> <DMSans-VF.ttf> <out dir>
"""
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

def make(src, out, family, style, ps, coords, weight):
    font = TTFont(src)
    inst = instantiateVariableFont(font, coords, inplace=False, updateFontNames=False)
    name = inst['name']
    for rec in list(name.names):
        if rec.nameID in (1, 2, 3, 4, 6, 16, 17, 25):
            name.removeNames(nameID=rec.nameID)
    full = f'{family} {style}'
    for nid, val in ((1, family if style in ('Regular', 'Bold') else full), (2, style if style in ('Regular', 'Bold') else 'Regular'),
                     (3, f'{ps};SORA'), (4, full), (6, ps), (16, family), (17, style)):
        name.setName(val, nid, 3, 1, 0x409)
        name.setName(val, nid, 1, 0, 0)
    inst['OS/2'].usWeightClass = weight
    if 'STAT' in inst: del inst['STAT']
    inst.save(f'{out}/{ps}.ttf')
    print('wrote', ps)

manrope, dmsans, out = sys.argv[1:4]
make(manrope, out, 'Manrope', 'Bold', 'Manrope-Bold', {'wght': 700}, 700)
make(manrope, out, 'Manrope', 'ExtraBold', 'Manrope-ExtraBold', {'wght': 800}, 800)
for style, w in (('Regular', 400), ('Medium', 500), ('SemiBold', 600), ('Bold', 700)):
    make(dmsans, out, 'DM Sans', style, f'DMSans-{style}', {'wght': w, 'opsz': 14}, w)
