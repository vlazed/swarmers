# Swarmers <!-- omit from toc -->

Make Itano proud

## Table of Contents <!-- omit from toc -->

- [Description](#description)
  - [Features](#features)
- [Usage](#usage)
- [Disclaimer](#disclaimer)

## Description

Swarmers is a tool for arranging attached entities around a moving point pattern. A swarmer generates points from its selected shape, and then entities attached through the Swarmer tool follow the corresponding points as the pattern moves.

### Features

- **Shape options**: Choose from cube, line, polygon, and sphere.
- **Configurable distribution**: Adjust the point count, radius, and time to control the pattern.
- **Noise animation**: Set the noise scale and smoothness to change how the points move over time.
- **Attachment management**: Select a swarmer, attach entities, review the attached entity list with icons, or detach entities from the tool panel.
- **Per-entity orientation**: Align each attached entity's forward direction to any positive or negative X, Y, or Z axis, and set pitch, yaw, and roll offsets.
- **Cycle prevention**: Swarmers cannot be attached in a way that creates a cycle in their relationships.
- **Save and duplicator (WIP) support**: Attachments and their orientation settings are restored when the swarmer and attached entities are included in the same save or duplication.

## Usage

1. Spawn a **Swarmer Entity** from the **Entities** tab.
2. Find the **Swarmer** tool under **Stop Motion Helper** tool category.
3. Right-click a swarmer to select it.
4. Left-click an entity to attach it. The entity follows the corresponding generated point.
5. Use the tool panel to see attached entities, detach them, and customize each entity's forward axis and angle offsets.
6. Right-click the swarmer and choose **Edit Properties...** to adjust its shape, count, radius, time, and noise settings.

For relationships to restore in a save, include both the swarmer and the entities attached to it. Attachments outside the copied set are not restored.

## Disclaimer

**This tool has been tested in singleplayer.** Although it may function in multiplayer, please expect bugs and report any that you observe in the issue tracker.
