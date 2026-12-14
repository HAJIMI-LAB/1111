"""Run with the project Python interpreter."""
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image

from preprocess_heightmap import pad_world, process_single_heightmap
from project_world import KINDS, project


class WorldTests(unittest.TestCase):
    def test_padding(self):
        for h, w in [(15, 5), (23, 23), (10, 20), (7, 31), (4, 27)]:
            grid = np.arange(1, h*w+1, dtype=np.uint16).reshape(h,w)
            world = pad_world(grid)
            size = max(h, (w+1)//2)
            self.assertEqual(world.shape, (size, 2*size))
            i, j = (size-h)//2, (2*size-w)//2
            np.testing.assert_array_equal(grid, world[i:i+h,j:j+w])
            self.assertEqual(np.count_nonzero(world), h*w)

    def test_preserves_16bit_and_original_size_option(self):
        with TemporaryDirectory() as folder:
            p = Path(folder) / "测试.png"
            grid = np.arange(1000, 1120, dtype=np.uint16).reshape(10,12)
            Image.fromarray(grid).save(p)
            for world in (True, False):
                _, result = process_single_heightmap(p,p.parent,sea_level=0,blur_sigma=0,
                                                      stretch_land=False,world=world)
                with Image.open(result) as im:
                    np.testing.assert_array_equal(im, pad_world(grid) if world else grid)

    def test_bounds_and_seam(self):
        grid = np.full((90,180), 50000, np.uint16)
        for kind in KINDS:
            a = project(grid,kind,401)
            self.assertEqual(a.dtype, grid.dtype)
            self.assertEqual(a[0,0], 0)
            self.assertEqual(a[len(a)//2,200], 50000)
            if kind != "robinson":
                self.assertAlmostEqual(np.mean(a>0), np.pi/4, places=3)
        grid[:,0],grid[:,-1] = 1000,3000
        self.assertEqual(project(grid,"ortho",101,lon=180)[50,50],2000)

    def test_centers(self):
        latitude = np.repeat(np.arange(181,dtype=np.uint8)[:,None],362,axis=1)
        self.assertEqual(project(latitude,"aeqd",101)[50,50],0)
        self.assertEqual(project(latitude,"aeqd",101,pole="south")[50,50],180)
        self.assertEqual(project(latitude,"ortho",101,lat=45)[50,50],45)
        self.assertEqual(project(latitude,"robinson",101)[25,50],90)


if __name__ == "__main__":
    unittest.main()
