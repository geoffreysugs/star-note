# Getting started with SharpCap

SharpCap is a widely used astronomy camera capture program for Windows. This tutorial walks you through connecting a camera, judging exposure from the histogram, recording your first planetary or lunar video, and polar-aligning with the built-in tool. Steps were checked against SharpCap 4.1; menu names refer to the English interface.

## Before you start

This step makes sure the computer, drivers and camera are ready.

- Operating system: Windows 10 or 11 (64-bit). Download from the [official SharpCap downloads page](https://www.sharpcap.co.uk/sharpcap/downloads), not from third-party mirrors.
- **Install the camera driver first, then plug in the camera.** Get the driver from the camera maker's website (ZWO, QHY, Player One, Touptek, Svbony and others). SharpCap controls these cameras directly; other cameras can connect through ASCOM or as a generic webcam (DirectShow).
- Plug the camera into a USB 3 port on the computer itself, without extension cables or hubs at first. That makes problems easier to track down.
- The free edition covers the capture and recording in this tutorial. Some advanced features need SharpCap Pro (a paid annual licence); see the [official feature comparison](https://www.sharpcap.co.uk/feature-comparison).
- Practise connecting and recording indoors during the day, so at night you only need to set exposure and focus.

## Connecting the camera

This step gets SharpCap to recognise the camera and show a live image.

1. Open SharpCap, click the **Cameras** menu at the top and choose your camera.
2. An image appears in the middle of the window and the Camera Control Panel opens on the right.
3. With the lens cap on the image should be black; with the cap off and pointed at a room light it should brighten. That confirms the camera is working.
4. After switching cameras or replugging, choose it again from the **Cameras** menu.

> Only one program can use a camera at a time. If SharpCap does not list your camera, close other astronomy software (such as guiding or sequencing programs) and try again.

## Exposure and gain

This step sets how much light each frame collects. Rule of thumb: choose the exposure first, then use gain to make up brightness.

- **Exposure**: how long each frame collects light. Planets and the Moon need short exposures to freeze atmospheric turbulence, usually a few milliseconds up to 20–30 ms.
- **Gain**: amplifies the signal. Higher gain gives a brighter image but more noise.
- **Frame rate**: shorter exposures allow more frames per second. Lucky imaging picks out the moments of steady air from many frames, so more frames is better.

Order of adjustment:

1. Under **Capture Format and Area**, choose the format: **RAW8** for colour cameras or **MONO8** for mono cameras when imaging planets and the Moon.
2. Shrink the **Capture Area** to just fit the target, for example around 640×480 for a planet. A smaller area gives a higher frame rate.
3. Start with an exposure of about 5–10 ms, then raise the gain slowly until the histogram is in the range described in the next section.
4. Only lengthen the exposure if the gain is already high and the image is still too dark.

The Moon is far brighter than the planets, so low gain and short exposures usually work. When the whole lunar disc is in frame, watch that the brightest areas do not clip.

## Reading the histogram

This step uses the histogram to judge exposure, rather than how bright the screen looks.

- The horizontal axis is brightness, from black on the left to saturated (clipped) on the right; the vertical axis is how many pixels have that brightness.
- **Planets**: the brightest part of the target should sit at roughly 60–80% of the histogram width, and the right edge must not touch the far right.
- **Moon**: the brightest areas (newly lit highlands or crater rims) must not touch the far right. Touching the edge means detail has turned into flat white.
- The on-screen auto stretch (Display Stretch) changes only what you see, **not the saved file**. Turn auto stretch off when judging exposure, or go by the histogram alone.
- Turbulence makes the brightness flicker. Watch for a few seconds and make sure the brightest moments still stay off the right edge.

## Recording planetary and lunar video (SER)

This step records a video that stacking software will later sort for the sharpest frames.

1. Under **Capture Format and Area**, set **Output Format** to **SER file**. SER keeps the raw data and is better for processing than AVI.
2. Focus with a Bahtinov mask or by watching the planet's limb, until the edge is sharpest and moons or small lunar craters are clearest.
3. Click **Start Capture** on the toolbar and set a stop condition: a frame count (for example 3,000–10,000 frames) or a time limit.
4. While recording, watch the dropped-frame count in the control panel. Dropped frames mean the disk cannot keep up.
5. When the recording finishes, the file location is shown in the status bar; you can also view or change the capture folder under **File → SharpCap Settings**.

How long to record:

- Jupiter rotates quickly, so keep each video to about 1–3 minutes (shorter at longer focal lengths); longer recordings smear detail.
- Saturn and Mars can run a little longer. The Moon has no rotation limit, but watch for the target drifting across the frame.
- A colour camera recording in RAW8 saves raw, un-debayered data. That is expected; the stacking software handles it.

Stacking and sharpening the video are covered in the later AutoStakkert! tutorial.

## Before imaging the Sun

> **Read the [solar observing safety guide](tutorial:solar-safety) before pointing any equipment at the Sun.** An unfiltered telescope can destroy a camera sensor instantly, and looking at the Sun through optics causes permanent blindness.

The SharpCap recording workflow also works for the Sun, with a few extra rules:

- A proper solar filter must be fitted at the **very front of the telescope (objective end)**. For camera-only use you can choose ND 3.8 photographic solar film, but that film must never be used for visual observing.
- Remove or cap the finder and the guide scope first.
- Aim at the Sun using the tube's shadow; never sight along the finder by eye.
- The Sun is very bright, so exposures are usually a fraction of a millisecond to a few milliseconds, with low gain.

## Polar alignment

This step aligns the mount's right ascension axis with the celestial pole, so stars do not trail in long exposures. SharpCap's polar alignment (**Tools → Polar Align**) photographs the sky near the pole and calculates the error automatically; you do not need to see Polaris itself.

> The free edition can measure the alignment error. Whether the full guided adjustment needs SharpCap Pro is set out in the [official feature comparison](https://www.sharpcap.co.uk/feature-comparison).

Preparation:

- A camera and lens giving a field of view of about 1–2 degrees works best, such as a guide scope with a guide camera. A main telescope with a long focal length gives too small a field.
- Level the mount roughly and point the tube near the pole (north in the northern hemisphere, at an altitude about equal to your latitude; around 22–25 degrees in Taiwan).
- Focus, set an exposure of about 1–4 seconds, and make sure more than a dozen stars are visible.

Steps:

1. Open **Tools → Polar Align**, check that enough stars are detected, and click **Next**.
2. Once SharpCap has solved the current position, rotate the RA axis by about 90 degrees as instructed (only the RA axis; do not touch the tripod), then click **Next**.
3. A star and a target position appear on screen. **Use only the mount's altitude and azimuth knobs** to move that star onto the target.
4. Once the error is around 1 arcminute or less, you can finish. Avoid touching the tube or moving the RA axis during adjustment.

It also works in the southern hemisphere; SharpCap detects which pole you are pointing at.

## Troubleshooting

**My camera is not in the Cameras menu**
- Cause: the driver is not installed, or another program is using the camera.
- Fix: install the maker's latest driver and restart; close other astronomy software; try a different USB 3 port on the computer itself.

**The image is completely black or completely white**
- Cause: the lens cap is on, exposure or gain is far off, or focus is a long way out.
- Fix: find focus on a distant building in daylight first; at night, practise on the Moon and lower exposure and gain if the image is white.

**The frame rate is very low**
- Cause: exposure too long, Capture Area too large, or a USB 2 port.
- Fix: shorten the exposure, shrink the Capture Area, and make sure the camera is on a USB 3 port.

**Recordings keep dropping frames**
- Cause: the disk cannot write fast enough, or the computer is busy with other tasks.
- Fix: record to an SSD, close other programs while recording, and shrink the Capture Area.

**Polar alignment says there are not enough stars**
- Cause: cloud, poor focus, exposure too short, or too small a field of view.
- Fix: lengthen the exposure to 2–4 seconds and raise the gain; refocus; switch to a guide scope with a wider field.

## Further reading

- [SharpCap 4.1 user manual](https://docs.sharpcap.co.uk/4.1/)
- [SharpCap free vs Pro feature comparison](https://www.sharpcap.co.uk/feature-comparison)
