import unittest
from download_samples import missing_blob_robots
class BlobRobotsTest(unittest.TestCase):
    def test_specific_missing_path_error_only(self):
        body=b'<Code>OutOfRangeInput</Code>'
        self.assertTrue(missing_blob_robots('https://cellphhomeblob.blob.core.windows.net',400,body))
        self.assertFalse(missing_blob_robots('https://example.com',400,body))
        self.assertFalse(missing_blob_robots('https://cellphhomeblob.blob.core.windows.net',403,body))
        self.assertFalse(missing_blob_robots('https://cellphhomeblob.blob.core.windows.net',400,b'<Code>AuthorizationFailure</Code>'))
