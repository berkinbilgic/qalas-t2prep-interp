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
script_interp_t2prep_4amir.m             original, absolute paths on the MGH cluster
script_interp_t2prep_4amir_standalone.m  portable version, reads everything from 3rd_party/
3rd_party/
  pulseq-master/                         Pulseq MATLAB toolbox (MIT, see below)
  csv_MocoQalas/T2prep.txt               T2-prep pulse, normalised magnitude + phase
  ext_files_VSASL/
    versedHS_NormMagPhase_mu5_beta400_4834us.txt   versed HS pulse, mu = 5, beta = 400
```

Both `.txt` pulse tables are two columns, normalised magnitude and phase in
radians, on a 1 us raster. `mr.makeArbitraryRf` expects real and imaginary
parts, so the scripts convert with `Re = mag .* cos(phase)` and
`Im = mag .* sin(phase)` before building the pulse.

## Running it

```matlab
script_interp_t2prep_4amir_standalone
```

No setup needed. The script locates its own folder with
`fileparts(mfilename('fullpath'))` and adds `3rd_party/pulseq-master` to the
path itself, so it runs from any working directory and from any checkout
location. If you run it cell by cell, `mfilename` returns empty and the script
falls back to `pwd`, so make the repo root your current folder in that case.

Requires MATLAB R2022b or newer (`rmse` was introduced then). Tested on R2024b.

The two scripts are numerically identical; only the `addpath` and the two RF
pulse directories differ. The standalone version exists so the folder can be
handed to someone outside the cluster.

## Expected output

Flip angle is set to 380.4 degrees for both pulses.

| quantity | value |
| --- | --- |
| short pulse duration | 3.1420 ms (3142 samples) |
| long pulse duration | 4.8340 ms (4834 samples) |
| peak amplitude ratio (`scale_factor1`) | 1.538514 |
| duration ratio (`scale_factor2`) | 1.538511 |
| RMSE, interpolated vs native | 2.4031 % |

The two scale factors agreeing to six digits is the expected consistency
check: stretching an adiabatic pulse in time scales its peak amplitude by the
inverse of the same factor, at fixed flip angle.

Six figures are produced: magnitude and phase of each pulse in Hz and radians
(figures 1, 2), the same in normalised input units (11, 12), and the
interpolated result (3).

## Third-party code

`3rd_party/pulseq-master` is the [Pulseq](https://pulseq.github.io/) MATLAB
toolbox, MIT licensed, Copyright (c) 2015 Kelvin Layton and Maxim Zaitsev.
The full licence text and author list are retained at
`3rd_party/pulseq-master/LICENSE` and `3rd_party/pulseq-master/AUTHORS`.
It is vendored unmodified so that this repository runs without additional
downloads.
