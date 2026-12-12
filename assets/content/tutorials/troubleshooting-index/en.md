# Troubleshooting index

When something goes wrong in the field, you usually know what looks wrong but not which tutorial to open. This index follows the order of a night out. Each entry starts from a **symptom**, gives the most common **causes** and **fixes** in brief, and links to the tutorial with the full explanation. One symptom can have several causes; work through them from the first.

## How to use this index

This section sets out the order to search in, so you don't change several settings at once and end up not knowing which one fixed the problem.

1. Work out which stage the problem appeared in: connecting, polar alignment and tracking, guiding, pointing, focusing, capturing, or processing afterwards.
2. Find the closest symptom in that section and go through the listed causes, **changing one thing at a time** and retrying before you judge the result.
3. If the same problem shows up at two stages (elongated stars, for example), start with **the earlier stage**. Until that is fixed, no amount of tuning later on will help.

## Connecting equipment

**The software doesn't list the camera or mount**
- Causes: the driver isn't installed, another program is using the device, or the USB cable or hub isn't supplying enough power.
- Fixes: install the manufacturer's driver and the ASCOM Platform first; close other capture or control software; plug into a USB port on the computer itself or use a powered hub.
- More: [Getting started with SharpCap](tutorial:sharpcap-basics), [Getting started with N.I.N.A.](tutorial:nina-basics)

**Low frame rate or dropped frames while recording**
- Causes: exposure too long, Capture Area too large, a USB 2 port, or a disk that can't write fast enough.
- Fixes: shorten the exposure and shrink the Capture Area; plug into a USB 3 port on the computer itself; record to an SSD and close other programs while recording.
- More: [Getting started with SharpCap](tutorial:sharpcap-basics)

## Polar alignment and tracking

**Polar alignment says there aren't enough stars**
- Causes: cloud or an obstruction, poor focus, too short an exposure, or too small a field of view.
- Fixes: make sure nothing blocks the view; lengthen the exposure to 2–4 seconds and raise the gain; refocus; switch to a guide scope with a wider field.
- More: [Getting started with SharpCap](tutorial:sharpcap-basics)

**Without guiding, stars slowly drift in one direction**
- Causes: a large polar alignment error, or the wrong tracking rate on the mount (lunar rate, for example).
- Fixes: polar-align again and get the error within 1–2 arcminutes; make sure the mount is tracking at sidereal rate.
- More: [Shooting M42 tonight](tutorial:m42-tonight)

## Guiding

**Guider calibration fails or takes too few steps**
- Causes: guide rate too low or too high, an unsuitable calibration step size, or the scope pointing at high declination.
- Fixes: move the scope near the celestial equator and the meridian before calibrating; make sure the mount's guide rate is at least 0.5× and matches the PHD2 profile; recalculate the step size with PHD2's calibration step wizard.
- More: [Getting started with PHD2 guiding](tutorial:phd2-basics)

**Dec keeps drifting one way on the guide graph and takes a long time to come back after a correction**
- Cause: declination backlash.
- Fixes: measure the backlash with the Guiding Assistant; switch to one-directional Dec guiding (set Dec guide mode to North or South so Dec always drifts one way and is only corrected the other way); with moderate backlash, enable backlash compensation; for mechanical adjustment of the worm mesh, follow the mount's manual.
- More: [Getting started with PHD2 guiding](tutorial:phd2-basics)

**PHD2 reports Star lost**
- Causes: cloud or trees in the way, a guide star that is too faint, a sudden change in star brightness (thin cloud or a saturated star), or the star jumping too far (cable drag, wind, a loose tube).
- Fixes: PHD2 resumes on its own once the cloud passes; pick a brighter star, lengthen the guide exposure or turn on multi-star guiding; pick a fainter star if it is saturated; check that cables and the tube are secure.
- More: [Getting started with PHD2 guiding](tutorial:phd2-basics)

**PHD2 picks a warm pixel as the guide star**
- Cause: no darks, so a fixed hot pixel gets selected and guiding looks "perfectly still".
- Fixes: cap the guide scope, build and enable a Dark Library in PHD2, then select a star again.
- More: [Getting started with PHD2 guiding](tutorial:phd2-basics)

**The N.I.N.A. sequence stalls at Start Guiding, or waits a long time after each dither**
- Causes: PHD2 isn't connected to its equipment or isn't calibrated, or the settle criteria after dithering are too strict.
- Fixes: confirm that PHD2 can start guiding on its own first; relax the settle threshold to 1–2 pixels and set a timeout.
- More: [Getting started with N.I.N.A.](tutorial:nina-basics)

## Pointing and plate solving

**Plate solving keeps failing**
- Causes: wrong focal length or pixel size, too few stars or poor focus, a star database that doesn't suit the field of view, too small a search radius, or hot pixels detected as stars.
- Fixes: check the focal length (including any reducer) and pixel size; lengthen the solve exposure and focus first; switch to a database suited to your field; widen the search radius, or run one blind solve and sync the mount.
- More: [Getting started with ASTAP](tutorial:astap-basics), [Getting started with N.I.N.A.](tutorial:nina-basics)

**The meridian flip doesn't happen, or the target is off after the flip**
- Causes: no Meridian Flip trigger in the sequence, the mount's meridian limits don't match N.I.N.A.'s settings, or plate solving fails after the flip.
- Fixes: add Meridian Flip to the sequence's Target section; set the flip time within what the mount allows and tick recentring after the flip; try a flip in daylight to make sure nothing hits the tripod.
- More: [Getting started with N.I.N.A.](tutorial:nina-basics)

## Focusing

