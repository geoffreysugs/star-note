# Advanced PHD2: reading the graph and tuning

This is for people who can already calibrate and guide reliably: how to find the limiting factor from the graph and measurements, change one parameter at a time, and confirm the result from the log. The version was checked against the PHD2 2.6.14 download page and changelog; control names follow the official online manual (2.6.13), English interface.

## Return to a sound starting point

This step makes sure you tune from sensible settings, not from the leftovers of several nights of guessing.

- If calibration or guiding does not work yet, go back to [Getting started with PHD2 guiding](tutorial:phd2-basics).
- Press the **Brain** button to open Advanced Settings and, on the **Algorithms** tab, press **Reset** for each axis to restore the algorithm defaults.
- If the profile itself is doubtful, build a new one with the wizard under **Manage Profiles**; the old dark library can be imported from the **Darks** menu.
- When the graph is bad, check cable drag, loose parts, balance and polar alignment first. The manual warns that changing settings without knowing the cause usually makes things worse.

## Read the details of the graph

This step separates seeing, tracking errors and over-correction.

1. Open the guide graph from **View**. The buttons at the side set the number of points (**x**) and the vertical range (**y**); switch the units to arc-seconds under **Settings**.
2. The **RMS** values use the number of points currently shown and exclude the large moves caused by dithering. Compare two runs with the same number of points.
3. Tick **Corrections** to see the pulses actually sent. On a good night with healthy hardware, declination should have long stretches with no correction at all.
4. Tick **Trendlines** to see steady drift. If the declination trend climbs, use **South** for one-direction guiding; if it falls, use **North**.
5. **RA Osc** is the chance that the current RA move is opposite to the previous one. If it stays above 0.5, Min Move may be too small and you may be chasing the seeing.
6. Open **Star Profile** and look at **HFD** and the shape: a flat top means saturation; a wildly changing HFD means the star is too faint, the exposure too short, focus is off or seeing is poor.

## Measure with the Guiding Assistant

This step measures tonight's seeing, drift and declination backlash so that changes have a basis.

1. Point near the celestial equator and the meridian and start guiding.
2. Open **Tools → Guiding Assistant** and press **Start**. No corrections are sent while it measures, so the star wandering is expected.
3. Measure for at least 2 minutes; for a better polar alignment figure and RA periodic error, run it for about 10.
4. To measure backlash, tick **Measure Declination Backlash**. Pick a star with plenty of room to move north; if it leaves the search box during the test, enlarge **Search region** for the moment.
5. Read the recommendations before applying them. With 3 seconds or less of backlash the assistant may suggest backlash compensation; for more, look at mechanical adjustment or one-direction guiding first.

## Change one parameter at a time

This step picks the parameter from the symptom. Watch for a few minutes after each change and undo it if nothing improves.

By default right ascension uses the **Hysteresis** algorithm and declination uses **Resist Switch**.

- **Min Move** (in pixels): smaller deflections are ignored. Raise it when corrections are very frequent and keep reversing. The Guiding Assistant can fill in a value for tonight.
- **Aggressiveness**: the fraction of each correction actually sent. Lower it when the trace overshoots back and forth; raise it when an offset takes too long to come back.
- **Hysteresis** (RA): how much past corrections influence the next one. Higher is smoother but slower to follow a real change.
- **Fast switch for large deflections** (Dec): a deflection of more than three times Min Move reverses immediately. Untick it if declination jumps back and forth because of it.
- **Max RA duration / Max Dec duration**: the longest single guide pulse. Leave these alone without a clear reason.

Other algorithms:

- **LowPass2**: very conservative, suited to good seeing and well-behaved mounts, and recommended by the manual for high-precision encoder mounts.
- **Predictive PEC (PPEC)**: for right ascension; it learns periodic error and usually takes about two worm periods to become fully effective. It has to relearn after a large slew.
- **Z-filter**: harder to understand and not generally recommended.

## Dithering and multi-star guiding

This step makes guiding work with your capture software.

- **Dithering**: the **Global** tab offers **Random** or **Spiral** mode, **Dither RA only** and **Dither scale**. With heavy declination backlash, consider dithering in RA only.
- **Multi-star guiding**: **Use multiple stars** on the **Guiding** tab reduces the effect of one star's jitter. It does not work together with **Use subframes** on the camera tab; subframes allow a single star only.
- **Search region**: the size of the tracking box. Too small loses the star, too large may take in a second one.

## Review the log

This step compares settings in daylight.

1. PHD2 writes a guide log, by default in the Windows Documents folder; the location is shown on the **Global** tab.
2. Open it in **PHDLogViewer**, which the manual recommends for analysis. Its frequency analysis of RA helps identify periodic error.
3. Compare periods with similar sky position, altitude and exposure, and leave out dithers and passing clouds.
4. Note what you changed, the RMS and whether the stars were round. The stars on the imaging camera decide; the graph is only a clue.

## Troubleshooting

**Dense sawtooth and constant corrections**
- Symptom: both axes reverse every few seconds and RA Osc is high.
- Cause: chasing the seeing; Min Move too small or exposure too short.
- Fix: lengthen the exposure, raise Min Move, or run the Guiding Assistant again.

**The star takes a long time to return to zero**
- Symptom: the trace sits on one side and corrections are too weak.
- Cause: Aggressiveness too low, Min Move too large, or declination is taking up backlash.
- Fix: raise Aggressiveness a little; if it only happens when declination reverses, treat the backlash as above.

**Sudden large spikes**
- Symptom: usually steady, with an occasional big jump.
- Cause: a snagged cable, wind, a bumped tripod, or cloud shifting the star centroid.
- Fix: find the physical cause; do not change algorithms over a single spike.

## Further reading

- [PHD2 user manual](https://openphdguiding.org/manual/)
- [Getting started with PHD2 guiding](tutorial:phd2-basics)
- [Advanced N.I.N.A.: a whole night unattended](tutorial:nina-night-automation)
