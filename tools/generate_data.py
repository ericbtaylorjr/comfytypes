#!/usr/bin/env python3
# Rebuilds Data.lua. Download AreaTable.csv and AreaGroupMember.csv from
# https://wago.tools/db2/<table>/csv?build=<build> into one folder, then:
#   python3 tools/generate_data.py <csv folder> Data.lua
# Update the build number in the header line below to match.
import csv, sys
d, out = sys.argv[1], sys.argv[2]
# AreaGroupMember groups that are terrain kinds (WoWSims sim/core/spelldata/area.go)
KINDS = {9161:'Forest / Grassland', 9165:'Mountainous', 9164:'Snowy', 9097:'Desert', 9162:'Swamp',
         9163:'Wasteland', 9202:'Haunted', 9324:'Cavernous', 9326:'Stronghold / City', 9203:'Volcanic'}
rows = lambda n: list(csv.DictReader(open(f'{d}/{n}.csv', encoding='utf-8-sig')))
kinds = {}
for m in rows('AreaGroupMember'):
    g = int(m['AreaGroupID'])
    if g in KINDS: kinds.setdefault(int(m['AreaID']), set()).add(KINDS[g])
areas = rows('AreaTable')
with open(out, 'w') as f:
    f.write('-- Generated from the game tables AreaTable and AreaGroupMember, build 1.60.1.71542.\n')
    f.write('-- [areaID] = { map id, parent area id, biome, ... }\n')
    f.write('local _, ns = ...\nns.areas = {\n')
    for a in sorted(areas, key=lambda a: int(a['ID'])):
        i = int(a['ID'])
        k = ''.join(f',"{x}"' for x in sorted(kinds.get(i, ())))
        f.write(f"[{i}]={{{a['ContinentID']},{a['ParentAreaID']}{k}}},\n")
    f.write('}\n')
print(len(areas), 'areas,', len(kinds), 'with biomes')
