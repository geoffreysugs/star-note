# Getting started with spectroscopy in BASS Project

BASS Project is free spectrum processing software for Windows. It turns a 2D image of a stellar spectrum into a 1D profile of wavelength against intensity. This tutorial follows one night's data through to a finished spectrum: stack and calibrate the images, extract the spectrum, calibrate wavelength, correct for instrument response, then identify the lines. The steps follow the BAA tutorial written for BASS Project 1.9.7; newer builds may place a few menu items differently. Menu names refer to the English interface.

## Before you start

This step checks you have the images processing needs. Missing a reference star or lamp image cannot be fixed afterwards.

- **Target spectra**: several exposures of the star you care about. The brightest part of the spectrum must **not saturate**; keep the peak below about 80% of full scale.
- **Reference star**: a bright, ordinary A or B-type star (Vega is ideal when it is up), shot **the same night with exactly the same setup**, ideally at an altitude close to your target. Its hydrogen lines are used for wavelength calibration and its smooth continuum for the instrument response.
- **Calibration lamp (optional)**: with a slit spectrograph and a neon/argon lamp, take a lamp image right after the target without touching anything. Without a lamp, the reference star's hydrogen lines can stand in.
- **Darks, biases, flats**: the same idea as deep-sky imaging; see [Deep-sky processing with Siril](tutorial:siril-deep-sky). Darks matter most; flats are mainly for slit spectrographs.
- **File format**: FITS. Do not use JPEG; its brightness values have been changed in-camera and are no longer usable for measurement.

> **Slit or slitless?** A slitless grating (such as the Star Analyser) in front of the camera shows both the star image (the zero order) and a spectrum trailing from it, with low resolution. A slit spectrograph (such as the Alpy 600) gives sharper lines and is usually paired with a lamp. The steps below are the same for both; differences are noted where they matter.

> To capture spectrum video or exposures, see [Getting started with SharpCap](tutorial:sharpcap-basics). For spectroscopy, point the telescope at stars only.

## Install BASS Project

This step installs the software and puts the reference data where BASS can find it.

