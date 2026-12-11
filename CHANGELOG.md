# Changelog

## 2.6.0

- subscribe to target changes only when needed (#47)
- add the Aldrachi Reaver quaternary bar (#49)
- track Vengeance Soul Fragments in combat (#50)
- make the Vengeance Soul Fragment preview color configurable (#52)
- show zero stacks on empty aura bars (#53)
- track Shield of the Righteous with the native aura timer (#54)
- simplify the Shield of the Righteous display (#55)

## 2.5.1

- update Retail interface versions (#43)
- show three significant digits on the stagger bar (#45)

## 2.5.0

- Add a Brewmaster Stagger overflow layer above 100% of maximum health, with three configurable color bands up to 1000%. The Stagger bar shows abbreviated amounts and a whole-number percentage whenever the bar is visible.

## 2.4.3

- Clarify in the README that the addon supports World of Warcraft Retail.

## 2.4.2

- Add the 2026 mandingavudu copyright notice to the MIT license alongside Sensei’s original notice.

## 2.4.1

- Sync the CurseForge project description from the README on tagged releases and manual workflow runs.

## 2.4.0

- Add an optional tertiary Roll the Bones bar for Outlaw Rogues. It tracks four distinct buff IDs as ranks 1–4, with configurable dividers and a red (`#E60000`) default color. Combat tracking works without Cooldown Manager.
- Move the Trickster Coup de Grace (Escalating Blade) bar to the quaternary slot for Outlaw and Subtlety Rogues.
- Add a gold glow to Roll the Bones at ranks 3 and 4 while Keep It Rolling is ready to cast. The glow is enabled by default and has its own toggle and color settings.
- Show Voidfall as `1/3`, `2/3`, or `3/3` regardless of the selected text format or precision.
- Clarify Cooldown Manager tracking, width, and anchoring options in the README. Document resource text exceptions, including Stagger's cached percentage.

## 2.3.0
- Add a tertiary bar to track Trickster Rogue's `Escalating Blade` stacks (which trigger `Coup de Grace` at 4 stacks).

## 2.2.0

- Add an optional Voidfall quaternary bar for Annihilator Devourer and Vengeance Demon Hunters, with tertiary-style settings, integer stacks capped at 3, and no CDM requirement. The ready aura retains 3 stacks and shows a glow. Include regular dividers at 1/3 and 2/3, an optional Devourer-only Void Ray threshold at 2/3, and configurable bar, threshold, and ready-glow colors under Annihilator. Disabling the bar hides it from gameplay and Edit Mode.
- Keep color swatches usable when their resource or glow is toggled off.
- Make all tertiary bars optional through toggles beside their existing color settings, enabled by default. Disabled bars are hidden during gameplay and in Edit Mode while retaining their settings.
- Document existing text setting overrides and resource-specific formatting rules in a dedicated README section.
- Improve README clarity and conciseness, clarify buff-tracking methods, and fix the CDM section heading.

## 2.1.0

- Add a toggle for the Sanguine Ground glow, enabled by default; disabling hides the outline and disables its color picker while preserving the chosen color.
- Add a toggle for the Consecration glow, enabled by default; disabling hides the outline and disables its color picker while preserving the chosen color.
- Add a toggle for the Festering Scythe glow, enabled by default; disabling hides the outline and disables its color picker while preserving the chosen color.

## 2.0.0

- Revamp settings: order colors by General Colors (Health first, followed by resources shared across classes), then one section per class. Class sections list shared settings first, followed by specialization order and primary, secondary, then tertiary resources. Spec-specific entries start with the localized specialization name; outline colors are labeled Glow. Move color controls right to prevent label overlap, preserving saved colors.

## 1.7.0

- Replace the flashing low-stack Bone Shield warning with a steady outline shown only when Sanguine Ground is selected and the Death and Decay player buff is active, both in and out of combat. Default to red (`#FF0000`, RGB `1.000, 0.000, 0.000`), preserving custom color overrides. Combat tracking requires the Death and Decay buff in a visible Cooldown Manager Buff Icon or Buff Bar viewer.

## 1.6.0

- Add independent color and opacity settings for the Moment of Craving, Bone Shield, Consecration, and Festering Scythe tertiary-bar outlines, preserving existing defaults and supporting default resets and power-color exports.

## 1.5.0

- Add an Unholy Death Knight Lesser Ghoul tertiary bar with an 8-stack scale, configurable dividers, standard text formatting, and default color `#1e65a1` (`0.118, 0.396, 0.631`).
- Add a steady white outline while the 25-second Festering Scythe buff is active. Combat tracking requires the buff in a visible Cooldown Manager Buff Icon or Buff Bar viewer.

## 1.4.0

- Set the Devourer Demon Hunter secondary bar maximum to 40 during Void Metamorphosis. Outside Metamorphosis, retain 50, or 35 with Soul Glutton.
- Add a white divider at 30/40 during Void Metamorphosis, supporting vertical and reversed bars.

## 1.3.2

- Update README to better reflect that this addon is a fork of [SenseiClassResourceBar](https://github.com/Snsei987/SenseiClassResourceBar) and its differences.

## 1.3.1

- Add a steady gold outline to the Shield of the Righteous bar while the defensive Consecration buff is active, in and out of combat. Combat tracking requires the defensive buff in a visible Cooldown Manager Buff Icon or Buff Bar viewer; the ground-effect/totem entry does not count.

## 1.3.0

- Add a purple (`#6936af`) Protection Paladin Shield of the Righteous duration bar with a fixed 13.5-second scale, dividers at 4.5 and 9 seconds, and standard text formatting. Render duration text through the shared resource tags and formatted-text API.
- Use Blizzard Cooldown Manager aura references for SotR combat tracking while retaining the fixed 13.5-second scale; tracked buff setup is required. Match SotR cast/buff entries and read remaining seconds from its visible Tracked Bar without re-querying restricted auras or constructing timers from secret fields.

## 1.2.0

- Enable the precision dropdown for all tertiary resources when resource text is shown. Ebon Might duration text honors the selected precision; Bone Shield and soul stack counts remain integers.

## 1.1.2

- Color the Bone Shield divider after stack 5 using the default Blood rune red.
- Add a combat-only flashing gold Bone Shield warning below 5 stacks or with no aura, using Cooldown Manager tracking and an engine-evaluated stack curve.

## 1.1.1

- Rename the shared ground-soul and Bone Shield rendering helper to `AuraStackBar`.

## 1.1.0

- Add a white Blood Death Knight Bone Shield tertiary bar with stack dividers and a maximum of 10, or 12 with Improved Bone Shield.

## 1.0.0

- Add a Devourer Demon Hunter tertiary bar for ground Soul Fragments, using Blizzard aura bindings with a 10-soul scale. Absorbed souls remain on the secondary bar.
- Use a continuous fill with a white 4/10 threshold marker, with independent positioning, styling, visibility, and ground-soul color, plus standard text formats and precision. Show no text when no aura is present; resource text has no background and renders above the threshold marker.
- Replace the threshold marker with a steady white outline with a 1 px margin during Moment of Craving, using spell-overlay signals during combat (verified in game).
- Defer appearance changes while aura restrictions are active; display counts above 10 while capping the fill at 10.

## 0.1.0

- Accept legacy `SenseiClassResourceBarDB` settings when no valid `MandingaSenseiClassResourceBarDB` exists. Prefer the new database when both exist and save only the new name.
- Document SavedVariables file migration between the original addon and this fork.

## 0.0.1

- Rename the package folder to `MandingaSenseiClassResourceBar` and update texture paths.
- Update addon titles, TOC, XML, and Lua filenames, and icon metadata to match the package name, retaining `SenseiClassResourceBarDB` as the saved-variable name.
- Configure automatic GitHub Releases and CurseForge uploads to project `1770529` on `v*` tags, using `CF_API_TOKEN`. Preserve library packaging and the tag-fetch workaround; remove the original CurseForge and Wago publishing targets.
