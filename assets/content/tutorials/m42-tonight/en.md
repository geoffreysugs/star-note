# Shooting M42 tonight

This walkthrough strings the earlier tutorials together into one complete night: setting up, polar alignment, guiding, framing and the capture sequence, then stacking in Siril the next day. The target is the Orion Nebula, M42: it is bright, large and up all night in winter, so a first deep-sky attempt shows results quickly. Each step only says what you need to achieve tonight and how to check it; follow the links back to the individual tutorials for the details.

## Decide whether tonight works

Before heading out, check the weather, the Moon and where the target will be, so you don't set everything up only to find you can't shoot.

- **Target position**: M42 sits at roughly RA 5h35m, Dec −5°23′. At latitude φ, its altitude when it crosses the meridian is about 90° − |φ − (−5.4°)|; from Taiwan (about 23–25° N) that is around 60°. In mid-December it crosses the meridian around midnight, in January around 10 pm, and in February not long after dark. Below 30° altitude both seeing and light pollution get noticeably worse, so plan to shoot while it is above 30°.
- **Moon**: M42 is bright enough to show its main body under moonlight, but the faint outer nebulosity gets washed out. For a first attempt you don't need to wait for new moon; it is fine if the Moon is well away from M42 (say more than 60°).
- **Weather**: check cloud cover and wind. Wind makes guiding at long focal lengths hard; use a shorter focal length or shorter subframes if it is gusty.
- **Focal length**: M42 together with neighbouring NGC 1977 (the Running Man) spans about 1°×1.5°. A 300–600 mm focal length with an APS-C or 4/3-inch sensor frames it well; longer focal lengths only catch the core.

## Set up and balance

This step gives you a steady mount and a balanced tube, so polar alignment and guiding don't keep going wrong later.

1. Before dark, put the tripod on firm ground with a view of the southern sky (northern sky in the Southern Hemisphere), roughly pointed at the celestial pole.
2. Mount the main scope, main camera, guide scope and guide camera, and **tidy the cables**: nothing should pull or snag when the mount moves. A loose cable drags on the tube and makes the guide graph swing back and forth.
3. Unlock the clutches on the RA and Dec axes in turn and check balance. In the Northern Hemisphere, when shooting a target rising in the east, leave the RA axis slightly east-heavy so the gears always mesh on the same side; guiding is steadier that way.
4. Power everything up and check on the computer that the camera and mount drivers see their devices.

## Polar alignment

This step lines the mount's rotation axis up with the celestial pole. Done well, guiding only has small errors to correct; done badly, long exposures show stars stretched in one direction and the target drifts after the meridian flip.

- Follow [polar alignment in Getting started with SharpCap](tutorial:sharpcap-basics): image the sky near the pole with the guide scope or main scope and adjust the mount's azimuth and altitude bolts as the screen tells you.
- **Done when** the error is within 1–2 arcminutes; that is plenty for M42. Spending half an hour chasing arcseconds is worth less than starting to shoot earlier.
- Tighten the azimuth and altitude bolts afterwards and check the error once more in case tightening moved it.

> Only one program can control a camera at a time. Close SharpCap once polar alignment is done, then open N.I.N.A.

## Guiding

This step gets PHD2 correcting tracking errors steadily, so the long exposures that follow give round stars.

1. Following [Getting started with PHD2 guiding](tutorial:phd2-basics), connect the guide camera and mount and calibrate **near Dec 0° and near the meridian**. M42 sits at about Dec −5°, so calibrating right next to it works well.
2. Start guiding and watch the graph for a few minutes. If the **total RMS error (in arcseconds) is no more than the main camera's arcseconds per pixel, ideally around half**, you are good to go; for example, with an image scale of 2″/px a guiding RMS of about 1″ is fine.
3. If the graph drifts steadily one way, or Dec takes a long time to come back after a correction, work through Dec backlash in the PHD2 troubleshooting section before carrying on.

Leave PHD2 running and connected. From here N.I.N.A. tells it when to start, pause and dither; you don't need to touch it.

## Frame and focus

This step places M42 in the frame at the angle you want and gets it in focus.

