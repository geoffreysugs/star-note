# Getting started with ASTAP

ASTAP (Astrometric STAcking Program) is free astronomy software by Han Kleijn. It is mostly used for plate solving: it reads a star field image, matches it against a star database, and works out the image centre's right ascension and declination, the rotation angle and the pixel scale. Capture programs such as N.I.N.A. and SharpCap call it to centre targets. This tutorial covers installing the program and a star database, solving an image by hand, setting it up in N.I.N.A., and what to check when solving fails. Steps were checked against ASTAP 2026.11.29.

## Before you start

First work out your field of view. You need these two numbers to pick a database and to tell whether a solve result is right.

- **Pixel scale** (arcsec per pixel) = 206.265 × pixel size (µm) ÷ focal length (mm)
- **Field height** (degrees) = pixel scale × image height (pixels) ÷ 3600

Example: 3.76 µm pixels, a 3008 × 3008 image and 400 mm focal length give about 1.94″ per pixel and a field height of about 1.62°.

Use the real focal length: a 600 mm scope with a 0.8× reducer is 480 mm. If the camera is binned 2×2, double the pixel size and halve the image height.

## Install the program

This step installs ASTAP itself. The program does not include a star database, so it cannot solve anything yet.

1. Follow the download link on the [official ASTAP page](https://www.hnsky.org/astap.htm). The Windows installer is `astap_setup.exe`, hosted in the astap-program project on SourceForge. Do not download installers from other sites.
2. Run the installer. The default location is `C:\Program Files\astap`; keep it unless you have a reason not to, because other programs find it more easily there.
3. Open ASTAP and check that the main window appears. Settings are kept in `%LocalAppData%\astap\astap.cfg` and survive a reinstall.

## Choose and install a star database

This step picks one database for your field size. You normally need only one, and the wrong size is one of the most common reasons solving fails.

ASTAP databases differ in how many stars they hold per square degree. The usual ones are the D series: **D05** is the smallest and **D80** the largest (about 1.25 GB). The official advice is roughly:

- **Field of 0.6° or more**: D05, D20, D50 or D80 all work. If you have the disk space, D50 covers the widest range.
- **Field under about 0.6°** (long focal length, small sensor): use D20, D50 or D80; under 0.5°, D80 is recommended.
- **Very wide fields** (camera lenses, over about 6°): also install G05; over about 20°, add W08.
- **V50**: same density as D50 with Johnson-V magnitudes added; only needed for photometry.

The exact ranges are in the database chart on the official page. The old H17, H18, V17, G17 and G18 databases are retired and can be deleted if you have them.

To install:

1. Download the matching installer from the database link on the official page (the `star_databases` folder on SourceForge), for example `d50_star_database.exe`.
2. Run it and **install into the same folder as the ASTAP program**. ASTAP only looks for databases in its own folder; installed anywhere else, it behaves as if there were none.
3. In ASTAP, open the **Alignment** tab and leave **Star database used** on **Auto**, so ASTAP picks an installed database to suit the field.

## Your first manual solve

This step solves one image in ASTAP on its own, to confirm the program and database work. Later, when another program fails to solve, you can tell which side the problem is on.

1. Pick a test image: a **raw FITS file** is best; RAW or 16-bit TIFF/PNG also work. Do not use a stretched or processed image, and avoid JPEG and 8-bit files.
2. Open the image from the file menu in ASTAP.
3. Check the settings in the **Alignment** tab:
   - **Field height**: enter the field height in degrees from "Before you start". It should be within about 5%; if you do not know it, try **auto** first.
   - **Radius search**: start with 30°. If the FITS header has no coordinates or you are not sure where the image points, use 180° for an all-sky (blind) search, which takes longer.
   - **Downsample**: use **0** (automatic). Images taller than about 3000 pixels are binned 2×2 to speed things up.
4. Press **Solve**. On success a coordinate grid is drawn over the image and the centre coordinates, rotation and pixel scale are shown.

**Check the result**: the solved pixel scale should be close to the value you calculated (within a few percent). A large difference means the focal length or pixel size is wrong; even if this solve worked, the next one is likely to fail.

> For the first try, use an image of a target you know for certain (M42, for example), so you can compare the solved coordinates with a star chart.

## Using ASTAP with N.I.N.A.

This step lets N.I.N.A. call ASTAP automatically when framing, centring and after a meridian flip. For the full N.I.N.A. workflow see [Getting started with N.I.N.A.](tutorial:nina-basics).

1. In N.I.N.A., open **Options → Plate Solving**.
2. Set both **Plate Solver** and **Blind Solver** to **ASTAP**.
3. Check that the ASTAP path points to `astap.exe` (`C:\Program Files\astap\astap.exe` for a default install).
4. N.I.N.A. works out the field from the focal length and camera pixel size in **Options → Equipment** and passes it to ASTAP, so those numbers must match the ones you used in "Before you start".
5. Leave **Search Radius** around the default 30°. Raise it only if the mount points far off; blind solves are handled by the Blind Solver.
6. Take a 2–10 s exposure in the **Imaging** tab and solve it once by hand from the Plate Solve panel. Once that works, use **Slew and center** in the Framing Assistant.

> If an image solves in ASTAP on its own but fails in N.I.N.A., the cause is usually N.I.N.A.'s focal length, pixel size or binning setting, not ASTAP.

## When solving fails

For each case, try the image in ASTAP on its own as in "Your first manual solve"; it makes the cause easier to find.

**Too few stars in the image**
- Symptom: the solve fails quickly and reports very few detected stars.
- Cause: exposure too short, cloud or haze, a narrowband filter, poor focus.
- Fix: you need about 30 clear stars. Expose 5–10 s for fields of 1° or more, longer for smaller fields; solve through L or no filter instead of narrowband; focus first so stars are round.

**Wrong field of view or pixel scale**
- Symptom: plenty of stars but it still fails, or it sometimes solves with a pixel scale far from your calculation.
- Cause: focal length without the reducer or Barlow, camera binning changed but settings not, wrong Field height.
- Fix: recalculate as in "Before you start" and keep Field height within about 5%. If unsure, solve once with Field height on auto, work back from the solved pixel scale to the real focal length, then correct your settings.

**Database missing or unsuitable**
- Symptom: ASTAP says it cannot find a database, or small-field images keep failing.
- Cause: the database is not in the ASTAP program folder, or it is too sparse for your field.
- Fix: make sure the database files are in the same folder as `astap.exe`; for fields under 0.6°, install D50 or D80 instead.

**Hot pixels taken for stars**
- Symptom: failures are much more frequent with an uncooled camera or long exposures.
- Cause: hot pixels look like tiny stars and get mixed into the match.
- Fix: run ASTAP's star detection (F4) and see whether many of the marked "stars" are single bright pixels; raise **Ignore stars less than** in the Alignment tab to a value between the hot-pixel size and the real star size. You can also dark-subtract the image used for solving.

**Search radius too small**
- Symptom: solving keeps failing when the scope points far from where it should, yet a blind solve works.
- Cause: the mount is not aligned, or its time or location is wrong, so the real position is outside the search radius.
- Fix: blind solve once and sync the mount; check the mount's time, date, latitude and longitude. Normal solves should then succeed within 30°.

**Image format or processing**
- Symptom: the raw file of a field solves but an exported image of the same field does not.
- Cause: stretching, saturation, noise reduction or compression changed star brightness and shape.
- Fix: use raw FITS or unprocessed 16-bit files; avoid JPEG.

## Further reading

- [Official ASTAP page and documentation](https://www.hnsky.org/astap.htm)
- [ASTAP discussion forum](https://sourceforge.net/p/astap-program/discussion/)
- [Getting started with N.I.N.A.](tutorial:nina-basics)
