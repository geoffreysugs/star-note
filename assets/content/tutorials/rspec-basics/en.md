# Getting started with spectroscopy in RSpec

RSpec reads camera images, live video or recordings, turns a star's spectrum into an intensity profile and calibrates its wavelength. It is paid software for Windows 10 and 11 with a 30-day official trial. Checked against version 2.3 as listed in the official update notes and Getting Started manual 1.16; controls may differ slightly in minor builds. For a free alternative see [Spectroscopy in BASS Project](tutorial:bass-spectroscopy).

## Before you start

This step gets the grating, software and first target ready.

- The usual combination is a Star Analyser 100 with a camera; when the grating sits close to the sensor (for example in a filter wheel), the official calculator may suggest a Star Analyser 200. Use that calculator for the spacing.
- Your first target **must be a bright A-type star** such as Vega or Sirius, with clear hydrogen Balmer lines.
- Get the trial from the [official download page](https://www.rspec-astro.com/setupdownload/); the manual and sample data there let you practise indoors.
- A purchased licence includes 12 months of free updates; before upgrading, check that yours covers the new version.
- **Never** look at the Sun through a telescope, lens or viewfinder. This guide is about stars only.

## Mount the grating and capture

This step puts the zero-order star and the spectrum on the sensor together and level.

1. Screw the grating into the nosepiece or filter wheel using its alignment mark so the spectrum lies to the right of the star, roughly horizontal. A distant small light lets you adjust it in daytime.
2. Fix it in place so calibrations stay valid.
3. BMP, JPG, PNG, TIFF, FITS, DSLR raw and AVI can be read.
4. A saturated zero-order star is fine; the spectrum must not saturate.

## Open the image

This step loads the data.

- Still image: press **Open** on the **Image File** tab or drag the file onto the image panel.
- While shooting: tick **Auto-Open** to load new files from a watched folder, set on the **Advanced** tab of Options.
- Video camera with DirectX drivers: press **Open** and pick the camera; **Configure** opens its settings.

The image is on the left and the profile graph on the right.

## Get a clean profile

This step chooses what is read and keeps the noise down.

1. Press **Rotate** if the spectrum is not level.
2. Drag the two orange sampling lines to bracket the star closely above and below.
3. Turn on **Subtract Background** to remove the sky.
4. If you cannot see the star or spectrum, open the Histogram tool, tick **Entire Image** and press **Auto-stretch**. It changes the display only.
5. Focus: first make the zero-order star small, then adjust until the dips in the graph are deepest. The spectrum focuses slightly differently from the star.
6. Check exposure with **Pixel Map**: the maximum in the spectrum should be about 40–80% of the camera's full scale. For FITS cameras enable 32-bit processing in Options first.
7. Video can be averaged live; beyond about 30 frames there is usually little gain. Version 2.3 can also stack still images, which needs 64-bit Windows 10 or Windows 11.

## Wavelength calibration

This step converts pixel columns into wavelength (Å).

1. Tell RSpec the column of the star (0 Å), the tall peak on the left.
2. Then the column of Hβ (4861 Å), usually the deepest, sharpest dip.
3. Check the Å per pixel value above the graph; with a correctly mounted Star Analyser it is about 8–15.
4. Open **Element Library** on the toolbar (the icon like bars) and tick Hydrogen Balmer. Reference lines falling on the dips mean the calibration is right.
5. If they miss, Hβ was probably misidentified. An official video shows how to find the Balmer lines.
6. Later stars taken with the same setup can use one-point calibration, giving only the star's position.

## Instrument response and export

This step corrects for sensitivity and saves the result.

- Before comparing continuum shape or estimating temperature, correct the instrument response using a bright star of known type taken with the same setup; follow the official videos and the Help menu documents.
- You can skip it if you only want line positions.
- Profiles export as `.dat` or 1D FITS.
- Version 2.3 can export a whole project (image, sampling lines, calibration, response and more) as a ZIP and import it again.

## Troubleshooting

**No dips in the profile**
- Symptom: smooth or pure noise.
- Cause: spectrum out of focus, underexposed, poor seeing, or grating too close to the sensor.
- Fix: focus as above; expose longer or stack; check spacing with the official calculator. A spectrum about 225–400 pixels long works well.

**Lines in the wrong place after calibration**
- Symptom: reference lines miss the dips.
- Cause: wrong dip taken for Hβ, wrong star position, or a tilted spectrum.
- Fix: rotate again and set both positions again.

**One-point calibration suddenly off**
- Symptom: last session's value is far out.
- Cause: the grating turned, or spacing or settings changed.
- Fix: record an A-type star and do a two-point calibration again.

## Further reading

- [RSpec features](https://www.rspec-astro.com/features/)
- [RSpec official videos](https://www.rspec-astro.com/more-videos/)
- [RSpec Getting Started manual download](https://www.rspec-astro.com/getting-started-pdf/)
- [Spectroscopy in BASS Project](tutorial:bass-spectroscopy)
