"""Calibrate an NIMS area function from a calibrated AFM height map."""

import argparse
from pathlib import Path

import numpy as np
from scipy.optimize import minimize


NIMS_AREA_EXPONENTS = np.array(
    [2.0, 1.0, 1 / 2, 1 / 4, 1 / 8, 1 / 16, 1 / 32, 1 / 64, 1 / 128],
    dtype=float,
)
HEIGHT_UNIT_TO_NM = {"m": 1e9, "um": 1e3, "nm": 1.0}


def load_height_map(path, z_unit):
    """Load a Gwyddion ASCII matrix and convert heights to nm.

    The matrix must contain finite values and have at least two rows and columns.
    """
    if z_unit not in HEIGHT_UNIT_TO_NM:
        raise ValueError("z_unit must be 'm', 'um', or 'nm'.")
    height = np.loadtxt(Path(path), comments="#", dtype=float)
    if height.ndim != 2 or min(height.shape) < 2:
        raise ValueError("The height map must be a 2D matrix with at least 2 rows and columns.")
    if not np.all(np.isfinite(height)):
        raise ValueError("The height map must contain only finite values.")
    return height * HEIGHT_UNIT_TO_NM[z_unit]


def calculate_area_function(
    height_nm, scan_size_x_um, scan_size_y_um, bin_size_nm=10.0
):
    """Return depth bins (nm) and cross-sectional areas (um^2).

    Depth is measured down from the highest pixel. Each area is the number of
    pixels with depth strictly less than that bin, multiplied by the calibrated
    pixel area. Bins stop before the selected cross-section reaches the image
    border, where the measured area would be clipped. The scan must be leveled.
    """
    height = np.asarray(height_nm, dtype=float)
    if height.ndim != 2 or min(height.shape) < 2:
        raise ValueError("height_nm must be a 2D matrix with at least 2 rows and columns.")
    if not np.all(np.isfinite(height)):
        raise ValueError("height_nm must contain only finite values.")
    if not np.isfinite(scan_size_x_um) or scan_size_x_um <= 0:
        raise ValueError("scan_size_x_um must be finite and positive.")
    if not np.isfinite(scan_size_y_um) or scan_size_y_um <= 0:
        raise ValueError("scan_size_y_um must be finite and positive.")
    if not np.isfinite(bin_size_nm) or bin_size_nm <= 0:
        raise ValueError("bin_size_nm must be finite and positive.")

    depth_from_apex = float(np.max(height)) - height
    number_of_bins = int(np.floor(float(np.max(depth_from_apex)) / bin_size_nm)) + 1
    depth_bins_nm = np.arange(number_of_bins + 1, dtype=float) * bin_size_nm
    border_depth = np.concatenate(
        (
            depth_from_apex[0, :],
            depth_from_apex[-1, :],
            depth_from_apex[1:-1, 0],
            depth_from_apex[1:-1, -1],
        )
    )
    depth_bins_nm = depth_bins_nm[depth_bins_nm < np.min(border_depth)]
    sorted_depth = np.sort(depth_from_apex.ravel())
    pixel_area_um2 = (
        scan_size_x_um * scan_size_y_um / (height.shape[1] * height.shape[0])
    )
    pixel_counts = np.searchsorted(sorted_depth, depth_bins_nm, side="left")
    return depth_bins_nm, pixel_counts * pixel_area_um2


def evaluate_nims_area_function(depth_nm, coefficients):
    """Evaluate NIMS C0-C8 area coefficients; output is area in nm^2."""
    depth = np.asarray(depth_nm, dtype=float)
    coeffs = np.asarray(coefficients, dtype=float)
    if depth.ndim > 1 or not np.all(np.isfinite(depth)) or np.any(depth < 0):
        raise ValueError("depth_nm must contain finite, nonnegative values.")
    if coeffs.shape != (len(NIMS_AREA_EXPONENTS),) or not np.all(np.isfinite(coeffs)):
        raise ValueError("coefficients must be nine finite NIMS C0-C8 values.")
    return np.sum(coeffs * depth[..., np.newaxis] ** NIMS_AREA_EXPONENTS, axis=-1)


