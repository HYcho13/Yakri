import unittest
from PIL import Image
from build_reviews import margin_box

class CropMarginTest(unittest.TestCase):
    def test_transparent_margin_preserves_visible_pixels(self):
        image = Image.new('RGBA', (100, 80), (0, 0, 0, 0))
        image.paste((255, 255, 255, 255), (20, 20, 60, 50))
        self.assertEqual(margin_box(image), [12, 12, 68, 58])
    def test_content_and_margin_are_preserved(self):
        image = Image.new('RGB', (100, 80), 'white')
        image.paste('black', (20, 20, 60, 50))
        self.assertEqual(margin_box(image), [12, 12, 68, 58])

    def test_edge_content_is_not_cut(self):
        image = Image.new('RGB', (30, 20), 'black')
        self.assertEqual(margin_box(image), [0, 0, 30, 20])

if __name__ == '__main__':
    unittest.main()
