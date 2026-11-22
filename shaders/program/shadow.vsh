/*
--------------------------------------------------------------------------------

  Photon Shader by SixthSurge

  program/shadow:
  Render shadow map

--------------------------------------------------------------------------------
*/

#include "/include/global.glsl"

out vec2 uv;

flat out uint material_mask;
flat out vec3 tint;

#ifdef WATER_CAUSTICS
out vec3 scene_pos;
#endif

#if (defined PROGRAM_SHADOW_WATER || defined PROGRAM_SHADOW_FALLBACK)          \
    && !defined COLORWHEEL
// Shadow tint of water before caustics. It depends only on the flat vertex
// color, so it is computed once per vertex instead of once per fragment
flat out vec3 water_shadow_color;
#endif

#ifdef SHADOW_VOXEL_REDIRECT
// Set for quads moved to the voxel atlas, see redirect_to_voxel_atlas()
flat out int voxel_id;
out float voxel_full;
#endif

// --------------
//   Attributes
// --------------

attribute vec3 at_midBlock;
attribute vec4 at_tangent;
attribute vec3 mc_Entity;
attribute vec2 mc_midTexCoord;

// ------------
//   Uniforms
// ------------

uniform sampler2D tex;
uniform sampler2D noisetex;

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;

uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;

uniform vec3 cameraPosition;

uniform float near;
uniform float far;

uniform float frameTimeCounter;
uniform float rainStrength;
uniform float wetness;

uniform vec2 taa_offset;
uniform vec3 light_dir;

uniform float world_age;
uniform float time_sunrise;
uniform float time_noon;
uniform float time_sunset;
uniform float time_midnight;
uniform float biome_temperature;
uniform float biome_humidity;

#ifdef COLORED_LIGHTS
#ifndef PHOTON_LPV_ATLAS
writeonly uniform uimage3D voxel_img;
#endif

uniform int renderStage;
#endif

#ifdef SHADOW_VOXEL_REDIRECT
uniform int frameCounter;
#endif

// ------------
//   Includes
// ------------

#include "/include/lighting/shadows/distortion.glsl"
#include "/include/vertex/displacement.glsl"

#if (defined PROGRAM_SHADOW_WATER || defined PROGRAM_SHADOW_FALLBACK)          \
    && !defined COLORWHEEL
#include "/include/utility/color.glsl"

const float distance_through_water = 5.0; // m

vec3 biome_water_coeff(vec3 biome_water_color) {
    const float density_scale = 0.15;
    const float biome_color_contribution = 0.33;

    const vec3 base_absorption_coeff
        = vec3(WATER_ABSORPTION_R, WATER_ABSORPTION_G, WATER_ABSORPTION_B)
        * rec709_to_working_color;
    const vec3 forest_absorption_coeff
        = -density_scale * log(vec3(0.1245, 0.1797, 0.7108));

#ifdef BIOME_WATER_COLOR
    vec3 biome_absorption_coeff = -density_scale * log(biome_water_color + eps)
        - forest_absorption_coeff;

    return max0(
        base_absorption_coeff
        + biome_absorption_coeff * biome_color_contribution
    );
#else
    return base_absorption_coeff;
#endif
}
#endif

#if defined PHOTON_LPV_ATLAS
#include "/include/lighting/lpv/atlas.glsl"
#elif defined COLORED_LIGHTS
#include "/include/lighting/lpv/voxelization.glsl"
#endif

void main() {
    uv = gl_MultiTexCoord0.xy;
    material_mask = uint(mc_Entity.x - 10000.0);
    tint = gl_Color.rgb;

#if defined SHADOW_VOXEL_REDIRECT
    if (redirect_to_voxel_atlas(material_mask)) {
#ifdef WATER_CAUSTICS
        scene_pos = vec3(0.0);
#endif
        return;
    }
#elif defined COLORED_LIGHTS && !defined PHOTON_LPV_ATLAS                     \
    && !defined PROGRAM_SHADOW_ENTITIES
    update_voxel_map(material_mask);
#endif

#if defined WORLD_NETHER
    // No shadows, discard vertices now
    gl_Position = vec4(-1.0);
    return;
#endif

#if (defined PROGRAM_SHADOW_WATER || defined PROGRAM_SHADOW_FALLBACK)          \
    && !defined COLORWHEEL
    if (material_mask == 1) {
        vec3 biome_water_color
            = srgb_eotf_inv(tint) * rec709_to_working_color;
        vec3 absorption_coeff = biome_water_coeff(biome_water_color);

        water_shadow_color
            = 0.25 * exp(-absorption_coeff * distance_through_water);
    } else {
        water_shadow_color = vec3(0.0);
    }
#endif

    bool is_top_vertex = uv.y < mc_midTexCoord.y;

    vec3 pos = transform(gl_ModelViewMatrix, gl_Vertex.xyz);

#if !defined PROGRAM_SHADOW_ENTITIES
    // Animations
    pos = transform(shadowModelViewInverse, pos);
    pos = pos + cameraPosition;
    pos = animate_vertex(
        pos,
        is_top_vertex,
        clamp01(rcp(240.0) * gl_MultiTexCoord1.y),
        material_mask
    );
    pos = pos - cameraPosition;

#ifdef WATER_CAUSTICS
    scene_pos = pos;
#endif

    pos = transform(shadowModelView, pos);
    ;
#endif

    vec3 shadow_clip_pos = project_ortho(gl_ProjectionMatrix, pos);
    shadow_clip_pos = distort_shadow_space(shadow_clip_pos);
    shadow_clip_pos.xy = shadow_clip_to_region(shadow_clip_pos.xy);

    gl_Position = vec4(shadow_clip_pos, 1.0);
}
