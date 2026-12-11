---
name: RHIZON Native Wi-Fi
description: A native Android extension of the RHIZON research workspace.
colors:
  primary: "#79E8C3"
  on-primary: "#09271F"
  selection-container: "#24483D"
  secondary: "#FFAA8E"
  background: "#081520"
  background-end: "#0D202B"
  surface: "#132632"
  instrument-panel: "rgba(19,38,50,0.92)"
  photo-background: "#0A1821"
  foreground: "#F0F6F6"
  muted: "#B2C3CA"
  outline: "#46616F"
  error: "#FFB4AB"
  notice-error-background: "#382A28"
  notice-error-text: "#FFC6B5"
typography:
  headline-large:
    fontFamily: "Manrope"
    fontSize: "30sp"
    fontWeight: 700
    lineHeight: "38sp"
  headline-small:
    fontFamily: "Manrope"
    fontSize: "24sp"
    fontWeight: 700
    lineHeight: "32sp"
  title-large:
    fontFamily: "Manrope"
    fontSize: "21sp"
    fontWeight: 700
    lineHeight: "29sp"
  title-medium:
    fontFamily: "Manrope"
    fontSize: "16sp"
    fontWeight: 700
    lineHeight: "24sp"
  body-large:
    fontFamily: "Manrope"
    fontSize: "16sp"
    lineHeight: "25sp"
  body-medium:
    fontFamily: "Manrope"
    fontSize: "14sp"
    lineHeight: "22sp"
  label-large:
    fontFamily: "Manrope"
    fontSize: "14sp"
    fontWeight: 700
    lineHeight: "20sp"
rounded:
  notice: "12dp"
  action: "14dp"
  history-card: "16dp"
  photo: "18dp"
  panel: "20dp"
spacing:
  compact: "8dp"
  small: "10dp"
  regular: "12dp"
  panel-gap: "14dp"
  list-gap: "16dp"
  inset: "20dp"
  large: "24dp"
  page-bottom: "28dp"
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label-large}"
    rounded: "{rounded.action}"
    height: "54dp minimum"
    width: "fill available width"
  instrument-panel:
    backgroundColor: "{colors.instrument-panel}"
    rounded: "{rounded.panel}"
    padding: "{spacing.inset}"
  photo:
    backgroundColor: "{colors.photo-background}"
    rounded: "{rounded.photo}"
  notice:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.muted}"
    rounded: "{rounded.notice}"
    padding: "14dp"
  notice-error:
    backgroundColor: "{colors.notice-error-background}"
    textColor: "{colors.notice-error-text}"
    rounded: "{rounded.notice}"
    padding: "14dp"
  history-card:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.history-card}"
    padding: "16dp"
---

# Design System: RHIZON Native Wi-Fi

## Overview

**Creative North Star: "Orbital research observatory"**

This Kotlin/Jetpack Compose application extends RHIZON's existing navy, mint, coral and Manrope identity. Its native expression is a restrained research workspace: tonal panels, clear device states and actual photographs. The inherited North Star names the established brand; orbital authentication and the decorative wave asset belong to the legacy Flutter surface and are not implemented here.

Native Material 3 controls govern interaction. Evidence remains explicit: empty photographs, unavailable readings and disconnected providers receive readable text instead of simulated results. The current interface combines Russian labels with an English welcome heading; full localization is not yet established by this implementation.

**Key Characteristics:**

- Navy tonal workspace with mint identity and actions.
- Coral attention cues and native selection feedback.
- Scrollable research records with explicit missing-data states.
- Four compact destinations, seven-section drawer and expanded rail.

## Colors

The frontmatter records the explicit source values; unspecified Material roles retain Compose defaults.

### Primary

**Observatory mint** identifies the wordmark, actions, connected states and selected icons. **Deep mint ink** supplies text on primary fills. **Deep mint selection** is assigned to both primary and secondary containers, with mint container content.

### Secondary

**Warm coral** supplies secondary color, inactive/disconnected attention cues and selected navigation labels through Material defaults. It is not a universal error or success color. Error roles and error notices have separate pale warm text and dark brown surfaces.

### Neutral

**Midnight navy** anchors the app bar, drawer and navigation. A subtle vertical navy gradient supports content. **Deep blue surface** and its translucent panel variant separate instrument groups. **Cold paper** carries primary text; **mist blue** carries supporting copy and labels. The darker photo surface makes both images and truthful empty states legible. **Slate outline** is the explicit theme outline; other outline roles remain Material defaults.

**The Evidence Rule.** Decoration must never stand in for a received camera frame, a measured value or a successful device acknowledgement.

## Typography

Manrope is bundled in `app/src/main/res/font/manrope.ttf`, copied unchanged from `../mobile/assets/Manrope.ttf`. Its SIL Open Font License 1.1 is included in `app/src/main/assets/Manrope-OFL.txt`, copied from the original mobile assets. Resource XML selects variable-font weights 400 and 700. The seven explicit theme roles are normative in the frontmatter; other Material typography roles retain their defaults, so Manrope is not asserted for every label.