**The autofocus curve is one-sided or autofocus fails**
- Causes: starting too far from focus, an unsuitable step size, focuser backlash, or cloud or moonlight disturbing the star measurements.
- Fixes: focus roughly by hand first; adjust the step size until the HFR at both ends of the curve is about 2–3 times the minimum; set up backlash compensation.
- More: [Getting started with N.I.N.A.](tutorial:nina-basics)

**Sharp early in the night, bloated stars later on**
- Causes: falling temperature shrinks the tube and shifts focus, or dew on the optics.
- Fixes: add autofocus after a temperature change to the sequence, or refocus by hand every hour or two; check the objective for fogging and fit a dew heater.
- More: [Shooting M42 tonight](tutorial:m42-tonight)

## Capturing

**The image is completely black or completely white**
- Causes: the lens cap is still on, exposure or gain is far off, or focus is a long way out.
- Fixes: remove the cap; lower exposure and gain if the image is white, raise them if it is black; find focus on a distant building in daylight first, and practise on the Moon at night.
- More: [Getting started with SharpCap](tutorial:sharpcap-basics)

**Stars are elongated in long exposures**
- Causes: unsteady guiding, polar alignment error, cables dragging on the tube, poor balance, or wind.
- Fixes: first check that the guiding RMS is no more than the main image scale; tidy the cables and rebalance; shorten subframes when it is windy. If stars are elongated in only one corner, the cause is usually optical tilt or wrong back focus rather than guiding.
- More: [Getting started with PHD2 guiding](tutorial:phd2-basics), [Shooting M42 tonight](tutorial:m42-tonight)

**The core of a bright nebula is blown out to solid white**
- Cause: no single exposure time can handle both a very bright core and faint outskirts.
- Fix: shoot a separate set of short exposures for the core and combine them afterwards.
- More: [Shooting M42 tonight](tutorial:m42-tonight)

## Deep-sky stacking and processing

**The Siril console says a file or folder can't be found**
- Causes: a misspelled subfolder name, an empty folder, or no working directory set.
- Fixes: make sure the four subfolder names match what the script expects (all lower case) and each contains files; select the project folder as the working directory again.
- More: [Deep-sky processing with Siril](tutorial:siril-deep-sky)

**Stacked stars are elongated or doubled**
- Causes: some lights have cloud, tracking errors or a bump, so registration can't find enough stars.
- Fixes: check each frame's FWHM and roundness in the registered sequence, drop the frames that are clearly worse and stack again.
- More: [Deep-sky processing with Siril](tutorial:siril-deep-sky)

**After flat calibration the corners get brighter, or dark rings appear**
- Causes: focus or camera angle changed before the flats were shot, or the flats are overexposed.
- Fixes: shoot flats after the lights without touching anything, with the histogram peak near the middle. Old flats that don't match can only be reshot.
- More: [Deep-sky processing with Siril](tutorial:siril-deep-sky)

**The image is covered in coloured specks**
- Cause: hot pixels. The darks' exposure, gain or temperature doesn't match the lights, or there are no darks.
- Fixes: reshoot darks under matching conditions; dithering during capture also greatly reduces leftover hot pixels.
- More: [Deep-sky processing with Siril](tutorial:siril-deep-sky)

**After stretching the background is grey or has a colour cast**
- Causes: the background gradient wasn't fully removed, or the black point is set too far left; a failed plate solve during colour calibration also throws the colours off.
- Fixes: go back to before the stretch and redo background extraction; when stretching, push the black point right to the left foot of the histogram peak; if colour calibration fails, check the focal length (including any reducer) and pixel size.
- More: [Deep-sky processing with Siril](tutorial:siril-deep-sky)

## Planetary and lunar stacking

**The stack is as blurry as a single frame**
- Causes: too high a stacking percentage, letting in many blurry frames; or the video itself was out of focus or shot in poor seeing.
- Fixes: look at the quality graph and stack only the best 5–10%; if it is still soft, the problem is in the recording, so get focus and exposure right before recording next time.
- More: [Planetary and lunar stacking](tutorial:lucky-imaging-stacking)

**Grid-like seams, rings at the edges, or heavy grain**
- Causes: seams usually mean alignment points that are too small; rings mean oversharpening; grain means too few stacked frames or too much gain while recording.
- Fixes: increase the alignment point size (AP Size) and restack; go back to the unsharpened image, halve the sharpening and build it up slowly; double the number of stacked frames and compare, and lower the gain when recording next time.
- More: [Planetary and lunar stacking](tutorial:lucky-imaging-stacking)

**One side of the planet is red and the other blue**
- Cause: atmospheric dispersion, worse the lower the target.
- Fixes: correct it with RGB alignment during processing; when capturing, shoot with the target as high as possible or use an atmospheric dispersion corrector (ADC).
- More: [Planetary and lunar stacking](tutorial:lucky-imaging-stacking)

## Spectroscopy

**Spikes that look like emission lines appear in the spectrum**
- Cause: hot pixels or cosmic rays left in the image.
- Fixes: open the 2D image and check whether that position is a single bright dot; if so, go back to the hot pixel and cosmic ray removal step. A real emission line runs the full height of the spectrum.
- More: [Getting started with spectroscopy in BASS Project](tutorial:bass-spectroscopy)

**The wavelength calibration error is small, but the target's lines are several Å off**
- Causes: too high a polynomial order in the fit, or the target and calibration images were taken with the equipment in a different state.
- Fixes: lower the fit order and check again; make sure the reference star or lamp was shot the same night without moving the camera or focus.
- More: [Getting started with spectroscopy in BASS Project](tutorial:bass-spectroscopy)

**After instrument response correction the continuum has waves or bumps**
- Causes: points used to trace the continuum fall on absorption lines, or the reference star was at a very different altitude from the target.
- Fixes: trace the curve again, skipping every line; shoot the reference star at an altitude close to the target's.
- More: [Getting started with spectroscopy in BASS Project](tutorial:bass-spectroscopy)
