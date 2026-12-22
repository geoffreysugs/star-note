/*
 * Star Note: flat C interface over Astronomy Engine (astronomy.c, MIT).
 *
 * Every function takes and returns plain doubles/ints so the Dart FFI layer
 * needs no struct marshalling. Conventions:
 *   - Time is UT days since 2000-01-01 12:00 UTC (Astronomy Engine "ut").
 *   - Angles are degrees, except right ascension which is sidereal hours.
 *   - Observer: latitude/longitude in degrees (east positive), elevation in
 *     metres above sea level.
 *   - Return value: 0 on success, otherwise an astro_status_t code (> 0) or
 *     SN_ERR_* (< 0). Outputs are untouched on failure.
 */

#include <math.h>

#include "astronomy.h"

/* Speed of light, AU per day. */
#define C_AUDAY 173.1446326846693

#if defined(_WIN32)
#define SN_API __declspec(dllexport)
#else
#define SN_API __attribute__((visibility("default")))
#endif

#define SN_ERR_BAD_ARGUMENT (-1)

static astro_observer_t make_observer(double lat, double lon, double elev) {
  astro_observer_t o;
  o.latitude = lat;
  o.longitude = lon;
  o.height = elev;
  return o;
}

static int valid_body(int body) {
  return body >= BODY_MERCURY && body <= BODY_MOON && body != BODY_EARTH;
}

/* Library version marker so Dart can verify it loaded the expected build. */
SN_API int sn_version(void) { return 4; }

/*
 * Topocentric position of a solar-system body.
 * out[0] azimuth (deg, from north through east)
 * out[1] altitude (deg; refracted when `refraction` != 0)
 * out[2] right ascension of date (h)
 * out[3] declination of date (deg)
 * out[4] distance (AU)
 * out[5] right ascension J2000 (h)
 * out[6] declination J2000 (deg)
 */
SN_API int sn_body_position(int body, double ut, double lat, double lon,
                            double elev, int refraction, double *out) {
  if (!valid_body(body) || out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut);
  astro_observer_t obs = make_observer(lat, lon, elev);

  astro_equatorial_t ofdate =
      Astronomy_Equator((astro_body_t)body, &t, obs, EQUATOR_OF_DATE, ABERRATION);
  if (ofdate.status != ASTRO_SUCCESS) return (int)ofdate.status;
  astro_equatorial_t j2000 =
      Astronomy_Equator((astro_body_t)body, &t, obs, EQUATOR_J2000, ABERRATION);
  if (j2000.status != ASTRO_SUCCESS) return (int)j2000.status;

  astro_horizon_t hor = Astronomy_Horizon(
      &t, obs, ofdate.ra, ofdate.dec,
      refraction ? REFRACTION_NORMAL : REFRACTION_NONE);

  out[0] = hor.azimuth;
  out[1] = hor.altitude;
  out[2] = ofdate.ra;
  out[3] = ofdate.dec;
  out[4] = ofdate.dist;
  out[5] = j2000.ra;
  out[6] = j2000.dec;
  return 0;
}

/*
 * Horizontal coordinates of many fixed objects (stars, deep-sky) given in
 * J2000 at one instant. Precession and nutation are applied through the
 * EQJ->HOR rotation, computed once for the whole batch. Annual aberration
 * (< 21") and parallax are ignored: well inside the 1' accuracy target.
 */
SN_API int sn_fixed_horizon_batch(int count, const double *ra_hours,
                                  const double *dec_deg, double ut, double lat,
                                  double lon, double elev, int refraction,
                                  double *out_az, double *out_alt) {
  if (count < 0 || (count > 0 && (!ra_hours || !dec_deg || !out_az || !out_alt)))
    return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut);
  astro_observer_t obs = make_observer(lat, lon, elev);
  astro_rotation_t rot = Astronomy_Rotation_EQJ_HOR(&t, obs);
  if (rot.status != ASTRO_SUCCESS) return (int)rot.status;
  astro_refraction_t refr = refraction ? REFRACTION_NORMAL : REFRACTION_NONE;

  for (int i = 0; i < count; ++i) {
    astro_spherical_t sph;
    sph.status = ASTRO_SUCCESS;
    sph.lat = dec_deg[i];
    sph.lon = ra_hours[i] * 15.0;
    sph.dist = 1.0;
    astro_vector_t eqj = Astronomy_VectorFromSphere(sph, t);
    astro_vector_t hor = Astronomy_RotateVector(rot, eqj);
    astro_spherical_t h = Astronomy_HorizonFromVector(hor, refr);
    if (h.status != ASTRO_SUCCESS) return (int)h.status;
    out_az[i] = h.lon;
    out_alt[i] = h.lat;
  }
  return 0;
}

