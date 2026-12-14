#!/usr/bin/env python3
"""Install the Android share receiver into the generated Flutter scaffold."""
from pathlib import Path
import re
import xml.etree.ElementTree as ET

ns = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', ns)
a = '{' + ns + '}'
base = Path('android/app/src/main')
manifest = base / 'AndroidManifest.xml'
target = base / 'kotlin/vn/hnl/hnl_zalo_manager/MainActivity.kt'
template = Path(__file__).with_name('MainActivity-share.kt').read_text(encoding='utf-8')
original = target.read_text(encoding='utf-8')
# Fail closed rather than replacing a customized native activity.
if original != template and not re.fullmatch(
        r'\s*package vn\.hnl\.hnl_zalo_manager\s+import io\.flutter\.embedding\.android\.FlutterActivity\s+class MainActivity\s*:\s*FlutterActivity\(\)\s*\{?\s*\}?\s*',
        original):
    raise SystemExit('FAIL: unexpected MainActivity; do not overwrite custom native code')
tree = ET.parse(manifest)
app = tree.getroot().find('application')
activities = [x for x in app.findall('activity') if x.get(a+'name') in
              ('.MainActivity', 'vn.hnl.hnl_zalo_manager.MainActivity')]
if len(activities) != 1:
    raise SystemExit('FAIL: expected one MainActivity')
activity = activities[0]
if activity.get(a+'exported') != 'true' or activity.get(a+'launchMode') != 'singleTop':
    raise SystemExit('FAIL: unexpected MainActivity launch settings')
for action in ('android.intent.action.SEND', 'android.intent.action.SEND_MULTIPLE'):
    existing = [f for f in activity.findall('intent-filter')
                if any(x.get(a+'name') == action for x in f.findall('action'))]
    if existing:
        if len(existing) != 1 or len(existing[0].findall('action')) != 1 or not any(
                x.get(a+'mimeType') == '*/*' for x in existing[0].findall('data')) or not any(
                x.get(a+'name') == 'android.intent.category.DEFAULT' for x in existing[0].findall('category')):
            raise SystemExit('FAIL: unexpected existing share filter')
        continue
    f = ET.SubElement(activity, 'intent-filter')
    ET.SubElement(f, 'action', {a+'name': action})
    ET.SubElement(f, 'category', {a+'name': 'android.intent.category.DEFAULT'})
    ET.SubElement(f, 'data', {a+'mimeType': '*/*'})
target.write_text(template, encoding='utf-8')
tree.write(manifest, encoding='utf-8', xml_declaration=True)
print('PASS: Android share receiver installed; no storage permission added')
