---
name: nalana
description: "Model, light and render 3D scenes, props, rooms and hero art in Nalana (a Blender fork with an AI layer) or plain Blender, through the blender MCP. Use for Nalana, Blender, any 3D render. Not nano banana."
triggers: >-
  Model, light and render in Nalana, the "Cursor for Blender" app, or plain Blender, through the blender MCP tools: 3D scenes, props, rooms, product shots, set visualization and website hero art. Use whenever the user says Nalana, Blender, a 3D render, a 3D scene, a rendered room or diorama, isometric or skeuomorphic art. Nalana is NOT nano banana (Gemini image gen); never route one to the other.
---

# Nalana and Blender

Nalana is a Blender fork with an AI layer. Under the hood it's Blender, so every `bpy` script and
the `blender` MCP tools work on it unchanged. If `/Applications/Nalana.app` isn't there, use plain
Blender: everything below applies except the sections that name Nalana's own AI.

## Connect first, every time

```bash
~/.claude/skills/nalana/scripts/nalana-mcp
```

It installs the MCP for Blender add-on into Nalana's own add-on folder, launches Nalana with the
server started, and waits for port 9876. Then call `mcp__blender__get_addon_status`. A "Connection
closed before receiving any data" right after a relaunch is the client holding a dead socket: make
one more call and it reconnects.

**The socket has no password.** Read in the add-on's source (1.8): it listens on localhost:9876,
accepts any client, and `execute_code` runs whatever Python it's sent, as you. So while the server is
up, any program on this Mac can run code as you. `nalana-mcp` turns it on for this launch only. It
doesn't save the add-on as enabled, and it keeps the auto-start flag off, so the next launch of
Nalana has no server until you run the script again. If an earlier version of the script saved the
add-on as enabled, the next run takes that back. A .blend saved under an older version may still carry
the auto-start flag: the script clears it on anything opened in its own session, but opening that file
in a plain launch with the add-on enabled by hand would start the server, so re-save old scenes after
opening them through the script. Quit Nalana when you're done, and don't leave it running while you run
downloaded code.

- Nalana reads add-ons from `~/Library/Application Support/Blender/5.1`, while plain Blender and
  `uvx mcp-for-blender install-addon` default to `5.2`. With the add-on only in 5.2, Nalana listens on
  its own `:8766` (its web panel) and nothing on `:9876`.
- A running Nalana ignores `--python`, and its quit dialog cancels an AppleScript quit, so the
  script stops it with `pkill` first. Save open work before running it.
- **Another session may be in the live app.** Check first (`lsof -nP -iTCP:9876 -sTCP:LISTEN`). If
  it's up, never run `nalana-mcp`: its `pkill` wipes that scene. Render from a script in a second,
  headless instance instead: `Nalana -b --factory-startup --python <script.py> -- <out_dir>`.

## Working in it

Follow the blender MCP server's own instructions (look nodes up by type, read enum identifiers before
assigning them). Render stills through `bpy.ops.render.render(write_still=True)` to a path under the
project, then `look` with `image=` the file to check it. Poly Haven and Sketchfab are off by default in
the add-on; enable them in the scene properties (`blendermcp_use_polyhaven = True`) before `search_assets`.

## Modeling a real object: make it read as the real thing

- **Armor and shells are thin sheets, never solid lumps.** Hollowing a solid after the fact barely
  changes the read. Build the form as plates from the start, with rolled rims and big dark openings.
- **Openings that define the object go all the way through.** Shallow pockets read as paint.
- **Letterforms never cut into a neighboring feature at an angle.** Keep a strip of base material between
  a letter and any ridge, and check every render at 128px as well as full size.
- **Separate parts need a real edge.** A color change on a continuous surface reads as one block; a step
  or gap reads as two parts.
- **Exact booleans fail silently on lofted shells.** Print the face count after every boolean, and use
  MANIFOLD on lofted meshes.
- **A wearable shell is an open surface solidified, not a solid minus a cavity.** Delete faces with normal z
  below -0.6, Solidify inward, then turn inward-facing faces dark so slots still read as openings.
- **Logos render with no shadow.**

## Nalana's own modeler comes first

Nalana has its own AI modeler. One prompt plus a reference photo can beat dozens of hand-coded bpy versions
of an organic shape. Hand-written bpy is for edits on top of that, never the first draft.

It needs a sign-in: `nalana-mcp` prints whether `~/.nalana/auth.json` exists. Without it, the bridge's
`/chat/send` answers "Sign in to use Nalana", while plain bpy through :9876 still works. Check before
planning around it, and say BLOCKED in one line if signed out. The person signs in once in Nalana's panel,
never the agent.

