# Advanced planetary processing: tuning stacks and sharpening

Once you have made a first stack in AutoStakkert!, this shows how to use controlled comparisons to find the frame count, alignment points and wavelet settings that suit your equipment. Checked against the official download pages and documentation of AutoStakkert! 4.0.11 and RegiStax 6.1.0.8. The official AutoStakkert! guide was written for version 2, so controls may sit elsewhere in version 4. For the basics see [Planetary and lunar stacking](tutorial:lucky-imaging-stacking).

## Set up a fair comparison

This step holds everything else still so you know which change helped.

- Pick a recording made in fair to good seeing and produce a baseline result.
- Change one thing at a time: frame count, alignment point size, noise setting or wavelets.
- Keep every **unsharpened** output and compare them with the same wavelet settings.
- Put the percentage and alignment point size in the file name.
- Compare the same detail at 100%, such as a belt edge or a small crater.

## Choose frame counts from the quality graph

This step narrows the range worth trying.

The graph after analysis has two lines: the jagged one is quality in recording order, and the green one is quality sorted from best to worst.

1. A sorted line that falls slowly means many good frames, so try higher percentages.
2. A sorted line that drops sharply at the start means take only the first part.
3. The recording-order line shows which period was steadier and whether cloud passed.
4. Enter several percentages or frame numbers at once to get several stacks to compare.
5. More frames mean less noise and stand stronger sharpening; fewer may be crisper but grainier. Judge after sharpening.

## Tune the alignment points

This step deals with local distortion from the atmosphere.

- **AP Size**: small points follow fine distortion but lose their way with noise, faint targets or poor seeing. Start in the middle and try one step each way.
- **Min Bright**: keeps points off the black sky.
- For planets you can place points by hand: overlap neighbours slightly and keep them away from the limb.
- Check for points on moons, the terminator or featureless areas and right-click to remove them.
- **Noise Robust**: low for detailed, clean recordings; higher for noisy ones.

## Reference frame and other options

This step covers settings that are easy to misuse.

- **Planet (COG)** is for a whole planet and **Surface** for lunar close-ups. If a lunar recording jumps a lot, try **Improved Tracking**.
- Start with the automatic reference size. For very long recordings the reference can be limited to frames around the middle.
- **Normalize Stack** gives the different percentages the same brightness.
- **Drizzle** is worth considering only for undersampled data and costs time and disk space.
- **RGB Align** corrects colour separation from a colour camera.
- Recordings with the same settings can be batch processed, then keep the best few.

## More from RegiStax wavelets

This step balances detail and noise with per-layer denoising and linked layers.

1. Open the unsharpened TIFF and go to the **Wavelet** tab.
2. For a large image preview a processing area, then press **Do All** for the whole frame.
3. The Gaussian wavelet filter gives more control over each layer.
4. Each layer has its own **Denoise**. Add it to layer 1 first, then layer 2 if grain remains.
5. **Use Linked Wavelet Layers** feeds each layer with the denoised and sharpened result of the one before. The same slider values act much more strongly and show more noise, so retune after ticking it.
6. Save the settings as a scheme and load it next time as a starting point.
7. RegiStax 6 is no longer developed. The same author's waveSharp continues the wavelet tool and is linked from the official page.

## Check before you believe it

This step stops false detail being taken as a discovery.

- Features seen in two independent recordings from the same night are more trustworthy.
- Fine lines, concentric rings or double edges present in only one result are probably sharpening artefacts.
- Combining data over a longer span blurs rotation; that needs derotation software such as WinJUPOS.
- When sharing, give the date, time, equipment and number of frames stacked.

## Troubleshooting

**Patches look melted or displaced**
- Symptom: one area is softer than its surroundings or shows seams.
- Cause: points too small or on featureless areas, or too few frames.
- Fix: enlarge AP Size, remove the bad points, raise the percentage.

**An extra ring outside the limb**
- Symptom: a bright ring or second edge.
- Cause: too much sharpening, or points too close to the limb.
- Fix: reduce the fine wavelet layers and move points inwards.

**More frames give less detail**
- Symptom: smooth but soft.
- Cause: too many blurred frames, or a recording so long that the planet rotated.
- Fix: lower the percentage or split the recording.

## Further reading

- [AutoStakkert! official guides](https://www.autostakkert.com/wp/guides/)
- [RegiStax official page](https://www.astronomie.be/registax/)
- [Planetary and lunar stacking](tutorial:lucky-imaging-stacking)
