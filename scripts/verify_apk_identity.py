#!/usr/bin/env python3
"""Validate package and signing identity from apksigner and aapt output."""
import re
import sys
from pathlib import Path

PACKAGE = 'vn.hnl.hnl_zalo_manager'

def normalize_sha1(value):
    clean = value.replace(':', '').lower()
    if not re.fullmatch(r'[0-9a-f]{40}', clean):
        raise ValueError('Invalid SHA-1')
    return clean

def verify(certs, badging, expected=''):
    package = re.findall(r"^package: name='([^']+)'", badging, re.M)
    if package != [PACKAGE]:
        raise ValueError('Unexpected or missing APK package')
    sha1 = re.findall(r'^Signer #\d+ certificate SHA-1 digest: ([0-9a-fA-F:]+)\s*$', certs, re.M)
    sha256 = re.findall(r'^Signer #\d+ certificate SHA-256 digest: ([0-9a-fA-F:]+)\s*$', certs, re.M)
    if len(sha1) != 1 or len(sha256) != 1 or not re.fullmatch(r'[0-9a-fA-F]{64}', sha256[0].replace(':', '')):
        raise ValueError('Expected one signer with SHA-1 and SHA-256')
    actual = normalize_sha1(sha1[0])
    if expected and actual != normalize_sha1(expected):
        raise ValueError('APK signing certificate SHA-1 mismatch')
    return actual

if __name__ == '__main__':
    try:
        if len(sys.argv) != 4:
            raise ValueError('Usage: verify_apk_identity.py certs.txt badging.txt expected_sha1')
        actual = verify(Path(sys.argv[1]).read_text(), Path(sys.argv[2]).read_text(), sys.argv[3])
        print(f'PASS: {PACKAGE}, APK certificate SHA-1={actual}')
    except (ValueError, OSError) as exc:
        raise SystemExit(f'FAIL: {exc}')
