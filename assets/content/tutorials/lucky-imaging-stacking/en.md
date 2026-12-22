# Planetary and lunar stacking: AutoStakkert! and sharpening

Lucky imaging means recording the planets, the Moon or the Sun as thousands of short frames, keeping only the few hundred taken when the air was steadiest, stacking them, and then sharpening. This tutorial stacks with AutoStakkert! and sharpens with RegiStax wavelets or ImPPG deconvolution. Checked against AutoStakkert! 4.0.11, RegiStax 6.1.0.8 and ImPPG 2.1.0.

## Before you start

This step sorts out your material and which program does what. Stacking can only recover detail that is already in the recording; a bad capture will not come out sharp however you process it.

> **Safety reminder**: for any solar images mentioned here, the front of the telescope must have a proper objective-end solar filter when you capture them, and the finder must be capped or removed. Read [Solar observing safety](tutorial:solar-safety) before recording.

- **Material**: a **SER** file from SharpCap or another capture program is best; AVI also works. For recording, see [Getting started with SharpCap](tutorial:sharpcap-basics).
- **Recording length**: Jupiter rotates fast, so at 2000–3000 mm focal length keep each recording to about 1–3 minutes. Mars and Saturn allow a little longer. The Moon and Sun have no such limit, but clouds and seeing change.
- **Frame count**: record at least several thousand frames; you will usually use only 5–50% of them.
- **Division of work**: AutoStakkert! (AS!) only selects, aligns and stacks, and writes an unsharpened TIFF. Sharpening happens in RegiStax or ImPPG.
- **Licences**: AS! is free for private, non-commercial use and runs on Windows only. RegiStax 6 is no longer developed but still works. ImPPG is open source (GPL v3).

## AutoStakkert!: open and analyse

This step loads the recording into AS!, locks onto the target, and gives every frame a quality score.

1. Download the stable release from the [AutoStakkert! official download page](https://www.autostakkert.com/wp/download/) (currently 4.0.11; 4.0.13 is marked beta). Unzip and run it; there is no installer.
2. Click **Open** and choose the SER or AVI file.
3. Set **Image Stabilization** for the target:
   - **Planet (COG)**: the whole planet is in the frame against a black background.
   - **Surface**: close-ups of the Moon or Sun where the surface fills the frame. With Surface selected a box appears on the image; drag it to a high-contrast spot such as a crater rim.
4. Leave **Quality Estimator** on **Local (AP)**. Keep **Noise Robust** at its default; raise it to 6–8 for dark, noisy recordings.
5. Click **1) Analyse**. AS! scores and aligns every frame; a few thousand frames take a minute or two.

## Choosing how many frames to stack

This step decides how many frames go into the stack. Fewer frames give sharper detail but more noise; more frames give a smoother image but let blurred frames in.

After analysis a quality graph appears:

- **Jagged line**: quality in recording order. It shows when the seeing was better or a cloud passed.
- **Green line**: all frames sorted from best to worst. The best frames are on the left.

How to judge it:

- Green line flat at first and dropping only near the end: good seeing, stack 30–50%.
- Green line sloping down from the start: average seeing, stack 10–20%.
- Green line steep and the other line jumping up and down: poor seeing, stack only 5–10%, or set a fixed number of **Frames**, around 200–500.

Enter the percentage in **Frame percentage to stack** under **Stack Options**. You can enter several values (for example 10, 25 and 50); AS! writes a separate result for each, so you can compare them afterwards.

## Placing alignment points

This step places alignment points (APs) on the image. Turbulence distorts each part of the frame differently, so AS! aligns each point separately and then combines them.

1. Choose an **AP Size**. The larger the target on screen and the better the seeing, the smaller the points can be:
   - Planet 200–400 pixels across: start around 50.
   - Lunar or solar surface close-ups: start with 50–100.
2. Leave **Min Bright** at its default so AS! does not place points on the black background.
3. Click **Place AP grid**. Points will cover the target. The planet's limb needs points too, or the edge will be soft.

> Points that are too small align noise as if it were detail and leave a grid of seams; points that are too large cannot correct local distortion. When unsure, start in the middle and compare stacks.

## Stacking and output

This step runs the stack and writes a TIFF. The result looks smoother and slightly softer than a single frame; that is normal, and the detail comes out in the next step.

1. Under **Stack Options**, check that:
   - The output format is **TIF** (16-bit).
   - **Normalize Stack** is ticked, so outputs at different percentages have matching brightness and are easy to compare.
   - **Drizzle** is **Off**. Drizzle (1.5× or 3×) only helps undersampled images such as short-focal-length lunar mosaics or low-magnification solar images; for most planetary recordings it does little and makes files much larger.
   - **Sharpened** saves an extra quick-sharpened copy. Use it only as a preview; do the real sharpening in the next step.