To drive it from a session: the bridge listens on 127.0.0.1:8765 and wants the bearer token in
`nalana.bridge_server._token` (read it inside Blender via the MCP and write it to a 0600 scratch file, never
print it). POST `/chat/send` with `{"text": ..., "images": [{"dataUrl": "data:image/png;base64,..."}]}`, then
poll `/state` until `is_processing` and `is_thinking` are both false. It binds to the active object, so
save the scene first.

## Iterating on a mark or hero object

- **Never leave the version they approved.** Before any rebuild, search the conversation for their approvals
  and build on the approved file. A new pipeline is a reset they have to ask for.
- **Never patch a cylinder into a head.** The form reads from silhouette. Change the outline, not the surface.
- **Their spatial descriptions are the spec, read twice.** Restate it in one line before modeling, and build
  that, not a near cousin.
- **One material per color.** Noise textures read Object coords of the main mesh so scale matches on every part.
- **Never claim a win before they see it.** Report what reads and what doesn't, plainly.
- **Every render, three sizes.** Full, 128px and 48px.
- **Check the parent before measuring anything.** Edits that read `v.co` instead of `matrix_world @ v.co` hit
  the wrong part. Print `matrix_world` first.
- **Two bands that meet must share one profile.** Sample the existing band's radius just inside its edge, smooth
  it, and reuse it.
- **Never fix wobbly edges with wide-window smoothing.** Pin any vertex whose two boundary edges meet under 140
  degrees, smooth the rest, and back up the mesh first.
- **A patched mesh gets rebuilt, not patched again.** After two rounds of fixes that each make a new bump, sample
  the radius on a world (theta, z) grid, blur it a little, and map it back.
- **Negative space gets cut along the camera's line of sight.** For a logo seen from one camera, extrude the
  cutter's outline along `(point - camera).normalized()`. When the same artifact survives two fixes, ask what
  geometry the camera actually sees there before touching shading.
- **Judge every change at full frame.** Crops only confirm the spot. After each change, shrink the full render
  to 600px (`sips -Z 600`) and compare it to the last approved version.
- **Open the final PNG at full size before saying anything about it.** A 600px check hides tears and ragged edges.
- **Decals on an angled plane get placed in screen space.** Pick the points in render pixels and cast camera rays
  onto the plane.
- **Raycast bad pixels back to the mesh** (BVHTree from the camera through the pixel) before guessing where they
  come from.
- **A handoff is a folder another person's agent can run.** Scripts resolve paths from `__file__`, one `render.sh`
  with every knob as a commented env var, never a login in it, and test a render from a fresh unzip.

## Headless renders that never crash onto the screen

- **Set `prefs.kernel_optimization_level = "OFF"` in every headless Cycles script on Metal.** Otherwise Cycles can
  compile specialized kernels on a background thread and crash. Generic kernels render the same image.
- **Never compare bpy wrappers with `is`.** Compare by `.name`.
- **A pipeline into `grep` hides a failed render.** Count the files written before building on them.

## Real brand marks and references

- **Use the mark exactly as the company ships it.** Pull the file from their own site, and when it only exists as a
  raster, use it as an image mask in Blender rather than redrawing it.
- **Simple-icons first, then the site.**
- **"Same vibe as X" means its feeling, never its props.** Write down what the reference does to the viewer, drop
  every prop, and build that feeling from the subject's own world.
- **Registered layers from one camera** (plate, each logo as a stencil, the hero object over a shadow catcher) let a
  page fade each one in on scroll with nothing drawn in CSS.

## When the mark changes, the rendered copies change too

A new logo isn't shipped until every render of the OLD one is gone. A baked video never says what's inside it.

- Sweep by looking: list every image, poster and video a site serves, open each one, and compare it to the new mark.
- A loop or turntable re-renders from the NEW .blend, never a re-encode of the old frames.
- Render the test frames first, look at them on the page color, then the full loop.

## Making a web 3D scene read as real

- **Render the props, keep the interaction in CSS.** Pre-render each real object as transparent PNG layers and composite
  them around the live CSS 3D pieces. Light that shouldn't spin goes on a separate layer with `mix-blend-mode: screen`.
- **Open a client's GLBs before trusting them.** A "model" can be a flat cylinder.
- **Write the projected geometry out** as JSON in 0 to 1 image coords, place CSS pieces from those numbers, and check with
  `getBoundingClientRect`, not by eye.
- **A multiply texture gets its light divided out first.** Divide by a 60px blur, add back a gentle gradient, and land the
  mean near 242, or every cover goes muddy.
- **Never put `filter` on a child of a `preserve-3d` stack.** WebKit paints the stack in DOM order. Shade through a CSS
  variable in a pseudo-element instead.
- **Check WebKit as well as Chromium**, with headless Playwright and a wait, since a preview pane's screenshots can lag
  transitions.
