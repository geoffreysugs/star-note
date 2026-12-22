# Deep-sky processing with Siril

Siril is free, open-source astronomical image processing software for Windows, macOS and Linux. This tutorial starts from one night of deep-sky frames: organise your calibration frames, let a built-in script calibrate and stack everything, then remove the background gradient, calibrate colour and stretch to get a finished image. Checked against Siril 1.4.5; menu names refer to the English interface.

## Before you start

This step confirms which files you have and what each type of calibration frame corrects. Bad calibration frames drag down every later step.

- **Lights**: the actual exposures of your target. At least 20; more frames means less noise.
- **Darks**: lens cap on, with the **same exposure time, gain (ISO) and temperature** as the lights. They correct hot pixels and dark current. 15–30 is a good number. With a cooled camera, use the same set-point; with an uncooled camera, shoot them the same night at a similar air temperature.
- **Flats**: an evenly lit surface (a flat panel, or a white T-shirt stretched over the tube in daylight). They correct vignetting and dust shadows. **Do not touch focus, camera rotation or filters**; shooting them right after the lights is safest. If you shoot them in daylight keep well away from the Sun and never sweep the tube across it. Expose so the histogram peak sits near the middle (roughly one third to one half). 15–30 frames.
- **Biases**: lens cap on, at the camera's shortest exposure and the same gain as the flats. They record the fixed readout signal. 30 or more.
- **File format**: camera RAW (CR2, CR3, NEF, ARW, etc.) or FITS. Do not use JPEG; it has already been processed in-camera and cannot be calibrated properly.

> If you capture with N.I.N.A., you can schedule darks and flats in the sequence; see [Getting started with N.I.N.A.](tutorial:nina-basics).

## Install and organise folders

This step lays the files out the way Siril's scripts expect. The scripts only look at folder names, so a wrong name stops them.

