#!/usr/bin/env python3
"""Builds Localizable.xcstrings and InfoPlist.xcstrings from per-language JSON files.

  tools/l10n/merge.py <dir with tr_<lang>.json>

Each file maps the English key to a string, or to {"one": ..., "other": ...} for plurals.
Keys already in the catalog keep their other languages; a language in the input replaces that language.
"""
import json, os, sys

ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
CAT = os.path.join(ROOT, 'Tegami/Resources/Localizable.xcstrings')
INFO = os.path.join(ROOT, 'Tegami/Resources/InfoPlist.xcstrings')
PLIST = {
    'Tegami uses the camera to scan a letter so it can explain it to you.': 'NSCameraUsageDescription',
    'Tegami adds the deadline from your letter to your calendar.': 'NSCalendarsWriteOnlyAccessUsageDescription',
}

def unit(v):
    return {'stringUnit': {'state': 'translated', 'value': v}}

def entry(v):
    if isinstance(v, dict):
        return {'variations': {'plural': {k: unit(x) for k, x in v.items()}}}
    return unit(v)

def load(path):
    if os.path.exists(path):
        with open(path) as f:
            return json.load(f)
    return {'sourceLanguage': 'en', 'strings': {}, 'version': '1.0'}

src = sys.argv[1]
cat, info = load(CAT), load(INFO)
# InfoPlist keys are names, not English text: without an "en" value Xcode ships the key name itself.
for text, key in PLIST.items():
    info['strings'].setdefault(key, {}).setdefault('localizations', {})['en'] = unit(text)
for name in sorted(os.listdir(src)):
    if not (name.startswith('tr_') and name.endswith('.json')):
        continue
    lang = name[3:-5]
    with open(os.path.join(src, name)) as f:
        tr = json.load(f)
    for key, value in tr.items():
        if key in PLIST:
            info['strings'].setdefault(PLIST[key], {}).setdefault('localizations', {})[lang] = entry(value)
            info['strings'][PLIST[key]]['extractionState'] = 'manual'
        else:
            cat['strings'].setdefault(key, {}).setdefault('localizations', {})[lang] = entry(value)
    print(lang, len(tr))

for path, data in ((CAT, cat), (INFO, info)):
    with open(path, 'w') as f:
        json.dump(data, f, ensure_ascii=False, indent=2, sort_keys=True)
        f.write('\n')
