# Getting started with spectroscopy in RSpec

RSpec reads camera images, live video or recorded files, turns a star's spectrum into an intensity profile and calibrates its wavelength. It is paid software for Windows 10 and 11, with a 30-day free trial. The interface changes between releases and this guide could not verify a version number, so it covers only what does not depend on the version; follow the official videos for your release for button locations. For a free alternative, see [Getting started with spectroscopy in BASS Project](tutorial:bass-spectroscopy).

## Before you start

This step gets the grating and material ready.

- A common starter set is a Star Analyser 100 (100 lines/mm, fits a 1.25-inch filter cell) and a camera. With a filter wheel, the maker recommends the Star Analyser 200.
- Start with a bright A-type star such as Vega. Its hydrogen Balmer lines are strong and easiest to calibrate.
- Keep both the zero order (the star's own image) and the first-order spectrum in frame, so the zero order can serve as your origin.
- The spectrum must not saturate. The zero order is much brighter; slight saturation there is fine as long as you can still find its centre.

Get the trial from the [official download page](https://www.rspec-astro.com/setupdownload/).

## Make the spectrum horizontal

This step lets the software read brightness along the right direction.

1. Open the image or video.
2. Rotate until the spectrum is horizontal; zero order on the left with the spectrum running right is the usual layout.
3. Frame the region to read. Cover the whole spectrum without much extra sky or another star above and below.
4. Turn on background subtraction to remove the sky.

<!-- screenshot: the RSpec image window with a levelled spectrum and the reading region -->

## Wavelength calibration

This step converts pixel position into wavelength in angstroms (Å). The reference files supplied with RSpec make it a few steps.

1. Locate the zero-order star; it is 0 Å.
2. Find an absorption line you can identify. In A-type stars the clearest are Hβ (4861 Å) and Hα (6563 Å).
3. Two-point calibration: zero order plus one known line gives the Å per pixel.
4. For later images with the same setup you can reuse that dispersion and calibrate from the zero order alone.
5. Check against another hydrogen line. A large offset means the wrong line or a tilted spectrum.

## Instrument response

This step corrects for the camera and grating being more sensitive to some colours.

1. Record a bright star of known spectral type with the same setup.
2. Divide its profile by the reference spectrum to get a response curve.
3. Apply that curve to other targets. Redo it if the equipment or camera settings change.

Line positions can be read without it, but do not draw conclusions from the shape of the continuum.

## Identify lines

This step matches dips and peaks to elements.

- Hydrogen Balmer: Hα 6563 Å, Hβ 4861 Å, Hγ 4340 Å.
- Sun-like stars show sodium (around 5890 Å).
- A deep dip near 7600 Å is usually oxygen in Earth's atmosphere, not the star.
- A low-resolution grating cannot separate close lines; when unsure, write "possibly".

## Troubleshooting

**No lines visible**
- Symptom: a smooth curve with no dips.
- Cause: poor focus, or turbulence smeared the spectrum.
- Fix: focus until the zero-order star is smallest; stack more frames.

**Lines in the wrong place after calibration**
- Symptom: Hβ and Hα are far from where expected.
- Cause: wrong zero order, wrong line, or a tilted spectrum.
- Fix: rotate and pick the zero order again, then cross-check with two lines.

**Very noisy profile**
- Symptom: jagged noise buries the lines.
- Cause: exposure too short, or background not removed.
- Fix: increase exposure or frames; turn on background subtraction.

## Further reading

- [RSpec features](https://www.rspec-astro.com/features/)
- [RSpec videos](https://www.rspec-astro.com/more-videos/)
- [Getting started with spectroscopy in BASS Project](tutorial:bass-spectroscopy)
