# Getting started with PHD2 guiding

PHD2 is free, open-source autoguiding software. A small camera watches one star; whenever the star drifts, PHD2 sends a correction to the mount so stars stay round in long exposures. This tutorial starts with an equipment profile, goes through calibration and reading the guide graph, and ends with the two most common problems: declination backlash and lost stars. Steps were checked against PHD2 2.6.14; menu names refer to the English interface.

## Before you start

This step makes sure the gear and mount are ready to guide. Guiding corrects small errors; it does not replace balance and polar alignment.

- Download the installer from the [official PHD2 downloads page](https://openphdguiding.org/downloads/), not from third-party mirrors.
- **Install drivers first**: the guide camera driver (ZWO, QHY, Player One and others) and the mount's ASCOM driver (for example EQMOD or the maker's ASCOM driver). Install the ASCOM Platform itself as well.
- **Polar-align first**: with the error within a few arcminutes, guiding gets much easier. See [polar alignment in Getting started with SharpCap](tutorial:sharpcap-basics).
- **Balance**: make the RA axis slightly east-heavy (so the gears always push against the same side) and the Dec axis as balanced as you can.
- **Tie down cables**: cables tugging on the guide scope or camera are a common cause of sudden jumps in the guide graph.
- Set the mount's **guide rate** to 0.5× sidereal or higher, in the hand controller or the ASCOM driver settings.

## Creating an equipment profile

This step tells PHD2 about your camera and guide scope so it can work out suitable calibration settings.

The **New Profile Wizard** opens the first time you start PHD2 (later you can reopen it from the **Connect Equipment** window under **Manage Profiles → New using Wizard**). Fill in, in order:

1. **Guide camera**: choose your guide camera. For **Pixel size** enter the camera's pixel size in microns; press **Detect** to read it automatically, or look it up in the camera specs.
2. **Guide scope focal length**: in millimetres. With an off-axis guider (OAG), enter the main telescope's focal length.
3. **Mount**: choose the mount's ASCOM driver. Choose **On-camera** only if you must use an ST-4 guide cable.
4. **Mount guide speed**: enter the guide rate you set on the mount (for example 0.5×).
5. At the end you can tick **Build dark library** to take darks (cover the guide scope or camera).

> **Connect the mount through ASCOM rather than an ST-4 cable.** ASCOM tells PHD2 where the telescope points and which side of the pier it is on, so calibration can be reused after slewing to a new target or a meridian flip instead of being redone every time.

The wizard shows the **guide pixel scale** (arc-sec/px), calculated as 206.265 × pixel size (µm) ÷ focal length (mm). For example, 3.75 µm pixels on a 200 mm guide scope give about 3.9 arcseconds per pixel. A guide pixel scale within 2–3 times that of the main camera guides normally.

## Connecting equipment

This step actually connects PHD2 to the camera and mount.

1. Click the **USB icon (Connect Equipment)** at the left of the toolbar.
2. Pick the profile you just created at the top and click **Connect All**.
3. When the button next to each device reads **Disconnect**, it is connected. Click **Close**.