1. BASS Project is distributed from the files area of the [BassSpectro group on Groups.io](https://groups.io/g/BassSpectro). Joining is free; after joining, download the latest installer from **Files**. Pick the 64-bit build if you have 64-bit Windows.
2. The default install folder is `C:\astrobodger\BASS Project`. **Start the program from its install folder** (or the shortcut the installer creates), otherwise it may not find its `Reference` folder.
3. The `Reference` folder holds line lists and reference spectra used later; do not move or delete it.

## Stack and calibrate the images

This step merges multiple exposures into one image and removes dark current, readout signal and vignetting. Even with a single exposure, go through this to apply the darks.

1. Menu **File** → **Stack Images**.
2. Select your target exposures as the light images. Choose **No alignment**: alignment would move the spectrum and spoil the geometric corrections later.
3. Select your darks, biases and flats. If darks match the light exposure time you can skip biases; with biases, BASS can scale one set of darks to other exposure times.
4. Tick **Save master images**; the master dark is used to build a hot pixel map in the next step.
5. Click **Stack**. Double-click the stacked image and change **Caption** to the target name (for example Vega); it becomes the chart legend.
6. Menu **File** → **Save image as**. Put the object, date and step in the name, for example `Vega_20261213_stack.fit`.

Process the reference star and lamp images the same way.

## Remove hot pixels and cosmic rays

This step removes isolated bright pixels. Left in, they become sharp spikes in the spectrum that look like emission lines.

1. Menu **Image** → **Cosmic, Hot & Cold Pixel Removal**.
2. **Hot pixel map**: open the master dark, set the black and white levels low (for example 0 and 2500) so the hot pixels stand out, then drag the threshold until most hot pixels are marked with green crosses. Save it as a cosmetic file from the **Cosmetic File** tab (for example `cosmetic.lst`) and **Apply** it to the stacked image. The same map usually works for several months; afterwards you can pick it under **Cosmetic File** on the **Other Images** tab of the stack screen.
3. **Cosmic rays**: these hit single frames, so a map cannot catch them. Run the same tool on the stacked spectrum image and raise the threshold slowly until the spikes go.
4. How to judge: **no part of the spectrum itself may be removed**. If green crosses appear on the spectrum, the threshold is too low; raise it.

## Geometric corrections

This step makes the spectrum horizontal (and the lamp lines vertical) so later summing does not blur the lines. The corrections must be applied to the star and lamp images together or the calibration will vary with position.

1. Open all stacked star images and the lamp image.
2. Click a star image (a yellow border shows it is selected). Menu **Image** → **Black & White Levels** to make the spectrum clearly visible.
3. Menu **Image** → **Rotate / Tilt correction**, tick **Apply to all open images**, draw a rectangle around the spectrum and click **Apply**. The spectrum should now be horizontal; if not, **Reset** and try again.
4. With a slit and lamp: right-click the lamp image → **Sequence** → **01** to make it the first image. Menu **Image** → **Smile / Slant Correction**, draw a rectangle around a bright line away from the edges (keep the selection height within the line), set the regression to **Linear** and click **Try**. When the red line follows the emission line, tick **Apply to all open images** again and click **Apply**.
5. Save the corrected images under new names, for example with `_geo` added.

Slitless users can skip step 4; rotate first, then smile/slant, because rotation changes the slant but not the other way round.

## Extract the spectrum

This step tells BASS which rows to sum into the spectrum and which rows are sky background to subtract.

1. Select the star image, zoom in on part of the spectrum, and push the black and white levels so the faint edges are visible (it is fine if the middle looks overexposed).
2. Draw a rectangle that **fully encloses the top and bottom of the spectrum, including its faint tails**, with as little background as possible. Menu **Selection** → **Select Active Binning Region**; green lines appear above and below.
3. Draw a rectangle above the spectrum on plain sky, away from other stars. Menu **Selection** → **Set Active Subtraction Region 1** (pink lines).
4. Do the same below: **Selection** → **Set Active Subtraction Region 2**.
5. Select the lamp image, right-click → **Copy active binning region from** → the star image, so both use the same rows.

How to judge: the profile chart below should show a smooth continuum with dips; a profile that climbs steadily towards one end usually means the background region overlaps the spectrum or another star.

## Wavelength calibration

This step maps pixel position to wavelength. Each pair of "pixel → known wavelength" is a calibration point; BASS fits a curve through them.

1. Make the calibration image (lamp or reference star) the first image: right-click → **Sequence** → **01**. Make sure it is selected.
2. Menu **Calibration** → **Create/Edit Calibration**. All selections are made on the profile chart, not on the image.
3. Drag across a line you can identify on the chart, from just left of it to just right of it. Pick the element in the element filter and the wavelength from the list, or type the wavelength. Click **Add Another Point**.
4. Add 5–7 points spread across the spectrum. The error for each point should stay small; one point with a much larger error usually means a misidentified line.

**Lamp**: lamps differ, so compare with the line chart in your spectrograph's manual. For the Alpy, the BAA tutorial found these worked well: 4200.67 Ar, 4764.87 Ar, 5852.49 Ne, 6562.85 Hα, 6965.43 Ar, 7272.94 Ar (Å).

**Reference star instead of a lamp**: use the hydrogen absorption lines, starting with Hα, the rightmost one. You need to see at least Hα to Hδ:
- Hα 6562.8 Å
- Hβ 4861.3 Å
- Hγ 4340.5 Å
- Hδ 4101.7 Å
- Hε 3970.1 Å (close to Ca II H; often blended at low resolution)

**Slitless**: the zero-order star image is a usable point at 0 Å. With few lines, this extra point makes the fit noticeably more stable.

5. **Choosing the fit**: start with **Linear**; if the errors are large, try **Quadratic** or **Cubic**. **The polynomial order must be well below the number of points**: with order one less than the number of points, any points, even wrong ones, fit perfectly, which only looks accurate.
6. Copy the calibration to the target: double-click the target spectrum, open the **Calibration** tab and click **Copy**.
7. Trust only the range between the shortest and longest calibration points; outside it the error grows quickly.

## Instrument response correction

This step removes the camera's colour sensitivity, the grating efficiency and atmospheric absorption, so the brightness distribution of the spectrum is close to the star's own. Make the response curve from the reference star, then apply it to the targets.

1. Select the calibrated reference star spectrum. Menu **Tools** → **Reference Spectrum**.
2. Choose a standard spectrum: ideally the MILES spectrum of the same star (**Source** → **Miles**, search by HD number). If it is not there, use the Pickles spectrum for its spectral type (for example A0V for Vega). **Do not use MILES spectra labelled "dered"**: they are corrected for interstellar reddening and would give a wrong response curve. Click **Add Spectrum to Chart**.
3. Menu **Operation** → **Divide one profile by another**: first profile = your spectrum, second = the standard spectrum.
4. Remove the lamp and standard spectra from the chart (right-click → **Remove image**) and hide your own spectrum (right-click → **Hide Profile from Chart**), leaving only the division result.
5. Menu **Tools** → **Continuum Shaper**, choose the division result as the target profile, then double-click points from left to right, **stepping over every peak and trough**, to draw a smooth curve. Only the large-scale shape is instrument response; narrow bumps come from resolution differences and cannot be corrected.
6. Save it as a response DAT file in the working folder, for example `vega_response.dat`.
7. Double-click a target spectrum, open the **Response** tab and choose that file under **Response File**.

How to check: apply the response to the reference star and compare with the standard spectrum; the two continua should roughly overlap. **Do not divide each target by a template of its own spectral type**: that forces it to look like the template and hides exactly the differences you want to measure.

## Identify the lines

This step names the dips and peaks in the spectrum. Start with the strongest lines, then use the spectral type to look for the rest.

1. Menu **Chart** → **Crop X-Axis range** and cut off the unreliable ends (beyond the calibration points, or where the signal is weak).
2. Use the list below to find the obvious features first:
   - **Hydrogen Balmer series** (values above): strongest in A-type stars, weaker in hotter and cooler stars. Hα in emission suggests a Be star or a nebula.
   - **Ca II K 3933.7 Å, H 3968.5 Å**: strong in F, G and K stars; often noisy at the blue end of a camera.
   - **Mg b 5167–5184 Å** (a blend of three lines), **Na D 5890.0 / 5895.9 Å** (usually one dip at low resolution): clear in G and K stars.
   - **TiO bands**: broad saw-tooth dips that dominate the red half of M-type stars (for example Betelgeuse).
   - **Earth's atmosphere**: O₂ A band 7594 Å and B band 6867 Å. They appear in every star, and their depth changes with altitude; they are not the star's own lines.
3. Menu **Tools** → **Measurements and Elements**: tick **FWHM** under measurement options, then drag across a line to measure its centre and width. Compare the centre with the values above; a consistent offset of several ångströms usually means the calibration needs another look.
4. At low resolution neighbouring lines merge, so the measured centre falls between them. Identify by "where the strongest line in this region should be" rather than chasing exact digits.

## Save and share

This step saves the result in a format other software and databases can read.

1. Menu **File** → **Save as 1D profile**, as a 1D FITS or DAT file. The finished spectrum is just wavelength and intensity, so the 2D image is not needed for sharing.
2. To submit to the BAA, BeSS or ARAS databases, fill in the observer, object and equipment fields under **Image** → **BeSS Settings**, click **Validate BeSS**, then **Save FITs header**. Each database accepts different objects (for example BeSS takes only Be and Herbig Ae/Be stars); read its rules first.
3. Menu **File** → **Save Project**: a `.bass` file keeps settings and links to the original files, good for yourself; a `.bun` bundle packs all images and settings into one file, good for asking others for help.

## Troubleshooting

**The spectrum has sharp spikes that look like emission lines**
- Cause: hot pixels or cosmic rays left in the image.
- Fix: open the 2D image and check whether there is a single bright pixel at that spot; if so, go back to **Cosmic, Hot & Cold Pixel Removal**. A real emission line appears across the full height of the spectrum.

**One calibration point has an error much larger than the others**
- Cause: the line was misidentified, or a blended line was taken for a single one.
- Fix: remove that point and compare with the lamp chart or the Balmer list; prefer isolated, clear lines.

**The calibration error looks tiny, but the target lines are several ångströms off**
- Cause: the polynomial order is too high (the "perfect fit" trap), or the target and calibration image were taken with a different setup.
- Fix: lower the fit order and check again; make sure the reference star or lamp was shot the same night without touching the camera or focus.

**After response correction the continuum has waves or bumps**
- Cause: the Continuum Shaper points landed on absorption lines, or the reference star and the target were at very different altitudes.
- Fix: redraw the curve stepping over every line; shoot the reference star near the target's altitude.

**The red or blue end is very noisy**
- Cause: the camera and grating are inefficient at the ends, and the response correction amplifies the noise.
- Fix: crop that range with **Chart** → **Crop X-Axis range**; increase total exposure next time.

## Further reading

- [BAA: Guide to processing spectra with BASS](https://britastro.org/node/10520): the original step-by-step guide with screenshots and sample data.
- [BassSpectro group](https://groups.io/g/BassSpectro): downloads, the full manual and questions.