def fit_nims_area_function(
    depth_nm, area_um2, fit_max_depth_nm=None, terms=3
):
    """Fit the first ``terms`` NIMS basis terms and return padded C0-C8 values.

    The fit uses positive-depth samples only. Fewer terms are the default to
    reduce instability from highly correlated high-order basis terms. Validate
    the returned fit against the calibrated depth range before using it.
    """
    depth = np.asarray(depth_nm, dtype=float)
    area = np.asarray(area_um2, dtype=float)
    if depth.ndim != 1 or area.shape != depth.shape:
        raise ValueError("depth_nm and area_um2 must be paired one-dimensional arrays.")
    if (
        not np.all(np.isfinite(depth))
        or not np.all(np.isfinite(area))
        or np.any(area < 0)
    ):
        raise ValueError("Depth and area values must be finite, and areas nonnegative.")
    if not isinstance(terms, (int, np.integer)) or not 1 <= terms <= 9:
        raise ValueError("terms must be an integer from 1 to 9.")
    if fit_max_depth_nm is not None and (
        not np.isfinite(fit_max_depth_nm) or fit_max_depth_nm <= 0
    ):
        raise ValueError("fit_max_depth_nm must be finite and positive when supplied.")

    selected = depth > 0
    if fit_max_depth_nm is not None:
        selected &= depth <= fit_max_depth_nm
    fit_depth = depth[selected]
    fit_area_nm2 = area[selected] * 1e6
    if len(fit_depth) < terms:
        raise ValueError("The fit range has fewer positive-depth samples than terms.")

    exponents = NIMS_AREA_EXPONENTS[:terms]
    design = fit_depth[:, np.newaxis] ** exponents
    column_scales = np.linalg.norm(design, axis=0)
    if np.any(column_scales == 0):
        raise ValueError("The selected depth range cannot determine all requested terms.")
    scaled_design = design / column_scales
    area_scale = float(np.max(fit_area_nm2))
    if area_scale <= 0:
        raise ValueError("No positive cross-sectional areas are available in the fit range.")
    scaled_target = fit_area_nm2 / area_scale
    initial_coefficients, _, rank, _ = np.linalg.lstsq(
        scaled_design, scaled_target, rcond=None
    )
    if rank < terms:
        raise ValueError("The selected depth range cannot determine all requested terms.")

    validation_depth = np.linspace(float(fit_depth.min()), float(fit_depth.max()), 256)
    derivative_design = (
        NIMS_AREA_EXPONENTS[:terms]
        * validation_depth[:, np.newaxis] ** (NIMS_AREA_EXPONENTS[:terms] - 1)
        / column_scales
    )
    constrained_fit = minimize(
        lambda values: 0.5 * np.sum((scaled_design @ values - scaled_target) ** 2),
        initial_coefficients,
        jac=lambda values: scaled_design.T @ (scaled_design @ values - scaled_target),
        constraints={
            "type": "ineq",
            "fun": lambda values: derivative_design @ values,
            "jac": lambda values: derivative_design,
        },
        method="SLSQP",
        options={"maxiter": 2000, "ftol": 1e-12},
    )
    if not constrained_fit.success:
        raise ValueError(
            "The constrained NIMS area-function fit failed: {}".format(
                constrained_fit.message
            )
        )
    fitted_coefficients = constrained_fit.x * area_scale / column_scales

    coefficients = np.zeros(len(NIMS_AREA_EXPONENTS), dtype=float)
    coefficients[:terms] = fitted_coefficients
    predicted = evaluate_nims_area_function(fit_depth, coefficients)
    validation_area = evaluate_nims_area_function(validation_depth, coefficients)
    tolerance = max(float(np.max(np.abs(validation_area))), 1.0) * 1e-10
    if np.any(validation_area <= 0) or np.any(np.diff(validation_area) < -tolerance):
        raise ValueError(
            "The fitted NIMS area function is not positive and monotonic in the fit range."
        )

    residual = fit_area_nm2 - predicted
    total = np.sum((fit_area_nm2 - np.mean(fit_area_nm2)) ** 2)
    return {
        "coefficients": coefficients,
        "fit_max_depth_nm": float(fit_depth.max()),
        "fit_samples": int(len(fit_depth)),
        "rmse_nm2": float(np.sqrt(np.mean(residual**2))),
        "r_squared": float(1 - np.sum(residual**2) / total) if total > 0 else float("nan"),
    }


