#if !defined INCLUDE_SKY_CLOUDS_SAMPLING
#define INCLUDE_SKY_CLOUDS_SAMPLING

#if defined WORLD_OVERWORLD \
    && !(defined PHOTON_NO_COMPUTE && defined BLOCKY_CLOUDS)
float read_clouds_apparent_distance(vec2 uv) {
    return min_of(textureGather(colortex12, uv * taau_render_scale, 0));
}

vec4 read_clouds_and_aurora_color(vec2 uv) {
    // Soften clouds for new pixels
    float pixel_age
        = texelFetch(colortex12, ivec2(uv * view_res * taau_render_scale), 0).y;
    float ld = 2.0 * dampen(max0(1.0 - 0.1 * pixel_age));

    vec4 result = textureLod(colortex11, uv * taau_render_scale, ld);

    if (LIGHTNING_FLASH_UNIFORM > 0.01) {
        // Explicit level: c1 and d4 call this in non-uniform control flow,
        // and colortex12 has no mipmaps, so level 0 is what texture() reads
        float ambient_scattering
            = textureLod(colortex12, uv * taau_render_scale, 0.0).z;
        result.xyz += LIGHTNING_FLASH_UNIFORM * lightning_flash_intensity
            * ambient_scattering;
    }

    result.xyz *= clamp01(1.0 - blindness - darknessFactor);

    return result;
}
#endif

// Sample filtered clouds
vec4 read_clouds_and_aurora(vec2 uv, out float apparent_distance) {
#if defined WORLD_OVERWORLD && defined PHOTON_NO_COMPUTE                     \
    && defined BLOCKY_CLOUDS
    // Blocky clouds leave only the aurora in the clouds buffer, at sky
    // distance. Not reading the clouds data texture frees the texture unit
    // that the minecraft cloud texture takes in deferred shading
    apparent_distance = 1e6;
    vec4 result = textureLod(colortex11, uv * taau_render_scale, 0.0);

    result.xyz *= clamp01(1.0 - blindness - darknessFactor);

    return result;
#elif defined WORLD_OVERWORLD
    apparent_distance = read_clouds_apparent_distance(uv);
    return read_clouds_and_aurora_color(uv);
#else
    return vec4(0.0, 0.0, 0.0, 1.0);
#endif
}

#endif // INCLUDE_SKY_CLOUDS_SAMPLING
