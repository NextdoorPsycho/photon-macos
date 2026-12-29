#if !defined INCLUDE_FOG_AIR_FOG_VL
#define INCLUDE_FOG_AIR_FOG_VL

#include "/include/fog/overworld/constants.glsl"
#include "/include/lighting/cloud_shadows.glsl"
#include "/include/lighting/shadows/distortion.glsl"
#include "/include/misc/lod_mod_support.glsl"
#include "/include/sky/atmosphere.glsl"
#include "/include/utility/encoding.glsl"
#include "/include/utility/phase_functions.glsl"
#include "/include/utility/random.glsl"
#include "/include/utility/space_conversion.glsl"

// Height falloff of the fog, integrated from the altitude where it starts
vec2 air_fog_falloff_integral(float altitude) {
    const vec2 slope = rcp(air_fog_falloff_half_life);

    vec2 height = altitude - air_fog_falloff_start;

    return min(height, 0.0)
        + (1.0 - exp2(-slope * max0(height))) * rcp(log(2.0) * slope);
}

// What else scales the fog density, for a point on the ray
vec2 air_fog_density_scale(vec3 world_pos) {
    // fade away below sea level
    vec2 scale = vec2(
        linear_step(air_fog_volume_bottom, SEA_LEVEL, world_pos.y)
        * (0.5 * OVERWORLD_FOG_INTENSITY)
    );

#ifdef AIR_FOG_CLOUDY_NOISE
    const vec3 wind = 0.0003 * vec3(1.0, 0.0, 0.7);

    float noise
        = texture(noisetex, 0.001 * world_pos.xz + wind.xz * frameTimeCounter)
              .w;

    scale.y *= 4.0 * sqr(noise);
#endif

    return scale;
}

