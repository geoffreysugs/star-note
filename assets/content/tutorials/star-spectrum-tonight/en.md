# Recording a star spectrum tonight

The guides strung into one night of stellar spectroscopy, from choosing the star to naming lines. A slitless grating such as the Star Analyser is the easiest start. For spectroscopy the telescope points only at stars, never at the Sun.

## Choose target and reference

This step decides which two stars to record.

- On the first night take a bright A-type star such as Vega or Sirius. Its hydrogen lines are clear and serve for wavelength calibration.
- For any other target, also record an A or B type reference star at a similar altitude.
- Shoot both while they are high.

## Set up and focus

This step gets star and spectrum into the frame and sharp.

1. Set up and connect the camera as in [Getting started with SharpCap](tutorial:sharpcap-basics). Polar align if exposures exceed a few seconds; add [PHD2 guiding](tutorial:phd2-basics) only for longer ones.
2. Rotate the grating so the spectrum is roughly horizontal.
3. Focus on the zero-order star first, then fine-tune until the absorption lines are sharpest.
4. After that do not move the grating, camera or focus.

## Record

This step gets an unsaturated spectrum and calibration frames.

1. Save FITS, not JPEG.
2. The spectrum must not saturate; keep its peak below about 80% of full scale. A slightly saturated zero order is fine.
3. Take several frames of both target and reference.
4. Cap the telescope and take darks at the same exposure, gain and temperature.

## Process

This step turns images into a wavelength profile.

Follow [Spectroscopy in BASS Project](tutorial:bass-spectroscopy) for stacking and calibration, geometry correction, extraction, wavelength calibration and instrument response. With the paid program RSpec, see [Spectroscopy in RSpec](tutorial:rspec-basics) instead. For the idea of darks and biases see [Deep-sky processing with Siril](tutorial:siril-deep-sky).

## Identify lines

This step checks that the result makes sense.

- Find Hβ at 4861 Å and Hα at 6563 Å first; name other lines only once those fit.
- The deep dip near 7600 Å is mostly oxygen in Earth's atmosphere.
- Write "possibly" for doubtful lines instead of forcing a match.

## Checklist

Confirm before packing up:

- Reference and target recorded without touching the equipment
- No saturated spectrum
- Darks taken
- Originals kept, named with target and date

## Further reading

- [Spectroscopy in BASS Project](tutorial:bass-spectroscopy)
- [Spectroscopy in RSpec](tutorial:rspec-basics)
- [Getting started with SharpCap](tutorial:sharpcap-basics)
