---
name: RHIZON
description: Native root research with orbital entry and liquid-glass depth.
colors:
  primary: "#79E8C3"
  on-primary: "#09271F"
  secondary: "#FFAA8E"
  background: "#081520"
  auth-background: "#070C12"
  surface: "#132632"
  foreground: "#F0F6F6"
  muted: "#B2C3CA"
  outline: "#46616F"
  field-fill: "rgba(20,33,43,0.667)"
  field-outline: "#304451"
  glass-start: "rgba(35,59,72,0.667)"
  glass-end: "rgba(17,35,44,0.710)"
  glass-outline: "rgba(255,255,255,0.188)"
  observation-accent: "#B3BEFC"
  plant-accent: "#E0D3A5"
  error: "#FFB4AB"
typography:
  auth-headline:
    fontFamily: "Manrope"
    fontSize: "35sp"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.8sp"
  dashboard-headline:
    fontFamily: "Manrope"
    fontSize: "32sp"
    fontWeight: 700
    letterSpacing: "-0.7sp"
  metric:
    fontFamily: "Manrope"
    fontSize: "30sp"
    fontWeight: 700
  panel-title:
    fontFamily: "Manrope"
    fontSize: "17sp"
    fontWeight: 700
  label:
    fontFamily: "Manrope"
    fontSize: "12sp"
  wordmark:
    fontFamily: "Manrope"
    fontSize: "21sp"
    fontWeight: 800
    letterSpacing: "2.2sp"
rounded:
  field: "14dp"
  panel: "24dp"
  material-card: "16dp"
  status: "30dp"
spacing:
  compact: "8dp"
  small: "12dp"
  regular: "16dp"
  inset: "20dp"
  panel: "24dp"
  section: "28dp"
  bottom: "32dp"
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    rounded: "{rounded.field}"
  button-outline:
    textColor: "{colors.foreground}"
    rounded: "{rounded.field}"
  glass-panel:
    rounded: "{rounded.panel}"
    padding: "{spacing.panel}"
  field:
    backgroundColor: "{colors.field-fill}"
    rounded: "{rounded.field}"
    padding: "20dp 18dp"
  status-pill:
    textColor: "{colors.primary}"
    rounded: "{rounded.status}"
    padding: "8dp 12dp"
---

# Design System: RHIZON

## Overview

**Creative North Star: "Orbital research observatory"**

RHIZON pairs dark centered orbital authentication with a liquid-glass research dashboard, following the user's supplied references. Mint actions, coral selections and Manrope typography connect the surfaces. This is a native Flutter/Material adaptation of the React references.

Translucent blue-navy panels sit over the supplied abstract blue-wave decoration. Camera images and measurements remain evidence with explicit missing-data states. Russian and English share the same hierarchy. The leaf mark is provisional; no final standalone logo was supplied. Asset sources and the Manrope license are recorded in `mobile/assets/PROVENANCE.md`.

**Key Characteristics:**

- Centered, scrollable orbital entry.
- Blurred blue-navy glass over decorative waves.
- Mint actions and coral analytical selections.
- Native controls and truthful empty states.

## Colors

The frontmatter is normative for extracted values.

### Primary

**Observatory mint** (`primary`) marks actions, selected navigation, device cues and moisture lines; **deep mint ink** (`on-primary`) sits on mint fills. 

### Secondary

**Warm coral** (`secondary`) marks analysis selections, temperature lines and assistant accents. 

### Tertiary

**Observation lavender** and **plant sand** have narrow dashboard-icon roles.

### Neutral

**Midnight navy** and **orbital black-blue** supply base backgrounds. **Deep blue surface**, **frosted blue** gradient endpoints and **glass edge** structure containers. **Cold paper** supports principal text; **mist blue** supports metadata and unavailable states. Slate outlines and dark field fill preserve input contrast. Soft error text remains distinct from normal status. Unlisted semantic roles inherit Material defaults.

**The Evidence Rule.** Decoration must never stand in for a received camera frame, a measured value or a successful device acknowledgement.

## Typography

Manrope is bundled and declared application-wide, with platform fallback for missing glyphs. Other sizes inherit Material roles unless explicitly overridden. Authentication headlines reduce to 31sp below 600dp; dashboard headlines use 28sp below viewport width 1000dp. Metric units use muted 14sp text. Status labels use 12sp with weight 600. Panel titles also have local 18–21sp variations. Supporting prose uses observed line heights of 1.6–1.8.

The wordmark is omitted from the compact authentication header rather than squeezed. Preserve text scaling; do not invent a complete fixed type scale or claim tabular numerals are enabled.

## Layout

Authentication has a safe-area header, centered scrollable form (maximum width 410dp), horizontal form insets (24dp) and footer. Below 600dp the header uses a compact leaf and 20dp horizontal padding; larger layouts use 40dp. Keyboard insets shrink the form viewport; controls remain reachable through scrolling.

