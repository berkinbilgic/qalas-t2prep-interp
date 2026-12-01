# qalas-t2prep-interp

Interpolating the QALAS T2-prep RF pulse onto a longer pulse duration, and
checking how well the stretched short pulse reproduces a pulse that was
designed at the target duration directly.

The short adiabatic T2-prep pulse (3.142 ms) is resampled with a spline onto
the sample grid of a longer versed-hyperbolic-secant pulse (4.834 ms) and
amplitude-scaled by the ratio of their peak amplitudes. The residual between
the interpolated and the natively designed pulse is reported as an RMSE.

## Layout

```
script_interp_t2prep.m                   reads everything from 3rd_party/
script_compare_t2prep_1us_dwell_4p6ms_pulse.m
                                         same inputs; writes output/
3rd_party/
  pulseq-master/                         Pulseq MATLAB toolbox (MIT, see below)
  csv_MocoQalas/T2prep.txt               T2-prep pulse, normalised magnitude + phase
  ext_files_VSASL/
    versedHS_NormMagPhase_mu5_beta400_4834us.txt   versed HS pulse, mu = 5, beta = 400
  LIBRARY/rmse.m                         normalised RMSE in percent
output/
  versedHS_NormMagPhase_mu5_beta400_4600us.txt     generated 4.6 ms pulse
```

Both `.txt` pulse tables are two columns, normalised magnitude and phase in
radians, on a 1 us raster. `mr.makeArbitraryRf` expects real and imaginary
parts, so the scripts convert with `Re = mag .* cos(phase)` and
`Im = mag .* sin(phase)` before building the pulse.

## Running it

```matlab
script_interp_t2prep
```

No setup needed. The script locates its own folder with
`fileparts(mfilename('fullpath'))` and adds `3rd_party/pulseq-master` to the
path itself, so it runs from any working directory and from any checkout
location. If you run it cell by cell, `mfilename` returns empty and the script
falls back to `pwd`, so make the repo root your current folder in that case.

`rmse` in both scripts is the vendored `3rd_party/LIBRARY/rmse.m`, a
normalised RMSE in percent, `100 * norm(x - y) / norm(y)`. The scripts put it
ahead of MATLAB's built-in `rmse` (an absolute RMS error in the data's units)
on the path, so the built-in is not used. Tested on R2024b and R2026a.

The script derives from an internal MGH cluster script whose absolute paths
have been replaced by self-locating ones; it is numerically identical to that
original, verified to 12 significant digits.

## Expected output

Flip angle is set to 380.4 degrees for both pulses.

| quantity | value |
| --- | --- |
| short pulse duration | 3.1420 ms (3142 samples) |
| long pulse duration | 4.8340 ms (4834 samples) |
| peak amplitude ratio (`scale_factor1`) | 1.538514 |
| duration ratio (`scale_factor2`) | 1.538511 |
| RMSE, interpolated vs native | 0.3890 % |

The two scale factors agreeing to six digits is the expected consistency
check: stretching an adiabatic pulse in time scales its peak amplitude by the
inverse of the same factor, at fixed flip angle.

Six figures are produced: magnitude and phase of each pulse in Hz and radians
(figures 1, 2), the same in normalised input units (11, 12), and the
interpolated result (3).

## Generating a 4.6 ms pulse

```matlab
script_compare_t2prep_1us_dwell_4p6ms_pulse
```

Repeats the comparison above, then stretches the 3.142 ms T2-prep pulse to
4.6 ms on the same 1 us raster: spline interpolation onto 4600 samples,
amplitude divided by the duration ratio 4.6 / 3.142. The result is normalised
to unit peak, rounded to six decimals, and written in the same two-column
magnitude / phase format to
`output/versedHS_NormMagPhase_mu5_beta400_4600us.txt`. It is then read back
through `mr.makeArbitraryRf` as a check.

| quantity | value |
| --- | --- |
| generated pulse duration | 4.6000 ms (4600 samples) |
| duration ratio (`scale_factor_new`) | 1.464036 |
| peak amplitude, read back, 380.4 degrees | 726.91 Hz |
| RMSE, written vs read back | 0.0116 % |

Rerunning regenerates the committed file byte-for-byte. Figures 4-6 show the
4.6 ms pulse, the read-back pulse, and their difference.

## Third-party code

`3rd_party/pulseq-master` is the [Pulseq](https://pulseq.github.io/) MATLAB
toolbox, MIT licensed, Copyright (c) 2015 Kelvin Layton and Maxim Zaitsev.
The full licence text and author list are retained at
`3rd_party/pulseq-master/LICENSE` and `3rd_party/pulseq-master/AUTHORS`.
It is vendored unmodified so that this repository runs without additional
downloads.