> Only one program can use the guide camera at a time. If PHD2 does not list the camera, close SharpCap or other capture software and try again. The mount can be shared between programs through ASCOM (some drivers need an ASCOM hub or the maker's tool).

## Choosing a star and exposure

This step picks a star that is good to track and sets the guide exposure.

1. In the exposure menu at the bottom choose **2 s** (start anywhere from 1–3 seconds) and click the **Loop** button.
2. Once stars appear, focus: the smaller and rounder the star, the better. Lock the guide scope afterwards so focus does not creep during the night.
3. Press **Alt+S** (or **Guide → Auto-select Star**) to let PHD2 pick a star, or click on a star yourself.
4. The selected star gets a green box. Open **View → Star Profile** to check it: **SAT** means the star is saturated, so pick a fainter star or shorten the exposure; if the **SNR** is low (say below 10), pick a brighter star or lengthen the exposure.

Choosing the exposure:

- Too short (under 1 second): atmospheric seeing is mistaken for tracking error and the mount ends up "chasing the seeing".
- Too long (over 5 seconds): corrections come too far apart, and mounts with large periodic error cannot keep up.
- Most setups settle somewhere between 1 and 4 seconds.

## Calibration

This step teaches PHD2 which way, and how fast, the star moves on screen when it sends east or north commands. Guiding is impossible without it.

1. Point the telescope **near the celestial equator (declination −20° to +20°) and near the meridian (within ±1 hour of hour angle)**. Calibrating at high declination makes the RA measurement inaccurate.
2. With a guide star selected, click the **Guide button (target icon)**. If there is no usable calibration, PHD2 calibrates first.
3. Calibration runs in this order: push west, return east, clear Dec backlash, push north, return south. The status bar shows the current step and count.
4. It takes about 1–3 minutes, then guiding starts straight away.

Afterwards check it with **Tools → Review Calibration → Show Calibration Data**:

- The RA and Dec lines should be **roughly perpendicular**, with **about 8–15 steps** in each direction.
- If PHD2 shows a calibration warning (for example axes not perpendicular, too few steps, or an unusual Dec rate), read it first. Common causes are cable drag, large Dec backlash or poor polar alignment; fix those and calibrate again.

With the mount connected through ASCOM you usually **do not need to recalibrate** for a new target; PHD2 adjusts for declination and side of pier. After rotating the guide camera, or changing the guide scope, camera or mount settings, recalibrate: hold **Shift** while clicking the Guide button and PHD2 discards the old calibration and runs a new one.

## Reading the guide graph

This step shows how to tell from the graph whether guiding is good, and which axis is the problem.

Open the graph with **View → Graph Display**. In the graph's **Settings** button set the units to **arc-sec**, so you can compare directly with the main camera.

- **Blue is RA**, **red is Dec**, and the horizontal line in the middle is zero; the closer the lines stay to zero, the better.
- The **RMS** values under the graph are the average error over the visible period: one each for **RA** and **Dec**, and **Tot** for both combined.
- Rule of thumb: **Tot RMS below the main camera's pixel scale** is acceptable, and **about half of it or less** is good. For example, with a main camera at 1.5 arcseconds per pixel, a Tot RMS under 1.5 is acceptable and around 0.75 is good.
- Set the graph's time span (x axis) to 100–200 points and watch for at least a few minutes before drawing conclusions. A single spike is usually wind or a bump.

Finding the cause from the shape:

- **Slow, regular waves in RA**: the gears' periodic error. Adjust the exposure so corrections keep up; if the mount supports periodic error correction (PEC), consider using it.
- **Fast, ragged sawtooth**: seeing or wind. Lengthen the exposure to 2–4 seconds, or raise **Min Move**.
- **Dec drifting steadily one way**: polar alignment error. Redo polar alignment.
- **Dec not moving for a long time, then overshooting**: backlash; see Troubleshooting.

## Guiding Assistant

This step has PHD2 measure your mount and sky and suggest settings. When you do not know where to start tuning, run the Guiding Assistant first.

1. While guiding, open **Tools → Guiding Assistant** and click **Start**. Corrections are paused during the measurement so the star drifts freely.
2. Let it run for at least **2 minutes**, then click **Stop**. With **Measure Declination Backlash** ticked it then measures Dec backlash, which takes a few more minutes.
3. The results list seeing, an estimate of polar alignment error, Dec backlash, and recommended settings such as **Min Move**. Click **Apply** to use the recommendations.

The polar alignment estimate is useful as a check, but use a dedicated polar alignment tool for the actual alignment.

## Troubleshooting

**Declination backlash (DEC backlash)**
- Symptom: after a Dec correction changes direction, the red line does not respond for several seconds or even tens of seconds, then suddenly shoots past zero; calibration shows odd Dec step counts or a backlash-related warning.
- Cause: there is play between the Dec gears; when the direction reverses the play has to be taken up before the star moves.
- Fix:
  1. Run the Guiding Assistant with **Measure Declination Backlash** ticked to see how large the backlash is.
  2. Adjust the Dec worm mesh mechanically (follow the mount manual; if you are not comfortable doing so, ask the dealer).
  3. Switch to **one-direction Dec guiding**: under **Brain icon → Algorithms** change **Dec guide mode** from **Auto** to **North** or **South**. Leave the polar alignment slightly off on purpose so Dec always drifts one way, and PHD2 only corrects the other way, so the gears never reverse. To choose the direction, watch for a few minutes which way Dec drifts and choose the opposite.
  4. For moderate backlash you can enable the **backlash compensation** the Guiding Assistant recommends. With large backlash compensation tends to overshoot, so prefer the previous two options.

**Star lost**
- Symptom: a "Star lost" message appears, the green box turns red and guiding stops.
- Causes and fixes:
  - Clouds or trees in the way: wait for the cloud to pass; PHD2 resumes on its own when the star comes back.
  - Star too faint (**low SNR**): pick a brighter star, lengthen the exposure, or under **Brain icon → Guiding** tick **Use multiple stars** (multi-star guiding tracks several stars, so losing one briefly does not stop guiding).
  - **Mass changed** (the star's brightness changed suddenly): common with thin cloud or a partly saturated star. If the star is saturated pick a fainter one; in unsettled weather you can turn off **Star Mass Detection** in the settings.
  - The star jumped too far, outside the search region: check for cable drag, wind or a loose tube; if needed, enlarge **Search region** under **Brain icon → Guiding**.

**Calibration fails or has too few steps**
- Cause: guide rate too low or too high, an unsuitable calibration step, or the telescope pointing at high declination.
- Fix: move the telescope near the celestial equator and meridian; make sure the mount's guide rate is 0.5× or higher and matches the profile; use **Advanced** next to **Calibration Step** under **Brain icon → Guiding** to recalculate the step.

**A hot pixel is picked as the guide star**
- Cause: without darks, fixed hot pixels look like stars.
- Fix: build a dark library with **Darks → Dark Library** (cover the guide scope) and tick **Darks → Use Dark Library**.

## Further reading

- [PHD2 user manual](https://openphdguiding.org/manual/)
- [PHD2 Best Practices (official recommendations)](https://openphdguiding.org/phd2-best-practices/)