/*
 * Next rise (direction +1) or set (direction -1) of a body after ut_start,
 * within limit_days. Uses the standard definitions (upper limb, refraction).
 * Returns ASTRO_SEARCH_FAILURE (non-zero) when no event happens in the window,
 * e.g. polar day or night.
 */
SN_API int sn_search_rise_set(int body, double lat, double lon, double elev,
                              int direction, double ut_start,
                              double limit_days, double *out_ut) {
  if (!valid_body(body) || out_ut == 0 || (direction != 1 && direction != -1))
    return SN_ERR_BAD_ARGUMENT;
  astro_search_result_t r = Astronomy_SearchRiseSetEx(
      (astro_body_t)body, make_observer(lat, lon, elev),
      (astro_direction_t)direction, Astronomy_TimeFromDays(ut_start),
      limit_days, 0.0);
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  *out_ut = r.time.ut;
  return 0;
}

/*
 * Next time the body's centre crosses `altitude_deg` (unrefracted geometric
 * altitude), rising (+1) or setting (-1). Used for twilight boundaries with
 * the Sun at -6, -12 and -18 degrees.
 */
SN_API int sn_search_altitude(int body, double lat, double lon, double elev,
                              int direction, double ut_start, double limit_days,
                              double altitude_deg, double *out_ut) {
  if (!valid_body(body) || out_ut == 0 || (direction != 1 && direction != -1))
    return SN_ERR_BAD_ARGUMENT;
  astro_search_result_t r = Astronomy_SearchAltitude(
      (astro_body_t)body, make_observer(lat, lon, elev),
      (astro_direction_t)direction, Astronomy_TimeFromDays(ut_start),
      limit_days, altitude_deg);
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  *out_ut = r.time.ut;
  return 0;
}

/*
 * Next (direction +1) or previous (-1) time the body reaches `hour_angle`
 * (0 = upper culmination). out[0] ut, out[1] altitude (refracted), out[2] az.
 */
SN_API int sn_search_hour_angle(int body, double lat, double lon, double elev,
                                double hour_angle, double ut_start,
                                int direction, double *out) {
  if (!valid_body(body) || out == 0 || (direction != 1 && direction != -1))
    return SN_ERR_BAD_ARGUMENT;
  astro_hour_angle_t r = Astronomy_SearchHourAngleEx(
      (astro_body_t)body, make_observer(lat, lon, elev), hour_angle,
      Astronomy_TimeFromDays(ut_start), direction);
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  out[0] = r.time.ut;
  out[1] = r.hor.altitude;
  out[2] = r.hor.azimuth;
  return 0;
}

/* Moon phase angle (deg): 0 new, 90 first quarter, 180 full, 270 last. */
SN_API int sn_moon_phase(double ut, double *out_deg) {
  if (out_deg == 0) return SN_ERR_BAD_ARGUMENT;
  astro_angle_result_t r = Astronomy_MoonPhase(Astronomy_TimeFromDays(ut));
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  *out_deg = r.angle;
  return 0;
}

/*
 * Brightness and phase of a body.
 * out[0] visual magnitude, out[1] phase angle (deg),
 * out[2] illuminated fraction (0..1), out[3] heliocentric distance (AU).
 */
