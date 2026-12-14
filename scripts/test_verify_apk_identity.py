import unittest
from verify_apk_identity import verify

SHA1 = 'ab' * 20
CERT = f'Signer #1 certificate SHA-256 digest: {"cd" * 32}\nSigner #1 certificate SHA-1 digest: {SHA1}\n'
BADGING = "package: name='vn.hnl.hnl_zalo_manager' versionCode='9'\n"

class TestApkIdentity(unittest.TestCase):
    def test_match(self):
        self.assertEqual(verify(CERT, BADGING, ':'.join(['AB'] * 20)), SHA1)
    def test_demo(self):
        self.assertEqual(verify(CERT, BADGING), SHA1)
    def test_wrong_package(self):
        with self.assertRaises(ValueError): verify(CERT, BADGING.replace('vn.hnl.', 'other.'))
    def test_wrong_sha(self):
        with self.assertRaises(ValueError): verify(CERT, BADGING, 'ef' * 20)
    def test_bad_sha(self):
        with self.assertRaises(ValueError): verify(CERT, BADGING, 'invalid')
    def test_missing_certs(self):
        with self.assertRaises(ValueError): verify('', BADGING)
    def test_multiple_signers(self):
        with self.assertRaises(ValueError): verify(CERT + CERT.replace('#1', '#2'), BADGING)
    def test_missing_package(self):
        with self.assertRaises(ValueError): verify(CERT, '')

if __name__ == '__main__': unittest.main(verbosity=2)
