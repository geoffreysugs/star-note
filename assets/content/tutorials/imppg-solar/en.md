# Processing solar images with ImPPG

ImPPG is an open-source (GPL v3 or later) image processor. Deconvolution, unsharp masking and a tone curve bring out detail in stacked solar images, and one group of settings can be applied to a whole series. Checked against ImPPG 2.1.0. For planets and the Moon, see [Planetary and lunar stacking](tutorial:lucky-imaging-stacking).

## Safety and source images

This step makes sure the images were taken safely and are worth processing.

> **Safety**: when imaging the Sun, an ordinary telescope must have a certified solar filter on its objective end; a hydrogen-alpha telescope or filter set must be fully assembled as the maker instructs, with no part missing. Cap or remove the finder. Read [Solar observing safety](tutorial:solar-safety) before you record. This guide only processes images already captured.

- Unsharpened 16-bit TIFFs stacked in AutoStakkert! work best. ImPPG also reads FITS, PNG, BMP, JPEG and TGA.
- Do not deconvolve an image already sharpened elsewhere; noise and halos double up.
- For several images from one session, name the files in capture order so batch processing and alignment stay in order.

Download version 2.1.0 from the [official ImPPG page](https://greatattractor.github.io/imppg/).

## Deconvolution

This step uses Lucy-Richardson deconvolution to recover detail blurred by the atmosphere.

1. Open an image with a sunspot or clear texture.
2. Under **Lucy-Richardson deconvolution**, adjust:
   - **Sigma**: the amount of blur. Try 1.0–2.0 first. Too high gives halos; too low shows no change.
   - **Iterations**: start with 30–70. More is sharper and also noisier.
3. If light and dark rings appear at edges, lower Sigma first, or tick the **Prevent ringing** option.
4. Zoom to 100% and check sunspot edges and granulation.

![ImPPG main window: deconvolution and unsharp mask settings on the left, a sharpened sunspot group at 100% on the right](images/main-window.webp)

*Sun image in the screenshot: NASA/SDO (HMI), 9 May 2024.*

## Unsharp masking

This step adjusts medium-scale contrast.

- **Sigma** sets the size of the structure enhanced, **Amount** the strength; 1.0 does nothing.
- With a bright disc and a dim limb, use adaptive mode: bright and dark areas get different strengths, so noise in dark sky is not amplified.
- Use less rather than more. Back off as soon as grain shows when zoomed.

## Tone curve and prominences

This step decides how brightness maps to the output.

- Surface texture: a gentle S-curve adds midtone contrast.
- Prominences: only hydrogen-alpha equipment records them; white-light images do not contain any. They are far dimmer than the disc. Lift the shadow part of the curve until they show, without turning the disc into flat white.
- To keep both, process twice (once for the disc, once for prominences) and composite in another image editor.

## Alignment and batch processing

This step turns a whole session into a consistent series.

1. Tune settings on one representative image and save them with **File → Save processing settings...**.
2. Use **File → Batch processing...** to apply the same settings to the whole set.
3. If the images are shifted relative to each other, use **Tools → Align image sequence...**; choose solar limb alignment for full-disc or limb views.
4. Output 16-bit TIFF to keep the tonal range, and convert later if you make an animation.

![Batch processing window: file list, settings file, output folder and output format](images/batch-processing.webp)

The output format starts at BMP 8-bit; change it to TIFF 16-bit.

## Troubleshooting

**Bright line around the limb**
- Symptom: a clear white rim just outside the disc.
- Cause: Sigma or iteration count too high.
- Fix: lower them; turn on the ringing prevention option.

**Heavy grain in the sky and around prominences**
- Symptom: dark areas full of speckle.
- Cause: too few frames stacked, or unsharp masking also boosting shadows.
- Fix: use adaptive unsharp masking to reduce strength in shadows; record longer next time and stack more frames.

**Batch output flickers in brightness**
- Symptom: an animation pulses.
- Cause: exposure differed between recordings, or thin cloud passed.
- Fix: keep exposure and gain fixed while recording; drop cloudy frames.

## Further reading

- [ImPPG official page](https://greatattractor.github.io/imppg/)
- [Planetary and lunar stacking](tutorial:lucky-imaging-stacking)
- [Getting started with SharpCap](tutorial:sharpcap-basics)
- [Solar observing safety](tutorial:solar-safety)
