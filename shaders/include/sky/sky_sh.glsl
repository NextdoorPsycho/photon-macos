#if !defined INCLUDE_SKY_SKY_SH
#define INCLUDE_SKY_SKY_SH

uniform bool world_age_changed;

// Averages a sky SH coefficient over the last frames. A new buffer starts at
// zero or with anything else, and a NaN would stay in the average for good, so
// such a history is dropped
vec3 blend_sky_sh(vec3 previous, vec3 current, bool history_empty) {
    bool valid = !history_empty && !world_age_changed
        && all(lessThan(abs(previous), vec3(1e5)));

    return valid ? mix(previous, current, 0.05) : current;
}

#endif // INCLUDE_SKY_SKY_SH
