import sys
from pathlib import Path
import tempfile
import unittest

import numpy as np


sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from python.tip_shape import (
    calculate_area_function,
    evaluate_nims_area_function,
    fit_nims_area_function,
    load_height_map,
)


class TipShapeTests(unittest.TestCase):
    def test_area_profile_uses_rectangular_pixel_dimensions_and_strict_bins(self):
        height_nm = np.array([[0, 0, 0, 0], [0, 10, 20, 0], [0, 0, 0, 0]], dtype=float)
        depth, area = calculate_area_function(
            height_nm, scan_size_x_um=8, scan_size_y_um=6, bin_size_nm=10
        )
        np.testing.assert_array_equal(depth, [0, 10])
        np.testing.assert_allclose(area, [0, 4])

    def test_ascii_reader_converts_explicit_height_units(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "height.txt"
            path.write_text("# Gwyddion ASCII\n0 1e-9\n2e-9 3e-9\n", encoding="utf-8")
            np.testing.assert_allclose(load_height_map(path, "m"), [[0, 1], [2, 3]])

    def test_fit_produces_nims_coefficients_and_evaluates_in_nims_units(self):
        expected = np.array([24.56, 1173.55, 55.0] + [0.0] * 6)
        depth = np.linspace(20, 2000, 40)
        area_nm2 = evaluate_nims_area_function(depth, expected)
        result = fit_nims_area_function(depth, area_nm2 / 1e6, terms=3)
        np.testing.assert_allclose(result["coefficients"], expected, rtol=1e-9, atol=1e-8)
        self.assertAlmostEqual(result["r_squared"], 1.0)
        self.assertAlmostEqual(result["rmse_nm2"], 0.0, places=7)

    def test_invalid_inputs_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "scan_size_y_um"):
            calculate_area_function(np.ones((2, 2)), 1, 0)
        with self.assertRaisesRegex(ValueError, "finite"):
            calculate_area_function(np.array([[0, np.nan], [1, 2]]), 1, 1)
        with self.assertRaisesRegex(ValueError, "nine"):
            evaluate_nims_area_function([10], [1, 2, 3])
        with self.assertRaisesRegex(ValueError, "fewer"):
            fit_nims_area_function([0, 1], [0, 1e-6], terms=3)


if __name__ == "__main__":
    unittest.main()