1. Following [Getting started with N.I.N.A.](tutorial:nina-basics), connect the main camera, mount, focuser and PHD2, and make sure plate solving uses ASTAP. For choosing an ASTAP star database see [Getting started with ASTAP](tutorial:astap-basics).
2. In the **Framing Assistant**, enter **M42** and load the sky survey image. Shift the frame a little north so M42 and NGC 1977 above it both fit; set the rotation to taste. A common composition stacks the two vertically.
3. Press **Slew and center** and wait while N.I.N.A. takes an image, solves it and corrects until it is within the Pointing Tolerance.
4. Focus: with an electronic focuser, run autofocus once and check that the V curve is symmetrical. Without one, focus by hand on a bright star using a **Bahtinov mask**; focus is reached when the middle diffraction spike sits exactly halfway between the two diagonal ones.
5. Take a 60-second test frame and zoom in to check that stars in all four corners are round before carrying on.

## Capture sequence

This step plans the whole night so a single press of Start runs it. What makes M42 different is that **the core is extremely bright and the outskirts very faint**; no single exposure time handles both, so you shoot two sets.

1. In N.I.N.A.'s Advanced Sequencer, start from the **Deep Sky Object** template and add the framing you just made to the Target section.
2. Add two **Smart Exposure** blocks:
   - **Long exposures** for the outer nebulosity. Start at 120–180 seconds, long enough that the histogram peak sits clearly away from the left edge; go longer under heavy light pollution or with a dual-narrowband filter. More frames is better; aim for 1–2 hours total to begin with.
   - **Short exposures** for the core around the Trapezium cluster. Use 5–30 seconds and zoom in to check that the core is not one solid white patch; 20–40 frames is enough.
3. Add triggers: **Dither After Exposures** every 1–3 frames; **Meridian Flip** (in December M42 crosses the meridian around midnight); and, with an electronic focuser, **Autofocus After Temperature Change**.
4. Use **Loop Until Time** or an altitude condition to stop at the start of astronomical twilight or when M42 drops below 30°.
5. Save the sequence and press **Start**. Watch the first round through: slew, focus, guiding start and the first long exposure should all look right before you walk away.

## Before packing up: calibration frames

This step captures the calibration frames used during stacking to remove noise, vignetting and dust shadows. For the background, see [Deep-sky processing with Siril](tutorial:siril-deep-sky).

- **Flats**: shoot them **before taking the scope apart, rotating the camera or refocusing**; change any of these and the flats no longer match. Use a flat panel, or a white cloth over the aperture pointed at an evenly lit sky after dawn, well away from the Sun; never sweep the tube across it. Put the histogram peak near the middle and take 20–30 frames.
- **Darks**: with the cap on, shoot at **the same temperature, gain, offset and exposure time as the lights**. The long and short sets each need their own darks, 20–30 frames each. With a cooled camera you can build a dark library and reuse it.
- **Bias** or **dark flats**: these calibrate the flats. Pick one and take 30–50 frames.
- Finally, the sequence's End section stops guiding, parks the mount and warms the camera. Let the camera reach room temperature before packing it away so it does not fog up.

## The next day: stacking and processing

This step turns a night of individual frames into one clean image.

1. Following [Deep-sky processing with Siril](tutorial:siril-deep-sky), sort the lights, darks, flats and biases into their folders and stack the **long-exposure** set first with the built-in script.
2. Then remove the background gradient, calibrate colour and stretch. The outer nebulosity appears as you stretch, but the core turns into a white blob; that is expected.
3. Stack the **short-exposure** set the same way (with the short-exposure darks) and stretch it until the Trapezium stars in the core are clearly separated.
4. Blending the short-exposure core into the long-exposure image (an HDR composite) is an advanced step. For a first attempt, simply enjoy the two results side by side; once you are comfortable, use a mask in an image editor to layer the short-exposure core over the long-exposure image.

## Checklist for the night

Run through it before heading out and after each step:

- Weather, Moon and the window when M42 is above 30° checked
- Cables tidy, both axes balanced
- Polar alignment error within 1–2 arcminutes
- PHD2 calibrated, guiding RMS no more than the main image scale
- M42 centred and in focus, test frame shows round stars in all four corners
- Sequence includes long and short sets, dithering, a meridian flip and an end condition
- Flats shot before taking the gear apart, darks matched to the lights' settings

When a step goes wrong, look up the symptom in the [troubleshooting index](tutorial:troubleshooting-index) to find the cause and fix.
