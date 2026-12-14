#!/usr/bin/env python3
"""Offline scaffold and safety-contract tests; not Android runtime tests."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
PATCH = ROOT / 'scripts/prepare_zalo_share.py'
TEMPLATE = (ROOT / 'scripts/MainActivity-share.kt').read_text()
DART = (ROOT / 'lib/main.dart').read_text()
A = '{http://schemas.android.com/apk/res/android}'
XML = """<manifest xmlns:android="http://schemas.android.com/apk/res/android">
<application android:allowBackup="false"><activity android:name=".MainActivity"
android:exported="true" android:launchMode="singleTop"><intent-filter>
<action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/>
</intent-filter></activity></application></manifest>"""
BASE = "package vn.hnl.hnl_zalo_manager\n\nimport io.flutter.embedding.android.FlutterActivity\n\nclass MainActivity : FlutterActivity()\n"

class ShareScaffold(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.manifest = self.root / 'android/app/src/main/AndroidManifest.xml'
        self.kt = self.manifest.parent / 'kotlin/vn/hnl/hnl_zalo_manager/MainActivity.kt'
        self.kt.parent.mkdir(parents=True)
        self.manifest.write_text(XML)
        self.kt.write_text(BASE)

    def run_patch(self):
        return subprocess.run([sys.executable, str(PATCH)], cwd=self.root,
                              capture_output=True, text=True)

    def test_install_and_repeat(self):
        self.assertEqual(self.run_patch().returncode, 0)
        first = self.manifest.read_bytes()
        self.assertEqual(self.run_patch().returncode, 0)
        self.assertEqual(first, self.manifest.read_bytes())
        self.assertEqual(self.kt.read_text(), TEMPLATE)
        tree = ET.parse(self.manifest).getroot()
        self.assertEqual(tree.findall('uses-permission'), [])
        app = tree.find('application')
        self.assertEqual(app.get(A+'allowBackup'), 'false')
        self.assertEqual([n.get(A+'name') for n in app.findall('activity/intent-filter/action')],
                         ['android.intent.action.MAIN','android.intent.action.SEND','android.intent.action.SEND_MULTIPLE'])
        self.assertEqual([n.get(A+'mimeType') for n in app.findall('activity/intent-filter/data')], ['*/*','*/*'])

    def test_refuse_custom_activity(self):
        self.kt.write_text(BASE + '// custom\n')
        self.assertNotEqual(self.run_patch().returncode, 0)
        self.assertTrue(self.kt.read_text().endswith('// custom\n'))
        self.assertEqual(self.manifest.read_text(), XML)

    def test_refuse_wrong_launch_mode(self):
        self.manifest.write_text(XML.replace('singleTop', 'standard'))
        self.assertNotEqual(self.run_patch().returncode, 0)
        self.assertEqual(self.kt.read_text(), BASE)

    def test_refuse_conflicting_filter(self):
        self.manifest.write_text(XML.replace('android.intent.action.MAIN', 'android.intent.action.SEND'))
        self.assertNotEqual(self.run_patch().returncode, 0)
        self.assertEqual(self.kt.read_text(), BASE)

class SafetyContracts(unittest.TestCase):
    def test_grant_only(self):
        self.assertIn('uri.scheme != "content"', TEMPLATE)
        self.assertIn('checkUriPermission(uri', TEMPLATE)
        self.assertIn('FLAG_GRANT_READ_URI_PERMISSION', TEMPLATE)
        self.assertNotIn('takePersistableUriPermission', TEMPLATE)

    def test_staging_private_atomic_bounded(self):
        self.assertIn('File(filesDir, "hnl_share_inbox")', TEMPLATE)
        self.assertIn('UUID.randomUUID()', TEMPLATE)
        self.assertIn('if (total > limit)', TEMPLATE)
        self.assertIn('MAX_ITEMS = 20', TEMPLATE)
        self.assertIn('pending.renameTo(File(inbox, id))', TEMPLATE)
        self.assertIn('uuidPattern.matches(it.name)', TEMPLATE)
        self.assertIn('input.use { stage(name, it) }', TEMPLATE)

    def test_no_auto_upload(self):
        self.assertNotIn('driveApi', TEMPLATE)
        before = DART[DART.index('Future<void> refreshInbox'):DART.index('Future<void> backupShared')]
        self.assertNotIn('pickAndBackup', before)
        backup = DART[DART.index('Future<void> backupShared'):DART.index('Future<void> discardShared')]
        self.assertIn('approved != true', backup)
        self.assertIn('account?.email != targetEmail', backup)
        self.assertIn('approvedGroup: chosenGroup', backup)
        self.assertIn('(approvedGroup ?? group).trim()', DART)

    def test_discard_explicit_and_bounded(self):
        self.assertIn('uuidPattern.matches(it)', TEMPLATE)
        self.assertIn('File(inbox, id as String)', TEMPLATE)
        self.assertIn('approved != true', DART[DART.index('Future<void> discardShared'):DART.index('// Never restore')])
        self.assertNotIn('contentResolver.delete', TEMPLATE)

    def test_cold_warm_and_multiple(self):
        for key in ['onCreate(savedInstanceState:', 'onNewIntent(intent:', 'ACTION_SEND_MULTIPLE',
                    'EXTRA_STREAM','clipData','EXTRA_TEXT','MAX_TEXT']:
            self.assertIn(key, TEMPLATE)

if __name__ == '__main__':
    unittest.main(verbosity=2)
