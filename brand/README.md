# Quest Fit brand

Dark night-city look: near-black ground, faint grid, Chakra Petch display type, Inter body.
Each skin has two neons: **lead** (actions, progress) and **system** (tabs, chips, selection).
Skins live in `index.html` (search `QUEST FIT SKINS`); users pick one in Settings > Look.

| Skin | Ground | Lead | System |
|---|---|---|---|
| Acid Volt (default) | `#08090c` | `#c6ff3d` | `#a57bff` |
| Synth Ember | `#0b0810` | `#ff7a1a` | `#c084fc` |
| Ion Teal | `#050d0f` | `#19f5c1` | `#ffb627` |
| Original Neon | `#07090f` | `#ff2a6d` | `#29e7ff` |

Exploration board: https://claude.ai/artifact/DDCiGJFc1PE1hUk66RJCvj

App icon source: `brand/icon.svg`, the "title card" mark: QF in Michroma-style letters with a lightning bolt behind and a slanted underline (Acid Volt colors). The letters are paths, so it needs no font. Re-render the PNGs in `icons/` at 512, 192 and 180 px after editing it (headless Chrome works).

Wordmark: "QUEST FIT" in Michroma, with FIT in the lead color (welcome screen).

Exercise demos: a faceless, bald, line-art athlete built from a simple 3D skeleton (`FIG` in `index.html`). Each move's 2D poses become 3D joints, the body is drawn as neon outlines in the lead color, and hands and feet leave light trails in the system color. Each move gets a fixed camera angle (`yaw`, default 35° for side views and 25° for front views; override with `yaw:` on the move).