Workspace content scrolls inside a centered maximum width (1320dp), with insets (20dp horizontally, 8dp above, 32dp below). Five destinations remain Home, Measurements, Scan, AI Lab and Profile; use Russian `Скан`. Below 720dp use bottom navigation; at 720dp and above use a labeled rail.

Dashboard layout responds separately to available content width. Below 760dp, device/camera and trend/assistant panels stack and metrics form two columns. At 760dp and above, panel pairs share rows (5:6 and 7:4), with four metric columns. Panel gaps are 20dp; metric gaps are 16dp. Device/camera panels start at 315dp minimum height; assistant at 345dp. BLE discovery content caps at 720dp.

Image detail uses contain-fit 4:3 and interactive zoom; dashboard thumbnails use shorter cover-fit previews. Scanner waiting content grows from 240dp minimum height. Calibration helper text wraps outside the field; enlarged navigation labels may wrap.

Reviewed widget renders: `mobile/test/goldens/signin.png`, `signup.png`, `desktop.png`, `phone.png`, `scanner-large-text.png`, `signup-mobile-keyboard.png`. Calibration wrapping, acknowledged STOP copy and narrow registration keyboard-inset behavior were resolved at widget-render scope. Project validation reports 10 Flutter and 11 backend tests passing, firmware compilation with ESP32 core 4.0.0, and an actual Groq response through the local browser. These do not establish physical BLE, camera transfer, native keyboard or installed Android behavior. The native app was not installed on hardware for this review.

## Elevation & Depth

Glass panels clip their translucent diagonal gradient and fine white edge around backdrop blur (sigmaX/sigmaY 14). They have no drop shadow. Material cards retain zero elevation and outer margin. Wave decoration uses cover-fit cropping under a dark three-stop veil and is excluded from semantics. Depth comes from blur and tonal layering.

Authentication has eight vector rings, faint strokes, short mint-to-blue arcs and radial glow behind content. A continuous controller cycle lasts 48 seconds. `MediaQuery.disableAnimationsOf` stops it. These orbits are atmosphere, never progress. No global custom hover curve or interaction duration is established.

## Shapes

Glass panels use broad rounded corners; fields and primary/outlined buttons share a tighter control radius. Ordinary Material cards, image clips and chat bubbles retain the smaller card shape. Status pills have softened ends and a fine tinted edge. The leaf tile is a compact rounded square. Keep panel clipping, blur and borders aligned. Other controls retain native Material shapes and feedback.

## Components

- **Actions:** mint filled primary actions and pale outlined secondary actions. Filled minimum size is 48×52dp; outlined minimum size is 48×50dp. Disable pending work and retain Material hover, focus, pressed and disabled feedback.
- **Glass panels:** shared `GlassPanel`, normally with the panel inset; metrics use 20dp padding. Maintain text contrast over the decorative image.
- **Fields:** filled labeled Material inputs, mint focus outline (1.4dp), optional leading icons and separate password-visibility control. Authentication has inline success/error copy and explicitly named Demo Mode.
- **Navigation:** five icon/label destinations with mint indicators and translucent blue backgrounds. Preserve semantics and the inclusive rail threshold.
- **Status pills:** icon plus text, tinted fill (10% opacity) and edge (25% opacity); muted offline, mint connected. Color alone never supplies state.
- **Device connection:** the ring summarizes offline, connected and active states; it is not percent progress. Active follows a received acknowledgement. BLE copy distinguishes first-response waiting, acknowledged start, stopped and failed commands. START/STOP and raw-moisture calibration stay explicit. Camera images use Wi-Fi when ESP32-CAM is ready.
- **Camera and trends:** waiting copy before an image exists, em dashes with `No data` for missing readings, actual counts, and empty charts before sufficient measurements.
- **Assistant:** coral entry card links to Groq-backed AI Lab. Users control measurement-context sharing. Chat bubbles retain local legacy fills (`#183C2E` user, `#111A16` assistant); these carryovers do not define the new palette.
- **Identity:** outlined provisional leaf in a mint-tinted tile. Native launch resources also retain an authored provisional leaf, with running-device appearance unverified. Replace with a confirmed brand asset when supplied.

## Do's and Don'ts

### Do:

- **Do** preserve orbital entry and the blue-navy glass workspace in Flutter.
- **Do** use mint actions and coral analytical selections and assistant accents.
- **Do** preserve 600dp compact-auth, 720dp navigation and 760dp content thresholds.
- **Do** support Russian and English with scrolling, wrapping and text scaling.
- **Do** label missing data, demo state, device acknowledgement and external-AI context sharing.
- **Do** stop orbits when the platform disables animations.

### Don't:

- **Don't** use decorative waves as root or camera evidence.
- **Don't** infer successful START/STOP from sending a command.
- **Don't** fabricate readings, history, geometry, accuracy or diagnoses.
- **Don't** present the provisional leaf as a supplied final logo.
- **Don't** treat widget renders or browser assistant responses as installed-native or physical-hardware validation.

