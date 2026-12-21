# Comets & Asteroids Ephemeris (T5.4)

## Data Sources
Orbital elements are downloaded on demand over HTTPS from the **Minor Planet Center (MPC)**:
- **Comets**: `https://www.minorplanetcenter.net/iau/Ephemerides/Comets/Soft00Cmt.txt` (standard 1-line MPC comet format).
- **Bright Asteroids**: `https://www.minorplanetcenter.net/iau/Ephemerides/Bright/<year>/Soft00Bright.txt` (standard 202-column MPCORB format, falling back to `<year - 1>` if early January returns 404).

### Caching & Rate Limiting
- Elements are cached atomically in `<cacheDir>/mpc_elements_cache.json`.
- Cache TTL is **24 hours**; manual refreshes are throttled to at most once every **2 hours** to be polite to MPC servers.
- When offline, Star Note falls back to the local cache (`staleCache`) and warns the user when cached elements exceed 30 days old.

## Ephemeris Model (`lib/core/events/minor_bodies/kepler_ephemeris.dart`)
- **Two-body Keplerian solver** in J2000 heliocentric ecliptic coordinates using the Gaussian gravitational constant $k = 0.01720209895\text{ rad/day}$:
  - Elliptical ($e < 0.9999$): Halley's method on $E - e\sin E = M$.
  - Near-parabolic / parabolic ($|1 - e| \le 10^{-4}$): Barker's equation + Stumpff universal-variable iteration (smooth across $e = 1$).
  - Hyperbolic ($e > 1.0001$): Newton-Raphson on $e\sinh H - H = M_h$.
- Rotated from J2000 ecliptic to J2000 equatorial via $\varepsilon_{2000} = 23.43929111^\circ$.
- Observer heliocentric J2000 position is obtained from `AstroEngine.j2000Astrometric(Body.sun, time, observer)` with 3-step light-time iteration ($c = 173.14463268\text{ AU/day}$) and TT offset $\Delta T = 69.184\text{ s}$.
- Topocentric horizontal coordinates (with atmospheric refraction) are computed via `AstroEngine.fixedHorizon`.

## Magnitude Estimation
- **Comets (MPC total magnitude)**:
  $$m = H + 5\log_{10}(\Delta) + 2.5 K \log_{10}(r)$$
- **Asteroids (IAU H–G system, Bowell et al. 1989)**:
  $$m = H + 5\log_{10}(r\Delta) - 2.5\log_{10}\!\big((1 - G)\Phi_1(\beta) + G\Phi_2(\beta)\big)$$
  with $\Phi_1(\beta) = \exp(-3.33 \tan(\beta/2)^{0.63})$ and $\Phi_2(\beta) = \exp(-1.87 \tan(\beta/2)^{1.22})$.

## Solar Safety
Comets or asteroids with solar elongation $< 20^\circ$ are flagged (`isNearSun`) with a Signal-colored warning and a direct link to the offline solar safety guide.

## Verification
`tool/astro_reference/generate_minor_bodies.py` generates 36 independent reference samples via **Skyfield + JPL DE421** covering elliptical (`12P/Pons-Brooks`), hyperbolic (`C/2023 A3`), pure parabolic ($e = 1.0$), and near-parabolic ($e = 0.99995$) comets plus `(1) Ceres` and `(4) Vesta` across Taipei and Sydney. `test/core/events/minor_bodies/minor_bodies_test.dart` verifies every sample matches within **< 1′** and **< 0.02 mag**.