Large page headings use `headline-large`; unavailable-provider headings use `headline-small`; device headings use `title-large`; panel headings use `title-medium`. Explanatory text uses body roles, and primary actions use `label-large`. Preserve Android font scaling and wrapping rather than forcing fixed text heights. There is no custom condensed, monospace or tabular-number role.

## Layout

The scaffold respects system insets. At window widths below 600dp, the bottom bar contains Home, History, Camera and Devices. The drawer exposes all seven sections: Home, Measurements, Camera, AI Analysis, AI Assistant, Devices and Settings. At 600dp and above a labeled seven-destination rail replaces the bottom bar; the drawer remains available. The top bar provides menu/back and a device-connection action. Android Back closes record detail before returning from a section to Home.

Standard pages stay single-column and center within a maximum width of 760dp. They scroll with IME padding, horizontal insets of 20dp, top inset of 12dp and bottom inset of 28dp. Page sections are separated by 20dp; heading/subtitle by 8dp. Instrument panels use 20dp padding and 14dp internal gaps. Status rows divide label and value into equal flexible columns with a 12dp gap and top alignment, allowing text to wrap.

History uses a full-width lazy list with horizontal 20dp insets, 12dp top and 24dp bottom content padding and 16dp row gaps; it does not inherit the standard page width cap. Photographs use fit scaling at aspect ratio 1.4 on standard pages, while history thumbnails use a 150dp height. Empty-photo panels have a minimum height of 184dp and 24dp padding.

The app uses a fixed dark theme. `MainActivity.kt` explicitly requests transparent dark system bars with light icons through `SystemBarStyle.dark`; scaffold insets keep content clear. The final rebuilt APK was installed and standard-phone UiAutomation captures were replaced after passing instrumentation, confirming the light system icons under the OS light appearance.

Installed Android 15/API 35 UiAutomation captures were inspected at `../.impeccable/review/native/phone-home.png`, `phone-devices.png`, `phone-large-text-home.png` and `tablet-home.png`. Reported validation includes 20 JVM tests and final instrumentation reruns through all seven destinations in standard-phone, narrow 130% text and tablet configurations. All 21 captures were replaced from the final APK after the OS launch transition; light system icons are verified. The final APK also reapplies light-icon flags on window focus. The reviewer marked both scored fixes resolved and returned ship within that fix scope. These checks establish emulator behavior; physical two-board operation remains pending.

## Elevation & Depth

Depth comes from the navy gradient and flat tonal surfaces. Instrument panels have a translucent fill but no backdrop blur, decorative wave imagery or custom shadow. Shared surfaces do not request tonal or shadow elevation; native drawers, dialogs, fields and interaction feedback retain Material defaults. There is no perpetual decorative animation. Progress indicators appear only while actual work is busy; no custom global motion duration or easing is established.

## Shapes

Soft rounded rectangles group instrument panels, photographs, notices and history rows. Primary actions share the explicit control shape. Standard outlined/text buttons, fields, navigation indicators and dialogs retain Material 3 shapes; do not assign them the primary action radius by assumption. Keep actual images within the photo surface and preserve fit scaling.

## Components

- **Primary actions:** full-width Material buttons with a minimum height of 54dp, a 20dp icon and 10dp icon/text gap. Busy, connectivity and validation conditions disable relevant operations. Material supplies focus, pressed, ripple and disabled states.
- **Secondary actions:** outlined and text buttons retain native Material shape, sizing and feedback. They provide history, preview, permissions and other secondary routes.
- **Instrument panels:** flat translucent surfaces group related device status or readings. Status is always named in text: mint for true, coral for false, paper for unknown. In Home, DevKit's colored boolean combines connection and activity; the adjacent text preserves the specific state.
- **Fields:** native outlined Material fields provide visible labels, validation error state and IME behavior. IP and date fields are single-line; research notes use at least three lines. Helpers and scientific limits wrap as separate text.
- **Navigation:** native outlined vector icons plus labels; compact history label is `История`. The rail and drawer expose all seven destinations, including the two explicitly unavailable AI sections. Preserve Material selection and accessibility feedback.
- **Photographs:** real JPEG/file content with accessible descriptions, fit scaling and an explicit camera-icon empty state. A failed photograph preserves the sensor record and offers retry; later photo acquisition is labeled separately from sensor time.
- **Notices and records:** notices use neutral or warm error surfaces; history cards open details and include real timestamps, selection checkbox and named photo state. Comparison requires two records. Deletion uses a native confirmation dialog.

## Do's and Don'ts

### Do:

- **Do** extend the established navy, mint, coral and Manrope identity with native Material controls.
- **Do** preserve the 600dp rail threshold, scrolling, safe areas, Android Back and font scaling.
- **Do** name missing images, unavailable readings, device state and unavailable AI providers in text.
- **Do** preserve photographs and sensor readings as evidence with separate acquisition times.

### Don't:

- **Don't** import the legacy five-destination Flutter shell or orbital authentication into this native shell by assumption.
- **Don't** fabricate root imagery, measurements, diagnoses, model accuracy or hidden-root geometry.
- **Don't** infer physical board operation from emulator screenshots or protocol fixtures.
- **Don't** turn earlier black status-bar icons into a dark-theme design rule.
