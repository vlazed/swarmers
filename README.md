# Swarmers <!-- omit from toc -->

Make Itano proud

## Table of Contents <!-- omit from toc -->

- [Description](#description)
  - [Features](#features)
- [Usage](#usage)
  - [Gotchas](#gotchas)
- [Rationale](#rationale)
- [Disclaimer](#disclaimer)

## Description

Swarmers is a tool for arranging attached entities around a moving point pattern. A swarmer generates points from its selected shape, and then entities attached through the Swarmer tool follow the corresponding points as the pattern moves.

### Features

- **Shape options**: Choose from cube, line (WIP), polygon (WIP), and sphere.
- **Configurable distribution**: Adjust the point count, radius, and time to control the pattern.
- **Noise animation**: Set the noise scale and smoothness to change how the points move over time.
- **Attachment management**: Select a swarmer, attach entities, review the attached entity list, or detach entities from the tool panel.
- **Per-entity orientation**: Align each attached entity's forward direction to any positive or negative X, Y, or Z axis, and set pitch, yaw, and roll offsets.
- **Save and duplicator (WIP) support**: Attachments and their orientation settings are restored when the swarmer and attached entities are included in the same save or duplication.

## Usage

1. Spawn a **Swarmer Entity** from the **Entities** tab.
2. Find the **Swarmer** tool under **Stop Motion Helper** tool category.
3. Right-click a swarmer to select it.
4. Left-click an entity to attach it. The entity follows the corresponding generated point.
5. Use the tool panel to see attached entities, detach them, and customize each entity's forward axis and angle offsets.
6. Right-click the swarmer and choose **Edit Properties...** to adjust its shape, count, radius, time, and noise settings.

For relationships to restore in a save, include both the swarmer and the entities attached to it. Attachments outside the copied set are not restored.

### Gotchas

- Swarmers cannot be attached in a way that creates a cycle in their relationships. For example, if you have swarmer entity A attached to swarmer entity B, you can't try to attach swarmer entity B back to A.

## Rationale

Ichirō Itano (板野 一郎) is known for animating chaotic action scenes. These animations are named "Itano Circus", which depict a subject navigating or dodging a *swarm* of projectiles, whether it is missiles, bullets, or even appendages (see [this animation](https://www.sakugabooru.com/post/show/46428), which depicts a classic Itano circus from Macross Plus).

Achieving an Itano circus in Stop Motion Helper (SMH) requires keyframing multiple entities moving in erratic motions as they travel along a path. This already becomes cumbersome with the current Stop Motion Helper system, because the animator would need to keep track of each individual projectile's path and get it moving at the same speed as other projectiles. While the SMH Spawner can alleviate this work, it produces a predictable trajectory that lacks the chaos of an Itano circus.

Since then, I've made a few innovations to make a functional Itano circus. For one, the [SMH Offsetter](https://steamcommunity.com/sharedfiles/filedetails/?id=3814701921) provides a good foundation for making a subject move consistently with the camera view. The swarmer tool is the next innovation: it can

- attach multiple projectile models to points on a swarmer.
- move points in a deterministic manner: that is, the same input produces the same output. Under the hood, it uses a 3D Perlin noise algorithm for the swarmer's point formation. That makes it possible to perform multiple render passes of the animation.

## Disclaimer

**This tool has been tested in singleplayer.** Although it may function in multiplayer, please expect bugs and report any that you observe in the issue tracker.
