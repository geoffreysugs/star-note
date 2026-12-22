# Advanced Siril: background, colour and stretching

Starting from a stacked linear image, this covers frame selection, background removal, colour calibration, noise reduction, stretching and star handling in more depth. Checked against the Siril 1.4.6 download page and the official 1.4 documentation, English interface. If scripted stacking is new to you, start with [Deep-sky processing with Siril](tutorial:siril-deep-sky).

## Before you start

This step keeps every stage reversible.

- Do noise reduction, background and colour on the **linear** image and stretch last.
- Work in 32-bit if you can. 16-bit images are more prone to banding after background removal.
- Save a new FITS after each step, naming what you did.
- The screen **AutoStretch** is only a preview; the data stay linear.

## Remove bad frames first

This step drops trailed, cloudy and unfocused frames before restacking.

1. After the script finishes, load the registered sequence and open the **Plot** tab.
2. Look at **FWHM** (star size), **Roundness**, **Background** (sky brightness) and **# Stars** (stars used for registration). **wFWHM** also weighs the star count and picks out frames dimmed by cloud.
3. Click a point to exclude or open that frame, or draw a selection over several and right-click.
4. Exclude only clear outliers. Throwing away too much raises the noise.
5. Stack the remaining frames again.

## Remove the background gradient

This step takes out light pollution and moonlight without eating the object.

1. Open **Image Processing → Background Extraction**.
2. Set **Samples per line** and press **Generate**. No sample is placed where the image is brighter than the **Grid tolerance** allows; with very strong gradients, tick **Keep all samples** and delete those on objects by hand.
3. Left-click adds a sample and right-click removes it.
4. **Polynomial**: start with degree 1; a high degree over-corrects. **RBF**: more flexible, start **Smoothing** at 50%, and it usually needs fewer samples.
5. Choose **Subtraction** under **Correction** for additive gradients such as light pollution and moonlight. **Division** is for multiplicative problems such as vignetting, which flats should solve first.
6. Tick **Add dither** if colour banding appears.
7. Press **Compute Background** to preview, hold **Show original image** to compare, then **Apply**.

If the gradient rotated during the night and will not come out of the stack, remove a degree-1 background from each frame before stacking instead (console command `seqsubsky`).

## Calibrate colour with SPCC

This step corrects colour from catalogue spectra and your sensor and filters.

1. The image must still be linear and plate solved; if not, use **Image Plate Solver** first.
2. Open **Image Processing → Color Calibration → Spectrophotometric Color Calibration**.
3. Set mono or colour, then pick the sensor and filters; if yours is missing choose the closest.
4. DSLR curves in the list were measured on whole cameras: **for an unmodified camera set the low-pass filter to Full spectrum**, because choosing the stock filter counts it twice.
5. The default white reference is **Average Spiral Galaxy**; pick a G2V star to treat sunlight as white.
6. SPCC queries the Gaia archive online by default; an offline catalogue can also be installed.

## Reduce noise while linear

This step lowers noise before stretching.

1. Open **Image Processing → Noise Reduction**.
2. **Cosmetic Correction** is on by default and removes isolated hot and cold pixels first.
3. Only one secondary algorithm can be used: **Anscombe VST** suits photon-starved images; **Data Adaptive Dual Domain Denoising** keeps detail better but is slower; **SOS** iterates.
4. **Modulation** sets the strength: 1 applies fully, lower values mix the original back in when the background looks plastic.
5. Use **ROI Preview** and zoom to check that faint nebulosity and small stars survive.

## Stretch in small steps

This step lifts the faint parts without bloating stars or blowing out highlights.

1. To keep star colour, one gentle **Asinh Transformation** can come first.
2. Open **Generalised Hyperbolic Stretch**. For the first pass put the symmetry point **SP** slightly left of the main histogram peak, use **b** of 6 or more, and raise **D** slowly until the object just appears.
3. After that work on one brightness range at a time: put SP where you want more contrast, **Apply**, then do the next.
4. Use **HP** to protect highlights so stars do not swell.
5. If the background becomes too bright, switch the stretch type to the linear black point shift (**BP shift**) and move it back.
6. Finish with **Histogram Transformation**. It shows the percentage of clipped pixels, which should stay tiny; applying its autostretch button as is is not advised.

## Stars and final colour

This step keeps stars from dominating and removes leftover green.

- **Star separation**: StarNet is a separate download. The built-in StarNet interface is deprecated, and StarNet 2.5 is used through the Python script in the scripts repository. Process nebula and stars separately and merge them with **Star Recomposition**.
- **Green noise**: use **Remove Green Noise** after stretching and keep **Preserve lightness** ticked. With comets or planetary nebulae the green may be real.
- **Saturation**: **Background factor** in **Color Saturation** keeps the dark background from gaining coloured noise.
- Save a 32-bit FITS or TIFF, then export a JPEG to share.

## Troubleshooting

**Dark halo after background removal**
- Symptom: the surroundings of a nebula or galaxy are blacker than the sky.
- Cause: samples on the object, or too flexible a model.
- Fix: undo, delete those samples, lower the degree or raise Smoothing.

**SPCC cannot solve or gives odd colour**
- Symptom: solving fails, or the whole image has one cast.
- Cause: wrong focal length or pixel size, an already stretched image, or the wrong filter.
- Fix: return to the linear image, check the values and solve again.

**Large white stars after stretching**
- Symptom: stars overpower the target.
- Cause: too much in one step with unprotected highlights.
- Fix: use several small GHS steps, or separate the stars and stretch them apart.

## Further reading

- [Siril documentation](https://siril.readthedocs.io/en/stable/)
- [Official Siril tutorials](https://siril.org/tutorials/)
- [Deep-sky processing with Siril](tutorial:siril-deep-sky)