mat2x3 raymarch_air_fog(
    vec3 world_start_pos,
    vec3 world_end_pos,
    bool sky,
    float skylight,
    float dither
) {
    vec3 world_dir = world_end_pos - world_start_pos;

    float length_sq = length_squared(world_dir);
    float norm = inversesqrt(length_sq);
    float ray_length = length_sq * norm;
    world_dir *= norm;

    vec3 shadow_start_pos
        = transform(shadowModelView, world_start_pos - cameraPosition);
    shadow_start_pos = project_ortho(shadowProjection, shadow_start_pos);

    vec3 shadow_dir = mat3(shadowModelView) * world_dir;
    shadow_dir = diagonal(shadowProjection).xyz * shadow_dir;

    float distance_to_lower_plane
        = (air_fog_volume_bottom - eyeAltitude) / world_dir.y;
    float distance_to_upper_plane
        = (air_fog_volume_top - eyeAltitude) / world_dir.y;
    float distance_to_volume_start, distance_to_volume_end;

    if (eyeAltitude < air_fog_volume_bottom) {
        // Below volume
        distance_to_volume_start = distance_to_lower_plane;
        distance_to_volume_end
            = world_dir.y < 0.0 ? -1.0 : distance_to_upper_plane;
    } else if (eyeAltitude < air_fog_volume_top) {
        // Inside volume
        distance_to_volume_start = 0.0;
        distance_to_volume_end = world_dir.y < 0.0
            ? distance_to_lower_plane
            : distance_to_upper_plane;
    } else {
        // Above volume
        distance_to_volume_start = distance_to_upper_plane;
        distance_to_volume_end
            = world_dir.y < 0.0 ? distance_to_upper_plane : -1.0;
    }

#ifdef LOD_MOD_ACTIVE
    float fog_end = float(lod_render_distance);
#else
    float fog_end = far;
#endif

    if (distance_to_volume_end < 0.0) {
        return mat2x3(vec3(0.0), vec3(1.0));
    }

    ray_length = sky ? distance_to_volume_end : ray_length;
    ray_length = clamp(ray_length - distance_to_volume_start, 0.0, fog_end);

    uint step_count = uint(
        float(air_fog_min_step_count) + air_fog_step_count_growth * ray_length
    );
    step_count = min(step_count, air_fog_max_step_count);

    // The shadow map ends near the camera and the fog behind it is evenly lit,
    // so only the near steps have to be short. The distance after a share s of
    // the steps is s * (near_length + far_length * s)
    float near_step = air_fog_near_step
        + air_fog_near_step_growth * max0(eyeAltitude - SEA_LEVEL);
    float near_length = min(ray_length, near_step * float(step_count));
    float far_length = ray_length - near_length;
    float rcp_step_count = rcp(float(step_count));

    vec3 volume_start = world_start_pos + world_dir * distance_to_volume_start;
    shadow_start_pos += shadow_dir * distance_to_volume_start;

    // The height falloff is integrated over each step, which leaves no noise
    // from it. A level ray is tilted a little to keep the quotient defined
    float falloff_dir = abs(world_dir.y) < 1e-3 ? 1e-3 : world_dir.y;
    vec2 falloff_start = air_fog_falloff_integral(volume_start.y);
    float step_start = 0.0;

    vec3 transmittance = vec3(1.0);

    mat2x3 light_sun = mat2x3(0.0); // Rayleigh, mie
    mat2x3 light_sky = mat2x3(0.0); // Rayleigh, mie

    for (int i = 0; i < step_count; ++i) {
        float s = float(i + 1) * rcp_step_count;
        float step_end = s * (near_length + far_length * s);
        float step_length = step_end - step_start;
        float t = step_start + step_length * dither;

        vec2 falloff_end = air_fog_falloff_integral(
            volume_start.y + falloff_dir * step_end
        );
        vec2 density = (falloff_end - falloff_start) * rcp(falloff_dir)
            * air_fog_density_scale(volume_start + world_dir * t);

        step_start = step_end;
        falloff_start = falloff_end;

#if defined SHADOW && !defined PROGRAM_DEFERRED0
        vec3 shadow_screen_pos
            = distort_shadow_space(shadow_start_pos + shadow_dir * t) * 0.5
            + 0.5;
        bool in_shadow_map = clamp01(shadow_screen_pos) == shadow_screen_pos;

        ivec2 shadow_texel = ivec2(
            shadow_screen_pos.xy * shadow_region_res * MC_SHADOW_QUALITY
        );

// Colored light shafts need the shadow color buffer
#if defined AIR_FOG_COLORED_LIGHT_SHAFTS && defined SHADOW_COLOR
        vec3 shadow = vec3(1.0);

        if (in_shadow_map) {
            float depth0 = texelFetch(shadowtex0, shadow_texel, 0).x;
            float depth1 = texelFetch(shadowtex1, shadow_texel, 0).x;
            vec3 color = clamp01(read_shadow_color0(shadow_texel) * 4.0);
            float color_weight
                = step(depth0, shadow_screen_pos.z) * step(eps, max_of(color));

            color = color * color_weight + (1.0 - color_weight);

            shadow = step(shadow_screen_pos.z, depth1) * color;
        }
#else
        float shadow = 1.0;

        if (in_shadow_map) {
            shadow = step(
                shadow_screen_pos.z,
                texelFetch(shadowtex1, shadow_texel, 0).x
            );
        }
#endif
#else
#define shadow 1.0
#endif

        vec3 step_optical_depth
            = fog_params.rayleigh_scattering_coeff * density.x
            + fog_params.mie_extinction_coeff * density.y;
        vec3 step_transmittance = exp(-step_optical_depth);
        vec3 step_transmitted_fraction
            = (1.0 - step_transmittance) / max(step_optical_depth, eps);

        vec3 visible_scattering = step_transmitted_fraction * transmittance;

        light_sun[0] += visible_scattering * density.x * shadow;
        light_sun[1] += visible_scattering * density.y * shadow;
        light_sky[0] += visible_scattering * density.x;
        light_sky[1] += visible_scattering * density.y;

        transmittance *= step_transmittance;
    }

    light_sun[0] *= fog_params.rayleigh_scattering_coeff;
    light_sun[1] *= fog_params.mie_scattering_coeff;
    light_sky[0] *= fog_params.rayleigh_scattering_coeff;
    light_sky[1] *= fog_params.mie_scattering_coeff;

    if (!sky) {
        // Skylight falloff
        light_sky[0] *= max(skylight, eye_skylight);
        light_sky[1] *= max(skylight, eye_skylight);
    }

    float LoV = dot(world_dir, light_dir);
    float mie_phase = 0.7 * henyey_greenstein_phase(LoV, 0.5)
        + 0.3 * henyey_greenstein_phase(LoV, -0.2);

    /*
    // Single scattering
    vec3 scattering  = light_color * (light_sun * vec2(isotropic_phase,
    mie_phase)); scattering += ambient_color * (light_sky *
    vec2(isotropic_phase));
    /*/
    // Multiple scattering
    vec3 scattering = vec3(0.0);
    float scatter_amount = 1.0;
    float anisotropy = 1.0;

#if defined PROGRAM_DEFERRED0
    vec3 ambient_color = ambient_color_fog;
#endif

    scattering += 2.0 * light_sky * vec2(isotropic_phase) * ambient_color;

    for (int i = 0; i < 4; ++i) {
        float mie_phase = 0.7 * henyey_greenstein_phase(LoV, 0.5 * anisotropy)
            + 0.3 * henyey_greenstein_phase(LoV, -0.2 * anisotropy);

        scattering += scatter_amount
            * (light_sun * vec2(isotropic_phase, mie_phase)) * light_color
            * (1.0 - 0.9 * rainStrength);

        scatter_amount *= 0.5;
        anisotropy *= 0.7;
    }
    //*/

    scattering *= clamp01(1.0 - blindness - darknessFactor);

    // Artifically brighten fog in the early morning and evening (looks nice)
    float evening_glow
        = 0.75 * linear_step(0.05, 1.0, exp(-300.0 * sqr(sun_dir.y + 0.02)));
    scattering += scattering * evening_glow;

    return mat2x3(scattering, transmittance);
}

#endif // INCLUDE_FOG_AIR_FOG_VL
