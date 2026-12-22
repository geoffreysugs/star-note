# Deep-sky stacking with DeepSkyStacker

DeepSkyStacker (DSS) aligns and combines dozens of frames of the same target. Noise drops, and faint nebulae and galaxies become possible to stretch out. Checked against DSS 6.3.0. If you would rather stack and process in one program, see [Deep-sky processing with Siril](tutorial:siril-deep-sky).

## Before you start

This step sorts your material. A wrongly sorted set gives a worse result than no stacking at all.

- **Lights**: frames of the object itself, in camera RAW.
- **Darks**: cap on, same exposure, ISO or gain, and temperature as the lights.
- **Flats**: an evenly lit source (for example a white T-shirt over the lens, pointed at the sky), without changing focal length, focus or camera angle. If you shoot them in daylight keep well away from the Sun and never sweep the tube across it.
- **Bias (DSS calls them offset)**: cap on, at the shortest shutter speed.
- **Dark flats**: cap on, same exposure as the flats. They remove noise from the flats.

DSS is open source (BSD 3-Clause). Version 6.3.0 supports 64-bit Windows 10 and later only.

## Install and load your frames

This step puts every frame into the list.

1. Download the 6.3.0 installer from the [official DSS releases page](https://github.com/deepskystacker/DSS/releases). The project advises using **Unblock** in the file's Properties dialog before running it.
2. Open DSS and add lights, darks, flats, bias and dark flats with the commands on the left. You can also drag files in from Explorer, and DSS asks what type they are.
3. Check that every file has the right type. Change a wrong one from the right-click menu.
4. Only ticked pictures are used, so tick them all to begin with.

<!-- screenshot: DSS main window with the command panel and the picture list holding all frame types -->

## Register

This step finds stars and scores each frame, so you can decide what to drop.

1. Click **Register checked pictures**. A registration settings dialog appears.
2. **Stack after registering** carries straight on to stacking. The first time, leave it off and look at the scores first.
3. If too few stars are found (very dark or cloudy frames) or far too many (noise counted as stars), change the star detection threshold and register again.
4. Look at the score and star count in the list. A clearly low score usually means trailing, poor focus or cloud.

## Stack

This step decides which frames to use and how to combine them.

1. Untick the worst frames, typically the lowest 10–20%.
2. Click **Stack checked pictures**. A summary appears first listing what will happen; check that darks and flats were matched. Darks are paired by exposure time and ISO, flats and bias by ISO only.
3. Open **Stacking Parameters** if you need changes. With ten or more lights, an outlier-rejecting method such as Kappa-Sigma removes aircraft and satellite trails; with very few frames, use average.
4. Leave **Drizzle** off. It makes the image much larger and only helps undersampled data.
5. Start stacking.

## Save and continue elsewhere

This step hands the result to your processing software.

- The stacked image is saved automatically as **AutoSave.tif** in the folder of the reference light frame. If that file exists, it becomes AutoSave001.tif, AutoSave002.tif and so on.
- DSS only offers simple stretching and colour balance; do complex processing elsewhere. Do not push the shadow slider too far, or you lose faint nebulosity.
- For another program, save a 16-bit or 32-bit TIFF without the adjustments applied.

<!-- screenshot: the stacked result with the colour adjustment tabs -->

## Troubleshooting

**Registration reports too few stars**
- Symptom: many frames show zero or single-digit star counts.
- Cause: poor focus, thick cloud, or a threshold that is too high.
- Fix: inspect the originals at full size; lower the star detection threshold; remove cloudy frames.

**Vignetting or dust rings in the result**
- Symptom: dark corners or doughnut-shaped spots.
- Cause: no flats, or flats taken after refocusing or rotating the camera.
- Fix: take flats after the lights, with the equipment untouched.

**Grid patterns or coloured speckle in the background**
- Symptom: regular patterns appear after stretching.
- Cause: darks differ from the lights in exposure, ISO or temperature.
- Fix: retake the darks with the same settings as the lights.

## Further reading

- [DeepSkyStacker source and documentation](https://github.com/deepskystacker/DSS)
- [Getting started with N.I.N.A.](tutorial:nina-basics)
- [Deep-sky processing with Siril](tutorial:siril-deep-sky)
