---
paths:
  - "**/*{hand,gaze,pinch,portal,hud,landmark,tracker,cursor}*.{ts,tsx,js,swift,py}"
  - "**/{hud,portal,vision,tracking}/**/*"
  - "**/*.{glsl,frag,vert}"
---

# Spatial input: one mapping, applied once, at the door

Loads when the work touches hand tracking, gaze, a HUD overlay, a canvas driven by a
sensor, or anything where a physical position becomes a pixel. Written after a ring drawn
around a person's fingers came apart six separate times in one morning.

## The rule

**A sensor coordinate becomes a screen coordinate in exactly one function, and everything
downstream works in the space that function produces.**

Downstream means everything: the gesture detector, the cursor, the hit testing, the
drawing, the physics.

## Why

Each of these was a separate diagnosis and a separate fix, and they're all the same bug:

| What the person saw                               | Cause                                                             |
| ------------------------------------------------- | ----------------------------------------------------------------- |
| The cursor isn't close to the finger              | the cursor used a physical screen model, the fingertips a mirror  |
| The circle sits farther from center than the hand | the center was mapped, the radius had its own scale               |
| A circle is impossible to finish                  | a display compression reached the detector and shrank the gesture |
| An oval, too big                                  | x divided by width, y by height, so a circle stretched            |
| The pinch isn't on the circle any more            | a hand-size knob moved the drawn point and not the detected one   |
| The ring built away from the hand                 | detector angles were in sensor space, the arc in mirrored space   |

Six fixes, each correct, each undone by the next adjustment. A wrong shape turns every
future change into a new alignment bug.

## What it buys

When the detector gets mapped coordinates, corrections disappear. Helpers that existed only
to undo a mirror applied elsewhere can be deleted. Nothing to keep in sync beats something
kept in sync carefully.

## The test

**Can a new adjustment be added in one place?** Add an imaginary knob: a zoom, a rotation, a
per-person calibration. Count how many places change. One is right. Two means someone will
change one and not the other.

## How to build it

1. One function, `toScreen(sensorPoint) -> screenPoint`. Mirror, scale, offset, clamp,
   calibration: all of it, in there.
2. Call it once per input, at the boundary, and never again further down.
3. Feed the gesture layer its output, not the raw sensor.
4. Keep the unit conversion (normalized to pixels) separate and free of decisions. If the
   pixel step contains an `if`, it isn't a unit conversion.
5. Anything that survives as a "correction for" something else says the door is in the
   wrong place. Move the door and delete the correction.

## Measure the noise first

Sensor input is noisy and every division amplifies it. Before adding a correction that needs
an estimated quantity, measure how far the result moves with a still hand. On one machine:

- direct mapping: 6px of wander
- the same point through an eye-parallax ray with per-frame depth: 117px

Predictable beats correct when a person is aiming. A constant offset gets learned in a
minute without noticing. Noise can't be learned at all.

## While a gesture is being made, nothing runs on the clock

The shape of a gesture in progress is a function of the gesture: how far round, how far
along, how fast the hand went. The only time-driven animation is the one after it completes.

Break this and something moves while the hand is still, and it always gets reported as a bug:

| What carried a clock                      | What the person saw                                     |
| ----------------------------------------- | ------------------------------------------------------- |
| a spiral's radius, `sin(u*9.1 + now/950)` | a boundary sliding back and forth forever               |
| the thinning at the ends, `now/2600`      | the edge creeping round with the hand still             |
| drifting blobs along the boundary         | weather that never settled, so no frame looked finished |

Each was added to stop a shape looking mechanical, which is a real problem with a real fix:
make it a function of the gesture. `u`, the fraction along the arc, and the total angle drawn
are both free, and both stop when the hand does.

**The test:** hold still. If anything is still moving, it's on the clock, and it shouldn't be.
