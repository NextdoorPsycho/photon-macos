<br><br>

<h1 align = "center">Photon Shaders for macOS</h1>

<p align = "center">SixthSurge's Photon, changed to run on Macs with colored lights and distant terrain</p>

![Screenshot](docs/images/rainbow.png)

This is the macOS version of [Photon](https://github.com/sixthsurge/photon). The original does not support Macs: Apple's OpenGL stops at version 4.1, which has no compute shaders and allows fewer textures per shader than Photon uses. This version replaces those parts and is tuned for Apple GPUs. On Windows or Linux, use the original.

## Installation

1. Install [Iris](https://irisshaders.dev/download) and Sodium for your Minecraft version.
2. Download the zip from this repository's [releases](https://github.com/NextdoorPsycho/photon-macos/releases). For the newest changes, take the [current state of `main`](https://github.com/NextdoorPsycho/photon-macos/archive/refs/heads/main.zip) instead.
3. Put the zip in `.minecraft/shaderpacks` without unpacking it and select it in the Iris shader menu.

The builds on Modrinth are the original Photon, not this version.

## What works on a Mac

| | OpenGL | Vulkan |
|---|---|---|
| Iris | Any recent version | 1.12.3 and newer |
| Colored lights | Yes, with a method made for OpenGL 4.1 | Yes, the original method |
| Distant terrain | Voxy, if your build of it runs on a Mac | Voxy, if your build of it runs on a Mac |
| Render scaling | Yes | Yes, but Voxy turns it off |

To switch, open Video Settings, set Graphics API to Prefer OpenGL or Prefer Vulkan and restart the game. On a Mac, Vulkan runs through MoltenVK, which comes with Minecraft.

Tested on an M5 Max with Minecraft 26.3 (Iris 1.11.7, OpenGL) and 26.4.1 (Iris 1.12.5, OpenGL and Vulkan). Other Macs with an Apple chip should work. If yours does not, start with the Low profile.

If the frame rate is too low, change these first:

* Colored Lights off, or the Medium profile
* Render Scale at 75% on Retina displays
* Shadow Distance at 64 or 96 blocks

## Known problem

On OpenGL with Iris 1.12, the game can crash when you change shader settings, the shader pack or the render distance inside a world. It is a bug in Iris on macOS and also happens with other shader packs ([issue 3529](https://github.com/IrisShaders/Iris/issues/3529)). Change these settings from the title screen, or play on Vulkan.

## Changes from the original

* Colored lights, skylight and shadows that work without compute shaders
* Less work per frame in clouds, fog and shadows
* Less grain in soft shadows and in clouds while the camera turns
* Sharper textures and distant leaves: FXAA skips pixels that TAA has already smoothed
* More settings for colored lights: Wall Bounce, Daylight Boost, Tint Vanilla Lightmap, Ambient Occlusion and Block Light Shadows
* Distant terrain drawn by Voxy, on OpenGL and on Vulkan

## Features
* Fully revamped sky, lighting and water 
* Detailed clouds with many layers and cloud types
* Immersive weather system providing different skies each day
* Voxel-based colored lighting (High and Ultra profiles)
* Screen-space reflections
* Volumetric fog
* Soft shadows with variable-size penumbras
* Detailed ambient occlusion (GTAO)
* Camera effects: bloom, depth of field, motion blur
* Much improved image quality with TAA, FXAA and CAS
* Temporal upscaling (Render Scaling)
* Extensive settings menu allowing you to customize every aspect of the shader
* Full labPBR resource pack support

## Showcase videos

<div align = "center">
	<a href="http://www.youtube.com/watch?feature=player_embedded&v=vxE_CVeU8Rs" target="_blank"><img src="http://img.youtube.com/vi/vxE_CVeU8Rs/0.jpg" border="0"/></a>
	<p> by iambeen
	<br><br>
</div>

<div align = "center">
	<a href="http://www.youtube.com/watch?feature=player_embedded&v=gMLFZMBK-ZQ" target="_blank"><img src="http://img.youtube.com/vi/gMLFZMBK-ZQ/0.jpg" border="0"/></a>
	<p> by CosmicNexus
	<br><br>
</div>

<div align = "center">
	<a href="http://www.youtube.com/watch?feature=player_embedded&v=_aSmM7jg9Nw" target="_blank"><img src="http://img.youtube.com/vi/_aSmM7jg9Nw/0.jpg" border="0"/></a>
	<p> by VIPUL
	<br><br>
</div>

## Acknowledgments

* Menu translations:
  * [NakiriRuri](https://github.com/NakiriRuri) and [OrzMiku](https://github.com/Orzmiku) - Chinese Simplified (China; Mandarin)
  * [ChunghwaMC](https://github.com/ChunghwaMC) - Chinese Traditional (Taiwan; Mandarin)
  * [Jmayk](https://github.com/Jmayk-dev) - Italian
  * [Timtaran](https://github.com/Timtaran) - Russian
  * [shihyeon](https://github.com/shihyeon) - Korean
  * [DVRKHz](https://github.com/DVRKHz) - Spanish
  * [Patatagod69](https://github.com/PatataNL) - Dutch
  * sincerity - Estonian
  * [Theuska](https://github.com/Theuska) - Brazilian Portuguese
  * [FourthEcho](https://github.com/FourthEcho) - German
* [Emin](https://github.com/EminGT) - Shadow bias method from [Complementary Reimagined](https://www.complementary.dev/shaders/) (fully fixes peter panning and light leaking underground!)
* [DrDesten](https://github.com/DrDesten) - Depth tolerance calculation for SSR (helps to prevent false reflections)
* [Essentuan](https://github.com/Essentuan) - Photonics mod support and the sky map fix for distant terrain ([pull request 625](https://github.com/sixthsurge/photon/pull/625))
* [cochcoder](https://github.com/cochcoder) - Skipping empty cloud layers and shadow lookups outside the shadow map ([pull request 724](https://github.com/sixthsurge/photon/pull/724))
* [Jessie](https://github.com/Jessie-LC) - f0 and f82 values for labPBR hardcoded metals
* [Sledgehammer Games](https://www.sledgehammergames.com/) - Bloom downsampling method used in Call of Duty Advanced Warfare (described [here](http://www.iryoku.com/next-generation-post-processing-in-call-of-duty-advanced-warfare))
* http://momentsingrapics.de/ - Blue noise texture
* [NASA Scientific Visualization Studio](https://svs.gsfc.nasa.gov/4851) - Galaxy image

## Credits and license

Photon is made by [SixthSurge](https://github.com/sixthsurge). Their [Discord server](https://discord.gg/ngEW66HScd) and [Ko-fi page](https://ko-fi.com/sixthsurge) are the places to follow and support the original. Please do not report problems of this version there.

The [Photon license](LICENSE) applies here too. It does not allow uploads of Photon or changed versions to sites that pay creators, such as Modrinth and CurseForge, without SixthSurge's permission.