SN_API int sn_illumination(int body, double ut, double *out) {
  if (!valid_body(body) || out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_illum_t r = Astronomy_Illumination((astro_body_t)body,
                                           Astronomy_TimeFromDays(ut));
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  out[0] = r.mag;
  out[1] = r.phase_angle;
  out[2] = r.phase_fraction;
  out[3] = r.helio_dist;
  return 0;
}

/* Next lunar quarter after ut. out[0] quarter (0 new .. 3 last), out[1] ut. */
SN_API int sn_search_moon_quarter(double ut, double *out) {
  if (out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_moon_quarter_t q =
      Astronomy_SearchMoonQuarter(Astronomy_TimeFromDays(ut));
  if (q.status != ASTRO_SUCCESS) return (int)q.status;
  out[0] = q.quarter;
  out[1] = q.time.ut;
  return 0;
}

/*
 * Next local solar eclipse at observer, starting from ut_start.
 * When `next` != 0, calls Astronomy_NextLocalSolarEclipse (use previous peak
 * ut).
 * out[0]  kind (2 partial, 3 annular, 4 total)
 * out[1]  obscuration (0..1)
 * out[2]  partial_begin.time.ut
 * out[3]  partial_begin.altitude (deg, refracted)
 * out[4]  total_begin.time.ut (valid only for annular/total)
 * out[5]  total_begin.altitude (deg, valid only for annular/total)
 * out[6]  peak.time.ut
 * out[7]  peak.altitude (deg)
 * out[8]  total_end.time.ut (valid only for annular/total)
 * out[9]  total_end.altitude (deg, valid only for annular/total)
 * out[10] partial_end.time.ut
 * out[11] partial_end.altitude (deg)
 */
SN_API int sn_search_local_solar_eclipse(double ut_start, double lat,
                                         double lon, double elev, int next,
                                         double *out) {
  if (out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut_start);
  astro_observer_t obs = make_observer(lat, lon, elev);
  astro_local_solar_eclipse_t e = next
      ? Astronomy_NextLocalSolarEclipse(t, obs)
      : Astronomy_SearchLocalSolarEclipse(t, obs);
  if (e.status != ASTRO_SUCCESS) return (int)e.status;
  out[0] = (double)e.kind;
  out[1] = e.obscuration;
  out[2] = e.partial_begin.time.ut;
  out[3] = e.partial_begin.altitude;
  if (e.kind == ECLIPSE_ANNULAR || e.kind == ECLIPSE_TOTAL) {
    out[4] = e.total_begin.time.ut;
    out[5] = e.total_begin.altitude;
    out[8] = e.total_end.time.ut;
    out[9] = e.total_end.altitude;
  } else {
    out[4] = 0.0;
    out[5] = 0.0;
    out[8] = 0.0;
    out[9] = 0.0;
  }
  out[6] = e.peak.time.ut;
  out[7] = e.peak.altitude;
  out[10] = e.partial_end.time.ut;
  out[11] = e.partial_end.altitude;
  return 0;
}

/*
 * Next global solar eclipse, starting from ut_start.
 * When `next` != 0, calls Astronomy_NextGlobalSolarEclipse.
 * out[0] kind (2 partial, 3 annular, 4 total)
 * out[1] obscuration (valid only for annular/total)
 * out[2] peak.ut
 * out[3] distance (km from Earth centre to shadow axis)
 * out[4] latitude (deg, valid only for annular/total)
 * out[5] longitude (deg, valid only for annular/total)
 */
SN_API int sn_search_global_solar_eclipse(double ut_start, int next,
                                          double *out) {
  if (out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut_start);
  astro_global_solar_eclipse_t e = next
      ? Astronomy_NextGlobalSolarEclipse(t)
      : Astronomy_SearchGlobalSolarEclipse(t);
  if (e.status != ASTRO_SUCCESS) return (int)e.status;
  out[0] = (double)e.kind;
  out[2] = e.peak.ut;
  out[3] = e.distance;
  if (e.kind == ECLIPSE_ANNULAR || e.kind == ECLIPSE_TOTAL) {
    out[1] = e.obscuration;
    out[4] = e.latitude;
    out[5] = e.longitude;
  } else {
    out[1] = 0.0;
    out[4] = 0.0;
    out[5] = 0.0;
  }
  return 0;
}

/*
 * Next transit of Mercury (0) or Venus (1) across the Sun's disc.
 * When `next` != 0, calls Astronomy_NextTransit.
 * out[0] start.ut
 * out[1] peak.ut
 * out[2] finish.ut
 * out[3] separation (arcminutes at peak)
 */
SN_API int sn_search_transit(int body, double ut_start, int next, double *out) {
  if ((body != BODY_MERCURY && body != BODY_VENUS) || out == 0)
    return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut_start);
  astro_transit_t tr = next
      ? Astronomy_NextTransit((astro_body_t)body, t)
      : Astronomy_SearchTransit((astro_body_t)body, t);
  if (tr.status != ASTRO_SUCCESS) return (int)tr.status;
  out[0] = tr.start.ut;
  out[1] = tr.peak.ut;
  out[2] = tr.finish.ut;
  out[3] = tr.separation;
  return 0;
}

/*
 * Next maximum elongation of Mercury (0) or Venus (1) after ut_start.
 * out[0] time.ut
 * out[1] visibility (0 morning / western, 1 evening / eastern)
 * out[2] elongation (deg)
 * out[3] ecliptic_separation (deg)
 */
SN_API int sn_search_max_elongation(int body, double ut_start, double *out) {
  if ((body != BODY_MERCURY && body != BODY_VENUS) || out == 0)
    return SN_ERR_BAD_ARGUMENT;
  astro_elongation_t r = Astronomy_SearchMaxElongation(
      (astro_body_t)body, Astronomy_TimeFromDays(ut_start));
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  out[0] = r.time.ut;
  out[1] = (r.visibility == VISIBLE_EVENING) ? 1.0 : 0.0;
  out[2] = r.elongation;
  out[3] = r.ecliptic_separation;
  return 0;
}

/*
 * Next time the heliocentric ecliptic longitude of `body` relative to Earth
 * reaches `target_rel_lon` (deg in [0, 360)). For superior planets (Mars..
 * Pluto), target_rel_lon = 0 is opposition and 180 is conjunction.
 */
SN_API int sn_search_relative_longitude(int body, double target_rel_lon,
                                        double ut_start, double *out_ut) {
  if (body < BODY_MERCURY || body > BODY_PLUTO || body == BODY_EARTH ||
      out_ut == 0)
    return SN_ERR_BAD_ARGUMENT;
  astro_search_result_t r = Astronomy_SearchRelativeLongitude(
      (astro_body_t)body, target_rel_lon, Astronomy_TimeFromDays(ut_start));
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  *out_ut = r.time.ut;
  return 0;
}

/*
 * Next time the Sun's apparent ecliptic longitude reaches `target_lon` (deg)
 * within `limit_days` from `ut_start`.
 */
SN_API int sn_search_sun_longitude(double target_lon, double ut_start,
                                   double limit_days, double *out_ut) {
  if (out_ut == 0) return SN_ERR_BAD_ARGUMENT;
  astro_search_result_t r = Astronomy_SearchSunLongitude(
      target_lon, Astronomy_TimeFromDays(ut_start), limit_days);
  if (r.status != ASTRO_SUCCESS) return (int)r.status;
  *out_ut = r.time.ut;
  return 0;
}

/*
 * Next lunar eclipse starting from ut_start.
 * When `next` != 0, calls Astronomy_NextLunarEclipse (pass previous peak ut).
 * out[0] kind (1 penumbral, 2 partial, 4 total)
 * out[1] obscuration (0..1, 0 for penumbral)
 * out[2] peak.ut
 * out[3] sd_penum (minutes)
 * out[4] sd_partial (minutes, 0 if penumbral)
 * out[5] sd_total (minutes, 0 if not total)
 */
SN_API int sn_search_lunar_eclipse(double ut_start, int next, double *out) {
  if (out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut_start);
  astro_lunar_eclipse_t e = next ? Astronomy_NextLunarEclipse(t)
                                 : Astronomy_SearchLunarEclipse(t);
  if (e.status != ASTRO_SUCCESS) return (int)e.status;
  out[0] = (double)e.kind;
  out[1] = e.obscuration;
  out[2] = e.peak.ut;
  out[3] = e.sd_penum;
  out[4] = e.sd_partial;
  out[5] = e.sd_total;
  return 0;
}

/*
 * Topocentric astrometric J2000 coordinates (no annual aberration) and
 * topocentric distance (AU) for a solar-system body. Directly comparable with
 * J2000 star catalogue coordinates for lunar occultation geometry.
 * out[0] right ascension J2000 (h)
 * out[1] declination J2000 (deg)
 * out[2] topocentric distance (AU)
 */
SN_API int sn_body_j2000_astrometric(int body, double ut, double lat,
                                     double lon, double elev, double *out) {
  if (!valid_body(body) || out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut);
  astro_observer_t obs = make_observer(lat, lon, elev);
  astro_equatorial_t equ = Astronomy_Equator(
      (astro_body_t)body, &t, obs, EQUATOR_J2000, NO_ABERRATION);
  if (equ.status != ASTRO_SUCCESS) return (int)equ.status;
  out[0] = equ.ra;
  out[1] = equ.dec;
  out[2] = equ.dist;
  return 0;
}

/*
 * Vector from the observer to a body in the J2000 equatorial system (EQJ),
 * astrometric: the body is where it was when the light now arriving left it.
 * (The Moon's 1.3 s light time is ignored by Astronomy_GeoVector.)
 * out[0..2] x, y, z (AU); out[3] one-way light time (days).
 */
SN_API int sn_body_vector(int body, double ut, double lat, double lon,
                          double elev, double *out) {
  if (!valid_body(body) || out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut);
  astro_vector_t geo =
      Astronomy_GeoVector((astro_body_t)body, t, NO_ABERRATION);
  if (geo.status != ASTRO_SUCCESS) return (int)geo.status;
  astro_vector_t obs = Astronomy_ObserverVector(
      &t, make_observer(lat, lon, elev), EQUATOR_J2000);
  if (obs.status != ASTRO_SUCCESS) return (int)obs.status;
  out[0] = geo.x - obs.x;
  out[1] = geo.y - obs.y;
  out[2] = geo.z - obs.z;
  out[3] =
      sqrt(out[0] * out[0] + out[1] * out[1] + out[2] * out[2]) / C_AUDAY;
  return 0;
}

/* Heliocentric EQJ position (AU) of a body at `ut`. out[0..2] x, y, z. */
SN_API int sn_helio_vector(int body, double ut, double *out) {
  if (!valid_body(body) || out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_vector_t v =
      Astronomy_HelioVector((astro_body_t)body, Astronomy_TimeFromDays(ut));
  if (v.status != ASTRO_SUCCESS) return (int)v.status;
  out[0] = v.x;
  out[1] = v.y;
  out[2] = v.z;
  return 0;
}

/*
 * IAU rotation axis of a body at `ut` (pass the light emission time).
 * out[0..2] north pole unit vector (EQJ); out[3] prime meridian angle W (deg,
 * not reduced; System III for Jupiter); out[4] TT days since J2000.
 */
SN_API int sn_rotation_axis(int body, double ut, double *out) {
  if (!valid_body(body) || out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_time_t t = Astronomy_TimeFromDays(ut);
  astro_axis_t a = Astronomy_RotationAxis((astro_body_t)body, &t);
  if (a.status != ASTRO_SUCCESS) return (int)a.status;
  out[0] = a.north.x;
  out[1] = a.north.y;
  out[2] = a.north.z;
  out[3] = a.spin;
  out[4] = t.tt;
  return 0;
}

/*
 * Jovicentric EQJ positions (AU) of Io, Europa, Ganymede and Callisto at `ut`
 * (pass the light emission time). out[0..11] = x, y, z per moon.
 */
SN_API int sn_jupiter_moons(double ut, double *out) {
  if (out == 0) return SN_ERR_BAD_ARGUMENT;
  astro_jupiter_moons_t m = Astronomy_JupiterMoons(Astronomy_TimeFromDays(ut));
  const astro_state_vector_t *v[4] = {&m.io, &m.europa, &m.ganymede,
                                      &m.callisto};
  for (int i = 0; i < 4; ++i) {
    if (v[i]->status != ASTRO_SUCCESS) return (int)v[i]->status;
  }
  for (int i = 0; i < 4; ++i) {
    out[3 * i] = v[i]->x;
    out[3 * i + 1] = v[i]->y;
    out[3 * i + 2] = v[i]->z;
  }
  return 0;
}
