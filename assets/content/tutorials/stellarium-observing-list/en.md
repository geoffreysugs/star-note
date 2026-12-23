# Taking your observing list to Stellarium

Star Note can export an observing list as a Stellarium `.sol` file, so you can find each target on a desktop sky chart and check its position. Checked against the observing list feature in Stellarium 26.3.

## Before you start

This step sets out what each program does.

- The exchange is one way: Star Note exports to Stellarium. Star Note's import reads only its own shared lists, not `.sol`.
- The `.sol` file does not contain your site's latitude or longitude. Set location and time in Stellarium yourself.
- Download and install from the [official Stellarium site](https://stellarium.org/).

## Export from Star Note

This step creates the `.sol` file.

1. On the night sky page, press **Export**.
2. Choose the **Stellarium observing list (.sol)** format.
3. Choose which targets to include: scheduled order, current list, or all visible.
4. Press **Export file**. On Windows it saves to the Star Note folder under Documents by default; on Android you can use **Choose save location…**.
5. If you exported on a phone, move the file to the computer (cloud drive or cable).

## Import into Stellarium

This step loads the list onto the sky chart.

1. In Stellarium, press **Alt+B** to open the **Observing lists** window (the shortcut may have been changed; check the keyboard shortcut settings).
2. Press **Import list...** and choose your `.sol` file.
3. Make sure the imported list is selected in the drop-down at the top.

![Observing lists window with a list imported from Star Note; the Flame Nebula row is selected](images/observing-lists.webp)

## Use the list

This step checks each target against the chart.

1. First set your site in Stellarium's location window and the observing night in the date and time window.
2. Double-click a target in the list to move the view to it.
3. **Highlight all** marks every listed object on the sky; **Clear highlight(s)** removes the marks.
4. Leave the "Also load" boxes for location, date and so on unticked, so they do not overwrite what you set.
5. Compare altitude and azimuth with Star Note. With the same time and place they should be close; if not, check the time zone first.

## Troubleshooting

**Double-clicking does nothing**
- Symptom: the row is there but the view does not move.
- Cause: Stellarium looks objects up by catalogue designation and cannot find this one (for example the catalogue is not loaded, or it has no data for a comet or asteroid).
- Fix: search for it with F3; for comets and asteroids, import orbital elements with the Solar System Editor plug-in first.

**Positions do not match Star Note**
- Symptom: altitude or azimuth differ a lot.
- Cause: different location, date, time or time zone in Stellarium.
- Fix: set them to match Star Note.

**Cannot see the file when importing**
- Symptom: the exported file is missing from the file picker.
- Cause: the filter is not `.sol`, or the file is in another folder.
- Fix: select the Stellarium Single Observing List filter and look at the path shown after export.

## Further reading

- [Stellarium user guide](https://stellarium.org/guide/)
- [Shooting M42 tonight](tutorial:m42-tonight)
