# Getting started with N.I.N.A.

N.I.N.A. (Nighttime Imaging 'N' Astronomy) is free, open-source deep-sky imaging software for Windows. It brings the main camera, filter wheel, motorised focuser, mount and guiding software into one program, then follows the sequence you build: centre the target, focus, capture, until dawn or until the target sets. This tutorial walks through a first session: equipment setup, framing and plate solving, autofocus, and the imaging sequence. Steps were checked against N.I.N.A. 3.2; menu names follow the English interface.

## Before you start

This step makes sure the gear and the other programs are ready. N.I.N.A. coordinates everything, but each device has to work on its own first.

- Download the installer from the [official N.I.N.A. downloads page](https://nighttime-imaging.eu/download/). The page offers Release, Beta and Nightly builds; pick **Release** for your first install.
- **Install drivers first**: the ASCOM Platform, your mount's ASCOM driver, and the drivers for camera, filter wheel and focuser. N.I.N.A. supports common ZWO and QHY cameras natively, but the vendor drivers still need to be installed.
- **Guiding**: follow [Getting started with PHD2 guiding](tutorial:phd2-basics) until PHD2 can calibrate and guide steadily on its own. N.I.N.A. only starts, pauses and dithers the guider; it will not tune guiding for you.
- **Plate-solving software**: install ASTAP and a star database sized for your field of view (for example D50). Installing ASTAP and choosing a database is covered in [Getting started with ASTAP](tutorial:astap-basics); here we only cover the N.I.N.A. side.
- **Polar alignment**: within a few arcminutes. Use [the polar alignment section of Getting started with SharpCap](tutorial:sharpcap-basics), or a polar alignment plugin for N.I.N.A.

## Profile and basic data

This step tells N.I.N.A. where you are and what optics you use. Plate solving and autofocus both depend on these numbers; wrong values mean repeated failures.

Every setting lives in a **profile**, which you can add, copy and switch in **Options → General**. Use one profile per telescope and camera combination.

1. **Options → General**: enter your site **latitude, longitude and elevation**. You can also sync these from the mount once it is connected, but make sure both agree; a large mismatch throws off pointing and meridian flip timing.
2. **Options → Equipment → Telescope**: enter the main scope **focal length** (mm) and **focal ratio**. With a reducer or barlow, enter the effective focal length, for example 480 for a 600 mm scope with a 0.8× reducer.
3. The camera **pixel size** is usually read automatically once the camera connects; confirm it in **Options → Equipment → Camera**.
4. **Options → Imaging**: set the image folder, file name pattern and file format. For deep-sky work use **FITS** or **XISF**; stacking programs read both.

## Connecting equipment

This step makes N.I.N.A. actually talk to each device.

1. Open the **Equipment** tab. The left side lists **Camera**, **Filter Wheel**, **Focuser**, **Rotator**, **Telescope**, **Guider** and more.
2. For each one, pick the device from the drop-down at the top and press the **connect button (plug icon)** next to it. Once connected, the device status appears below.
3. **Camera**: set the **cooling target temperature** (for example -10 °C; use a warmer value in summer — pick a temperature the camera reaches reliably every night) and check **Gain** and **Offset**. If unsure, start near the manufacturer's "unity gain".
4. **Telescope**: choose the mount's ASCOM driver and connect. Check that the coordinates shown match the hand controller.
5. **Guider**: choose **PHD2** and connect. PHD2 must already be running with its equipment connected, or enter the PHD2 program path in the guider settings under **Options → Equipment** so N.I.N.A. can start it.

Your device choices are stored in the profile. Next time, use the connect-all button to connect everything at once instead of one by one.

> Only one program can control the main camera at a time. If N.I.N.A. does not list the camera, close SharpCap or other capture software first.

## Plate solving setup

This step lets N.I.N.A. take one frame and work out where the scope is really pointing. Centring on a target and getting back on target after a meridian flip both rely on it.

1. Open **Options → Plate Solving**.
2. Set both **Plate Solver** and **Blind Solver** to **ASTAP**, and check that the path to the ASTAP program is correct.
3. Set **Exposure Time** to 2–10 s: the frame should show a few dozen clear stars. Go longer under heavy light pollution or with narrowband filters; **Filter** lets you solve through a bright filter such as L.
4. Start with a **Pointing Tolerance** of 1–2 arcminutes. Too small and N.I.N.A. keeps re-shooting; too large and the target lands in a different place each night.
5. Tick **Use Blind Solver For Failures** so a failed normal solve is retried with a whole-sky search.

Take a test frame in the **Imaging** tab and solve it once by hand with the solve button in the Plate Solve panel. A successful solve shows coordinates, rotation and pixel scale. **If the pixel scale is close to your own calculation (206.265 × pixel size in µm ÷ focal length in mm)**, focal length and pixel size are set correctly.

## Framing and centring a target

This step uses the Framing Assistant to decide what the frame should contain and how the camera should be rotated, then lets the mount centre on it precisely.

1. Open the **Framing Assistant** tab. Type a target name (for example **M42**) or coordinates.
2. Choose an image source and press **Load Image** to load a survey image of that area. If the connection is unreliable, use the offline sky map instead.
3. The rectangle is your camera's field of view, sized automatically from focal length and pixel size. Drag it to compose the shot and adjust the **rotation** to orient the target. If the target does not fit in one frame, set the number of **horizontal and vertical panels** for a mosaic.
4. Press **Slew and center**. N.I.N.A. slews the mount, takes a frame, solves it, syncs, and corrects again if needed until the error is within the Pointing Tolerance.
5. When you are happy with the framing, use **Add target to sequence** to add the target (coordinates and rotation) to the imaging sequence.

> With a motorised rotator, N.I.N.A. turns the camera to the framed angle. Without one, rotate the camera by hand when prompted after centring, then centre again to confirm the angle.

## Autofocus

This step lets the motorised focuser find best focus by itself and refocus after the temperature drops or the filter changes. Without a motorised focuser, skip this and focus by hand.

How it works: N.I.N.A. moves a few steps inward and outward from the current position, takes a frame at each point, measures star **HFR** (half-flux radius; smaller stars give lower values), and fits a V- or U-shaped curve. The lowest point of the curve is focus.

1. **Focus roughly by hand first**: autofocus only fine-tunes near focus, and starting far off can leave it with no stars to measure.
2. Open **Options → Autofocus**. The main settings are:
   - **AF Method**: keep the default **Star HFR**.
   - **Autofocus Step Size**: how many focuser units each step moves.
   - **Autofocus Initial Offset Steps**: how many steps to go out on each side; usually 4–5.
   - **Default Autofocus Exposure Time**: exposure per point, long enough to show plenty of stars; usually 2–5 s, longer for narrowband filters.
   - **Backlash Compensation Method**: set this if the focuser has backlash.
3. Run autofocus from the autofocus panel in the **Imaging** tab and look at the shape of the curve.

Checking the step size: **the HFR at both ends of the curve should be roughly 2–3 times the minimum**, giving a symmetric V. If the ends are nearly flat, the step is too small; increase it. If the stars at the ends are too blurred to detect and points are missing, the step is too large; reduce it.

> Find a starting step size by hand: from focus, move a fixed number of units at a time and note how far you need to go before stars are clearly bigger. Divide that distance by Initial Offset Steps for a good starting step size.

## Imaging sequence

This step turns everything above into a plan for the night that runs on its own after one press of Start.

N.I.N.A. has two sequencers: the **Legacy Sequencer** (the older table layout) and the **Advanced Sequencer** (building blocks). New users should go straight to the Advanced Sequencer and start from the built-in **Deep Sky Object** template.

The Advanced Sequencer has three areas:

- **Start**: cool the camera (**Cool Camera**) and unpark the mount (**Unpark Scope**).
- **Target**: the target added from the Framing Assistant. Inside, the usual order is centre on the target (**Slew and center**), focus (**Run Autofocus**), start guiding (**Start Guiding**), then **Smart Exposure** to set the filter, exposure length, frame count and how often to dither.
- **End**: stop guiding, park the mount (**Park Scope**) and warm the camera (**Warm Camera**). Warm it slowly to avoid condensation.

Then add **Triggers** and **Loop Conditions** so the sequence copes with the whole night:

- **Meridian Flip**: when the target crosses the meridian, flip, re-centre and restart guiding. The related settings are in **Options → Imaging**.
- **Autofocus After Temperature Change** or **Autofocus After Filter Change**: refocus when it gets colder or the filter changes.
- **Dither After Exposures**: every few frames PHD2 shifts the pointing slightly, so stacking can remove fixed-pattern noise and hot pixels; usually every 1–3 frames.
- **Loop Until Time**: stop at a set time (for example the start of astronomical dawn).

Choosing an exposure length: for a first run try 60–180 s. The histogram peak should sit clearly away from the left edge and bright star cores should not be widely saturated. The steadier the guiding and the darker the sky, the longer each frame can be.

Save before pressing **Start** (a sequence can be saved as a file or a template and loaded next time). For the first few nights, watch the first round: centring, focus, guiding and the first frame should all look right before you leave it running.

## Troubleshooting

**Plate solving fails**
- Symptom: solves keep failing, or Slew and center retries over and over.
- Cause: wrong focal length or pixel size, too few stars or poor focus, or a star database that does not cover your field of view.
- Fix: check focal length (including any reducer) and pixel size in **Options → Equipment**; lengthen the solve exposure or use a bright filter; focus by hand first; make sure the ASTAP database is installed and suits your field. If all of that is right, do one blind solve and sync the mount; normal solving usually works again afterwards.

**Autofocus curve lopsided or failing**
- Symptom: the curve has only one side, its lowest point sits at the edge, or N.I.N.A. reports a failed autofocus and returns to the starting position.
- Cause: starting too far from focus, an unsuitable step size, focuser backlash, or clouds or moonlight spoiling the star measurements.
- Fix: focus roughly by hand before running; adjust Step Size as described above; set Backlash Compensation; in unsettled weather lengthen the autofocus exposure or wait for clouds to pass.

**Guiding does not start, or the sequence waits after each dither**
- Symptom: the sequence stops at Start Guiding, or waits a long time after each dither before the next frame.
- Cause: PHD2 has no equipment connected, has not calibrated, or the settle condition after dithering is too strict.
- Fix: first confirm that PHD2 can start guiding on its own; in the guider settings under **Options → Equipment**, check the settle pixel threshold and timeout. A threshold of 1–2 pixels is typical.

**No meridian flip, or target lost after the flip**
- Symptom: after the target crosses the meridian the mount stops or hits the tripod, or the frame is off target after the flip.
- Cause: no Meridian Flip trigger in the sequence, the mount's own meridian limits disagree with N.I.N.A.'s settings, or plate solving fails.
- Fix: add **Meridian Flip** to the Target area; in **Options → Imaging** set the flip time inside the range the mount allows (for example a few minutes past the meridian) and enable re-centring after the flip; check in daylight that the scope does not hit the tripod near the meridian.

## Further reading

- [N.I.N.A. user documentation](https://nighttime-imaging.eu/docs/master/site/)
- [Getting started with PHD2 guiding](tutorial:phd2-basics)