def save_area_profile(path, depth_nm, area_um2):
    """Write the measured area profile and equivalent circular radius as CSV."""
    depth = np.asarray(depth_nm, dtype=float)
    area = np.asarray(area_um2, dtype=float)
    if depth.ndim != 1 or area.shape != depth.shape:
        raise ValueError("depth_nm and area_um2 must be paired one-dimensional arrays.")
    if (
        not np.all(np.isfinite(depth))
        or not np.all(np.isfinite(area))
        or np.any(area < 0)
    ):
        raise ValueError("Depth and area values must be finite, and areas nonnegative.")
    radius_um = np.sqrt(area / np.pi)
    values = np.column_stack((depth, area, radius_um))
    np.savetxt(
        Path(path),
        values,
        delimiter=",",
        header="depth_nm,area_um2,equivalent_radius_um",
        comments="",
        fmt="%.10g",
    )


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Calculate an AFM tip area profile and fit NIMS C0-C8 coefficients."
    )
    parser.add_argument("input", type=Path, help="Gwyddion ASCII height matrix")
    parser.add_argument("--scan-size-x-um", type=float, required=True)
    parser.add_argument("--scan-size-y-um", type=float, required=True)
    parser.add_argument("--z-unit", choices=tuple(HEIGHT_UNIT_TO_NM), required=True)
    parser.add_argument("--bin-size-nm", type=float, default=10.0)
    parser.add_argument("--fit-max-depth-nm", type=float)
    parser.add_argument("--terms", type=int, choices=range(1, 10), default=3)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--coefficients-output", type=Path)
    args = parser.parse_args(argv)

    try:
        height_nm = load_height_map(args.input, args.z_unit)
        depth_nm, area_um2 = calculate_area_function(
            height_nm,
            args.scan_size_x_um,
            args.scan_size_y_um,
            args.bin_size_nm,
        )
        fit = fit_nims_area_function(
            depth_nm,
            area_um2,
            fit_max_depth_nm=args.fit_max_depth_nm,
            terms=args.terms,
        )
        output = args.output or args.input.with_name(
            args.input.stem + "-area-function.csv"
        )
        save_area_profile(output, depth_nm, area_um2)
        if args.coefficients_output is not None:
            np.savetxt(
                args.coefficients_output,
                fit["coefficients"][np.newaxis, :],
                delimiter=",",
                fmt="%.17g",
            )
    except (OSError, ValueError) as error:
        parser.error(str(error))

    print("Saved area profile:", output)
    if args.coefficients_output is not None:
        print("Saved NIMS coefficient vector:", args.coefficients_output)
    print(
        "Area profile ends at {:.6g} nm to avoid scan-edge clipping.".format(
            depth_nm[-1]
        )
    )
    print("NIMS C0-C8 coefficients (area in nm^2, depth in nm):")
    print(", ".join("{:.10g}".format(value) for value in fit["coefficients"]))
    print(
        "Fit through {:.6g} nm ({} samples): R^2={:.6g}, RMSE={:.6g} nm^2".format(
            fit["fit_max_depth_nm"],
            fit["fit_samples"],
            fit["r_squared"],
            fit["rmse_nm2"],
        )
    )
    print("Append independently established tip-defect and semi-angle values for NIMS YAML.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
