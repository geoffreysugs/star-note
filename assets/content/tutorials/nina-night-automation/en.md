# Advanced N.I.N.A.: a whole night unattended

This is for people who have imaged with N.I.N.A. a few times: use the Advanced Sequencer to chain centring, focusing, guiding, the meridian flip and shutdown into a run that copes with a whole night. Checked against the N.I.N.A. 3.2 download page and official online documentation, English interface.

## Before you start

This step confirms that each part works on its own. The sequence only calls them in order.

- You can do all four by hand: a plate solve succeeds, autofocus gives a symmetrical curve, PHD2 guides, and the mount parks and unparks. If not, start with [Getting started with N.I.N.A.](tutorial:nina-basics).
- **Tools → Enable Server** must be ticked in PHD2 so N.I.N.A. can command guiding and dithering.
- Set both **Plate Solver** and **Blind Solver** under **Options → Plate Solving**; see [Getting started with ASTAP](tutorial:astap-basics).
- In daylight, confirm the telescope cannot hit the tripod around the meridian and no cable pulls on either side.

## How a sequence is built

This step decides where each instruction, condition and trigger belongs.

- Three areas, **Start**, **Target** and **End**: start-up, the targets, and shutdown.
- **Instruction sets** can be nested. A **Deep Sky Object** set carries the target coordinates, which the centring instructions inside it pick up.
- **Loop Conditions** decide how long a set repeats. Time conditions are checked continuously and will interrupt a running action.
- **Triggers** are checked after each instruction in the set and run when their event happens. A trigger on an outer level also applies to exposures nested inside.
- A red exclamation mark means a precondition is not met, and **that instruction will be skipped**. Clear every mark before starting.
- The three-dot button on an instruction sets **Number of attempts** and **On error**: continue, skip the current set, abort, or skip to the end instructions. To be sure the mount still parks after a failure, skipping to the end is safer than aborting.

## Plate solving for the whole night

This step lets solve failures recover without you.

- **Pointing Tolerance** is in arcminutes. Too small and it keeps retrying.
- **Number of Attempts** must be above 1 for any retry, and **Delay between attempts** is in minutes; waiting a few minutes helps when thin cloud passes.
- Enable **Use Blind Solver For Failures**.
- Choose solve exposure, filter and **Binning** so there are always enough stars. Failed images are kept in `%LOCALAPPDATA%\NINA\PlateSolver\Failed` to examine the next day.
- **Slew and center** stops guiding first and resumes it afterwards. To tell the mount where it points without moving, use **Solve And Sync**.
- For long runs add the **Center After Drift** trigger: every few frames it solves the saved image in the background and recentres if the error exceeds your limit in arcminutes.

## Tuning autofocus

This step finds a reliable step size and exposure and decides when to refocus.

1. Use **Star HFR** as **AF Method**. The default of 4 for **Auto Focus Initial Offset Steps** is normally fine.
2. One way to find the step size: from good focus, move outwards until N.I.N.A. can barely detect stars, take 80% of that total, and divide by Initial Offset Steps.
3. The exposure should bring bright stars near saturation while most stay below it, and stars must still be detected at the ends of the curve.
4. The documentation recommends **Hyperbolic** for **AF Curve Fitting**.
5. **Overshoot** is the recommended backlash compensation; fill in only one of IN or OUT, preferably OUT.
6. With an off-axis guider, enable **AF Disable Guiding**.
7. A run whose final HFR is 15% or more worse than at the start is counted as failed and the focuser goes back. Logs are in `%LOCALAPPDATA%\NINA\Autofocus\`.

Triggers for refocusing:

- **AF After Temperature Change**: needs a focuser with a temperature probe.
- **AF After Filter Change**: for when filter focus offsets are not set up.
- **AF After HFR Increase**: refocuses when stars keep growing; poor seeing can set it off falsely.
- The documentation does not recommend triggers based on frame count or elapsed time as the main method.

## Meridian flip

This step swaps sides at a safe time and returns to the target.

Add the **Meridian Flip** trigger to the sequence, then set these under **Options → Imaging**:

- **Minutes after Meridian** and **Max. Minutes after Meridian**: earliest and latest flip time. With a range between them, an exposure that ends inside it is followed by the flip with no waiting.
- **Use Telescope Side of Pier**: strongly recommended.
- **Recenter after flip**: on, so it solves and centres again.
- **Scope Settle time**: increase it if the first solve after a flip shows trailed stars.
- **Auto Focus after Flip**: on if your mirror shifts or focus moves after a flip.
- **Pause before meridian**: only if the equipment would touch the tripod before the meridian; otherwise keep it at 0.

## Assemble the night

This step puts the settings in order.

1. **Start**: **Cool Camera**, **Unpark Scope**, **Wait For Time** (for example **Astronomical Dusk**).
2. **Target**: **Slew and center** → **Run Autofocus** → **Start Guiding** → **Smart Exposure**.
3. Condition on the target set: **Loop Until Time** (for example **Astronomical Dawn**) or **Loop Until Altitude Sets Below**.
4. Triggers: **Meridian Flip**, **Dither After Exposures**, the focus triggers, and **Restore Guiding** to resume after cloud.
5. For several targets use one Deep Sky Object set each, with **Wait Until Above Horizon** to wait for it to rise.
6. **End**: **Stop Guiding**, **Park Scope**, **Warm Camera**.
7. With a safety monitor add **Loop While Safe**, together with a time condition so it cannot loop forever.
8. Save with **Ctrl+S**, and save sets you reuse as templates.

## Before you walk away

This step walks through the chain once before you sleep.

1. First run Start, one round of Target and End with short exposures and few frames.
2. On the real run, stay until the first dither completes and the first long exposure looks right.
3. Turn off sleep and automatic update restarts, and check disk space.
4. If rain is possible and you have no automated roof and safety monitor, do not leave it unattended all night.

## Troubleshooting

**The sequence skips an instruction**
- Symptom: for example imaging starts without cooling or focusing.
- Cause: a precondition is not met (device not connected or not capable), marked in red.
- Fix: hover over the mark to see what is missing, fix it and start again.

**Frames are off target after cloud**
- Symptom: the second half of the night has a shifted target or no guiding.
- Cause: guiding stopped and never resumed, so the mount drifted.
- Fix: add **Restore Guiding** and **Center After Drift**.

**Solving fails after the flip**
- Symptom: it stops after flipping.
- Cause: the telescope is still settling, focus moved, or cloud.
- Fix: lengthen **Scope Settle time**, enable **Auto Focus after Flip**, and allow more solve attempts.

## Further reading

- [N.I.N.A. user documentation](https://nighttime-imaging.eu/docs/master/site/)
- [Getting started with N.I.N.A.](tutorial:nina-basics)
- [Advanced PHD2: reading the graph and tuning](tutorial:phd2-tuning)