2. Click **3) Stack**.
3. Results go into a new folder next to the recording. The folder and file names include the stack percentage (for example `AS_P25`), so you can tell them apart.

## RegiStax: wavelet sharpening

This step sharpens the stacked image with RegiStax 6 wavelets. Wavelets split the image into layers by detail size so each can be boosted separately.

1. Download version 6.1.0.8 from the [RegiStax official page](https://www.astronomie.be/registax/). RegiStax is no longer developed; its author has split the wavelet part out as waveSharp, linked from the same page.
2. In RegiStax click **Select** and open the TIFF from AS!. A single image goes straight to the **Wavelet** tab.
3. Start with **Linear** wavelets and 6 layers.
4. Move the sliders up slowly starting from layer 1, setting **Denoise** to 0.1–0.2 on each layer to hold back noise:
   - Layers 1–2: the finest detail, and the most noise. Use only a little.
   - Layers 3–4: mid-sized structure such as Jupiter's belts or crater rims. These are usually the main ones to adjust.
   - Layers 5–6: large-scale brightness. Usually left alone.
5. When to stop: at 100% zoom, edges are crisp, there are no alternating light and dark halos, and the background is not grainy.
6. Planets shot with a colour camera often have a red fringe on one side and blue on the other (atmospheric dispersion). Click **RGB Align** to correct it.
7. Click **Do All** to apply every setting, then **Save image** to save as TIFF or PNG.

## ImPPG: deconvolution and solar images

This step covers a second way to sharpen. ImPPG uses Lucy-Richardson deconvolution, which looks more natural than wavelets, and it can apply one set of settings to many images at once, which suits solar sequences.

> **Safety reminder**: this section only processes images you have already captured. When imaging the Sun, the front of the telescope must have a proper objective-end solar filter, and the finder must be capped. Read [Solar observing safety](tutorial:solar-safety) before you start.

1. Download and install version 2.1.0 from the [ImPPG official page](https://greatattractor.github.io/imppg/).
2. Use **File → Open** to load the TIFF from AS! (FITS and PNG also work).
3. **Lucy-Richardson deconvolution**:
   - **Sigma**: matches how blurred the image is. Start with 1.0–2.0. Too high causes halos; too low does almost nothing.
   - **Iterations**: start with 30–50. More iterations sharpen further but also boost noise.
4. **Unsharp masking**: adjusts large-scale contrast. Add only a small amount, or skip it at first.
5. **Tone curve**: adjusts brightness. For solar Hα images the curve is often shaped so both prominences and the disc are visible.
6. Save the settings with **File → Save settings**, then use **File → Batch processing** to apply them to a whole set of images.
7. Save as 16-bit TIFF to keep the most data for later colouring or mosaicking.

## Troubleshooting

**The stack is as blurred as a single frame**
- Symptom: stacking adds no detail and sharpening brings none out.
- Cause: the recording was out of focus or the seeing was too poor; or the stack percentage is too high and includes many blurred frames.
- Fix: check the quality graph and stack 5–10% instead. If it is still soft, the problem is the recording; get focus and exposure right before the next capture.

**Grid seams or local distortion**
- Symptom: square boundaries are visible on the planet or Moon, or one patch is shifted.
- Cause: alignment points are too small and align noise as detail; or in Surface mode the reference box sits on a low-contrast area.
- Fix: increase AP Size and stack again; in Surface mode move the reference box to a crater, sunspot or other high-contrast feature.

**Light and dark halos along edges**
- Symptom: a bright or dark ring just outside the planet's limb, or white edges on crater rims.
- Cause: over-sharpening; RegiStax layers 1–2 pushed too far, or ImPPG Sigma or Iterations too high.
- Fix: go back to the unsharpened TIFF, halve the values and increase slowly; stop before halos appear.

**Heavy grain**
- Symptom: after sharpening, the background and flat areas are covered in speckles.
- Cause: too few frames stacked; gain too high during capture; no Denoise on the fine wavelet layers.
- Fix: double the stack size and compare; raise RegiStax Denoise to 0.2–0.3; next time lower the gain and record longer.

**Red on one side of the planet, blue on the other**
- Symptom: in colour images the top and bottom edges of the planet have different colours.
- Cause: the target is low, and the atmosphere acts like a prism, bending each colour to a different position.
- Fix: RegiStax RGB Align corrects most of it; the real fix is to wait until the target is higher, or add an atmospheric dispersion corrector (ADC) when capturing.

## Further reading

- [AutoStakkert! official site](https://www.autostakkert.com/)
- [RegiStax official page](https://www.astronomie.be/registax/)
- [ImPPG official page](https://greatattractor.github.io/imppg/)
- [Getting started with SharpCap](tutorial:sharpcap-basics)
- [Solar observing safety](tutorial:solar-safety)