1. Download the 1.4.5 installer from the [Siril download page](https://siril.org/download/) and install it.
2. Create a project folder, for example `M42_2026-12-13`, and inside it four subfolders named exactly (all lowercase):
   - `lights`
   - `darks`
   - `flats`
   - `biases`
3. Put each type of file in its folder. **The folders must contain only raw image files**: Siril takes every file in a folder as input, so stray JPEG previews or text files cause errors.
4. Open Siril, click **Home** (the house icon) at the top left, select the project folder and click **Open**. This is the working directory; intermediate files and the result are written here.

## Calibrate and stack with a script

This step has Siril do everything automatically: build master bias, dark and flat → calibrate every light → debayer (colour cameras) → register → stack.

1. Pick the script for your camera and run it from the **Scripts** menu at the top:
   - Colour cameras (DSLRs, one-shot-colour astro cameras): **OSC_Preprocessing**
   - Mono cameras with a filter wheel: **Mono_Preprocessing** (process each filter's lights and flats separately)
2. The console at the bottom shows progress line by line. Depending on frame count and computer speed this takes a few minutes to a few tens of minutes.
3. When it finishes, the working directory contains a `process` folder (intermediate files; usually large, and safe to delete once you are happy with the result) and `result_xxxx.fit`, where `xxxx` is the total exposure in seconds.

If the console shows an error, read the last few lines first: the usual causes are an empty folder, a misspelled folder name, or mixed file formats.

> **No biases?** Siril supports a fixed value as a synthetic bias. Follow the "Synthetic biases" section of the official documentation; you need the camera's bias (offset) level from its FITS header or specifications. For a first attempt, real bias frames are less error-prone.

## Open the stacked result

This step opens the result and checks the stack worked. A freshly stacked image is "linear" data and looks almost entirely black; that is normal.

1. Click **Open** and choose `result_xxxx.fit`.
2. At the bottom of the window, change the display mode from **Linear** to **AutoStretch**. This only changes the screen preview, not the file.
3. Check:
   - Stars are round with no double images: registration worked.
   - No obvious dark corners and no doughnut-shaped dust shadows: the flats worked.
   - The background is not covered in coloured specks: the darks worked.
4. Stack edges usually have a band of noisier or skewed data (each frame sits slightly differently). Drag a selection around the area to keep, right-click and choose **Crop**. Crop before background extraction, or the edges will disturb the background model.

## Remove the background gradient

This step removes brightness gradients from light pollution or moonlight (one side brighter or tinted). Any gradient left in will be amplified into a large colour cast when you stretch.

1. Menu **Image Processing** → **Background Extraction**.
2. Leave **Samples per line** at the default. Click **Generate**; a grid of sample boxes appears.
3. Samples must sit on pure background only. Right-click any box covering nebulosity, a galaxy or a bright star to remove it; for targets with large nebulae, lower **Tolerance** so fewer boxes are placed.
4. Start with **Polynomial** interpolation at degree 1 or 2; switch to **RBF** only for complex gradients.
5. Click **Compute Background** to preview, then **Apply**.

How to judge: afterwards the background should be an even, neutral dark grey. A dark ring around the target means some samples covered it; remove those boxes and redo. For heavy light pollution or difficult gradients, a dedicated tool such as GraXpert can help, and Siril 1.4 can call it directly.

## Colour calibration

This step makes star colours close to real. Siril plate-solves the image to identify the stars, then calibrates the whole image against their catalogue colours. Only colour data needs this step.

1. Menu **Image Processing** → **Color Calibration** → **Spectrophotometric Color Calibration** (SPCC). The older **Photometric Color Calibration** is still available; use one or the other.
2. SPCC asks for your sensor and filter model; if yours is not in the list, use Photometric Color Calibration for now.
3. If the image has no coordinates yet, Siril plate-solves it first. The target name, focal length and pixel size must be correct or the solve fails; the principle is the same as ASTAP, see [Getting started with ASTAP](tutorial:astap-basics).
4. If the background is still green, apply **Image Processing** → **Remove Green Noise** (SCNR) with the defaults after stretching; the tool is meant for non-linear images.

## Stretch

This step turns linear data into brightness the eye can see. After stretching the data is no longer linear, so background extraction and colour calibration must be done before it.

1. Switch the display mode at the bottom back to **Linear**, so you see the actual data.
2. Menu **Image Processing** → **Stretches** offers three tools:
   - **Asinh Transformation**: brightens the faint parts while keeping star colour. Apply it once; try a **Stretch factor** of 10–50.
   - **Generalised Hyperbolic Stretch** (GHS): lets you target a specific brightness range. It gives the finest control but has many parameters; come back to it once you are comfortable.
   - **Histogram Transformation**: the classic midtones slider, good for final adjustment.
3. Suggested sequence: one Asinh stretch → Histogram Transformation to bring the background peak to about a quarter from the left → move the black point right to the left foot of the peak, **without cutting into the peak**.
4. If the histogram shows the percentage of clipped shadow pixels, keep it below 0.1%; more than that means faint detail is being cut off.
5. Finally, **Color Saturation** at 0.25–0.5 can add a little colour; do not overdo it.

## Save the result

This step saves two files: one to keep working on, one to share.

1. Menu **File** → **Save As**, as **FITS** or **16-bit TIFF**, to keep the full data for later processing.
2. Save another copy as **JPEG** or **PNG** for sharing or for your observing log.
3. Once you are happy, delete the `process` folder to free space; keep the original `lights` and other folders so you can reprocess with better methods later.

## Troubleshooting

**The console says a file or folder cannot be found**
- Cause: a misspelled subfolder (for example `Darks` or `dark`), an empty folder, or no working directory set.
- Fix: check all four folder names are lowercase and each contains files; click Home and select the project folder again.

**Stars in the stack are elongated or doubled**
- Cause: some lights had cloud, tracking errors or a bump, and registration could not find enough stars.
- Fix: open the registered sequence in the `process` folder, use the **Plot** tab to check each frame's FWHM and roundness, exclude the clearly worse frames, and stack again.

**After flat calibration the corners get brighter, or dark rings appear**
- Cause: focus or camera rotation changed before the flats, or the flats were over-exposed.
- Fix: shoot flats after the lights without touching anything, with the histogram peak near the middle. Old flats can only be reshot.

**The image is full of coloured specks (hot pixels)**
- Cause: the darks do not match the lights in exposure, gain or temperature, or there are no darks.
- Fix: reshoot matching darks. Dithering during capture also greatly reduces leftover hot pixels; see [Getting started with PHD2 guiding](tutorial:phd2-basics).

**Plate solving fails during colour calibration**
- Cause: wrong focal length or pixel size, a target name that cannot be found, or too few stars in the image.
- Fix: check focal length (including any reducer) and pixel size; enter the target coordinates instead; if it still fails, solve the image in ASTAP on its own to confirm, see [Getting started with ASTAP](tutorial:astap-basics).

**After stretching the background is washed out or tinted**
- Cause: the gradient was not fully removed, or the black point is too far left.
- Fix: go back before the stretch (**Edit** → **Undo**) and redo background extraction; when stretching, move the black point right to the left foot of the histogram peak.

## Further reading

- [Siril documentation](https://siril.readthedocs.io/en/stable/): full description of every tool's parameters, including synthetic biases.
- [Official Siril tutorials](https://siril.org/tutorials/): scripted processing, gradient removal, GHS stretching and more.
