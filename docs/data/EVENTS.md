# Special Celestial Events (`lib/core/events/`)

Offline astronomical event prediction built on `AstroEngine` (Astronomy Engine C FFI v3) and verified against independent Skyfield + JPL DE421 fixtures (`test/fixtures/events_reference.json`).

All timestamps inside `lib/core/events/` are UTC. Display layers convert to the observing site's IANA time zone via `TimeZoneRules`.

## 1. Meteor Showers (`meteor_showers.dart`)
- **Catalogue**: 12 major annual showers from the IMO Working List of Visual Meteor Showers (`QUA`, `LYR`, `ETA`, `SDA`, `PER`, `DRA`, `ORI`, `STA`, `NTA`, `LEO`, `GEM`, `URS`), with solar longitude at peak ($\lambda_\odot$, **equinox J2000.0**), active window, ZHR, J2000 radiant, entry velocity, population index $r$, and parent body.
- **Peak & active dates**: Because IMO $\lambda_\odot$ values are referred to equinox J2000.0 while `AstroEngine.searchSunLongitude` (`Astronomy_SearchSunLongitude`) solves for apparent longitude of date, `MeteorShowerCalculator` internally converts $\lambda_\odot$ from J2000.0 to equinox of date ($\lambda_\text{date} \approx \lambda_\text{J2000} + 1.3969713^\circ T + 0.0003086^\circ T^2$) in a two-pass search for peak, active start, and active end.
- **Moonlight & local rate**: For the local observing night (`NightWindow`) nearest the peak, samples the dark window every 30 minutes to compute:
  - Radiant altitude via `AstroEngine.fixedHorizon`
  - Sky surface brightness toward the radiant via `SkyModel.atTarget` (dark sky + Krisciunas–Schaefer moonlight + twilight)
  - Effective naked-eye limiting magnitude via `SkyBrightness.nelmFromMpsas`
  - Estimated visible hourly rate: $\text{Rate} = \text{ZHR} \cdot \sin(h_R) \cdot r^{\text{NELM} - 6.5}$ (0 when radiant is below horizon or during polar day)
  - `MoonInterference` (`minimal` / `moderate` / `severe`) from $\text{illumination} \times \text{moonUpFractionOfDarkNight}$.

## 2. Lunar & Planetary Conjunctions (`conjunctions.dart`)
- **Lunar conjunctions (合月)**: Moon with each planet (`Body.planets`), default threshold $\le 6^\circ$.
- **Planetary conjunctions (行星合相)**: All planet pairs, default threshold $\le 3^\circ$.
- **Method**: Topocentric coarse grid scan (6-hour step for Moon–planet, 1-day step for planet–planet) bracketing local minima with three-point windows, refined by golden-section search to `< 5 s` precision.
- **Glare & observability**: Computes minimum angular separation from the Sun (`sunElongationDeg`, default glare filter `>= 10°`), both bodies' apparent altitudes, `isObservableAtNight` (both above horizon with Sun $\le -6^\circ$), and `needsSunSafetyWarning` (`sunElongationDeg < 15°`). When queried through `CelestialEventsService.forNight`, the search window expands by $\pm 12\text{ h}$ and populates `separationAtNightDeg` at the night's darkest midpoint so daytime-peak close approaches that remain close after dusk are included.

## 3. Planetary Oppositions (`oppositions.dart`)
- **Bodies**: Mars, Jupiter, Saturn, Uranus, Neptune.
- **Method**: `AstroEngine.searchRelativeLongitude(body, 0.0, cursor)` (`Astronomy_SearchRelativeLongitude`, heliocentric geometric relative longitude = 0°).
- Note on time convention: Heliocentric geometric opposition differs from geocentric apparent ecliptic opposition (which includes planetary light-time) by ~1–13 minutes (e.g. ~12.6 min for Jupiter), well within a single observing night.
- Also computes Earth–planet distance (AU), visual magnitude, and apparent equatorial angular diameter (arcsec) from IAU equatorial radii.

## 4. Greatest Elongations (`elongations.dart`)
- **Bodies**: Mercury and Venus.
- **Method**: `AstroEngine.searchMaxElongation` (`Astronomy_SearchMaxElongation`), returning exact UTC time, side (`eastern`/evening vs `western`/morning), elongation angle, ecliptic separation, visual magnitude, illuminated fraction, local planet altitude at the nearest sunset (eastern) or sunrise (western), and `needsSunSafetyWarning` (`elongationDeg < 20°`).

## 5. Lunar Occultations of Bright Stars (`lunar_occultations.dart`)
- **Catalogue**: 44 bright zodiacal stars ($V \le 3.8$, $|\beta| \le 6.5^\circ$) extracted from Star Note's bundled HYG 4.1 J2000 star catalogue (`assets/data/stars.json`) with proper motion (`pmRaMasPerYr` = $\mu_\alpha\cos\delta$, `pmDecMasPerYr` = $\mu_\delta$) from HYG 4.1. Callers can also supply custom star lists.
- **Geometry**: Propagates each star's epoch J2000.0 coordinates by proper motion to the search window midpoint (`OccultationStar.positionAtEpoch`), then compares against the Moon's topocentric astrometric J2000 coordinates (`AstroEngine.j2000Astrometric`, `EQUATOR_J2000` + `NO_ABERRATION`) so annual aberration cancels cleanly. Apparent topocentric lunar semi-diameter is computed from $\arcsin(R_\text{Moon} / d_\text{topo})$ with $R_\text{Moon} = 1737.4\text{ km}$.
- **Solver & accuracy**: 4-hour coarse scan with three-point local-minimum bracketing, golden-section refinement, and bisection on `[t_min - 90m, t_min]` and `[t_min, t_min + 90m]`. Verified against Skyfield + JPL DE421 to within **$\pm 60\text{ s}$** at closest approach and **$\pm 90\text{ s}$** at immersion/emersion (**$\pm 120\text{ s}$** for grazing chords).
- Reports `isGrazing` (closest separation $> 90\%$ of lunar radius), `isDarkLimbImmersion` (waxing Moon), local star/Sun altitudes, and `isAboveHorizon`/`isNighttime`.

## 6. Lunar Eclipses (`lunar_eclipses.dart`)
- Uses `AstroEngine.searchLunarEclipse` / `nextLunarEclipse` and evaluates the Moon's local apparent altitude across all contact instants (`penumbralBegin`, `partialBegin`, `peak`, `partialEnd`, `penumbralEnd`) to determine local visibility.

## 7. Solar Safety (太陽安全)
- Close conjunctions (`ConjunctionEvent.needsSunSafetyWarning`, `sunElongationDeg < 15°`) and tight greatest elongations (`MaxElongationEvent.needsSunSafetyWarning`, `elongationDeg < 20°`) are observed low in bright twilight near the Sun.
- Any UI rendering an event with `needsSunSafetyWarning == true` **must** display an explicit warning never to point binoculars, finderscopes, or telescopes toward or near the Sun before sunset (or after sunrise), and provide a direct link to the offline `solar-safety` tutorial.

## 8. Verification
Run `tool/.venv/Scripts/python tool/astro_reference/generate_events.py` to regenerate `test/fixtures/events_reference.json` using Skyfield + JPL DE421, then run `flutter test test/core/events/`.
