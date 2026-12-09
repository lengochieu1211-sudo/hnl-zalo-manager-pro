#!/usr/bin/env python3
"""Idempotent manifest setup after `flutter create --platforms=android ...`."""
from pathlib import Path
import xml.etree.ElementTree as ET

manifest = Path('android/app/src/main/AndroidManifest.xml')
if not manifest.exists():
    raise SystemExit('FAIL: Flutter Android scaffold is missing. Run flutter create first.')
ns = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', ns)
xml = ET.parse(manifest)
root = xml.getroot()
if root.tag != 'manifest':
    raise SystemExit('FAIL: unexpected manifest structure')
permission = 'android.permission.INTERNET'
if not any(el.attrib.get('{' + ns + '}name') == permission for el in root.findall('uses-permission')):
    internet = ET.Element('uses-permission', {'{' + ns + '}name': permission})
    root.insert(0, internet)
app = root.find('application')
if app is None:
    raise SystemExit('FAIL: manifest missing application')
app.set('{' + ns + '}label', 'HNL Zalo Manager Pro')
# Do not silently include restored (unencrypted) Zalo files in Android Auto Backup.
# This controls Android backup of the app's private files, not HNL's explicit Drive backup.
app.set('{' + ns + '}allowBackup', 'false')
app.set('{' + ns + '}fullBackupContent', 'false')
xml.write(manifest, encoding='utf-8', xml_declaration=True)
# Flutter may create its default MyApp test even when this project already has tests.
# Remove ONLY that generated sample, because the actual app class is HnlApp.
sample = Path('test/widget_test.dart')
if sample.exists():
    sample_text = sample.read_text(encoding='utf-8')
    if 'MyApp' in sample_text and 'Counter increments smoke test' in sample_text:
        sample.unlink()
print('PASS: Android INTERNET permission, app label, and sample-test cleanup ready.')
