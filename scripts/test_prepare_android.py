#!/usr/bin/env python3
"""Offline tests for safe and repeatable Android manifest setup."""
from pathlib import Path
import tempfile
import subprocess
import sys
import xml.etree.ElementTree as ET

SCRIPT = Path(__file__).with_name('prepare_android.py')
XML = """<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application android:label="old"><activity android:name=".MainActivity" /></application></manifest>"""
with tempfile.TemporaryDirectory() as temp:
    root = Path(temp)
    manifest = root / 'android/app/src/main/AndroidManifest.xml'
    manifest.parent.mkdir(parents=True)
    manifest.write_text(XML)
    sample = root / 'test/widget_test.dart'
    sample.parent.mkdir(parents=True)
    sample.write_text('testWidgets(\'Counter increments smoke test\', (_) { const MyApp(); });')
    for _ in range(2):
        subprocess.run([sys.executable, str(SCRIPT)], cwd=root, check=True, capture_output=True)
    tree = ET.parse(manifest).getroot()
    ns = '{http://schemas.android.com/apk/res/android}'
    assert [p.get(ns + 'name') for p in tree.findall('uses-permission')].count('android.permission.INTERNET') == 1
    assert tree.find('application').get(ns + 'label') == 'HNL Zalo Manager Pro'
    assert tree.find('application').get(ns + 'allowBackup') == 'false'
    assert tree.find('application').get(ns + 'fullBackupContent') == 'false'
    assert not sample.exists(), 'Generated MyApp test should be removed'
print('PASS: manifest patch + idempotency (2 runs)')
