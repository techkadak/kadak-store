# Kadak Store — Figma Master Design v6.0

Figma file: Kadak Store Motion v5.9
https://www.figma.com/design/sEwZv8emLHP0Xw7uCNLU9S
Page: **Kadak Master v6.0** (editable frames, screenshot nahi)

## Kya bana hai

- 3 phone designs: Light, Dark, Liquid Glass — header (KADAK STORE by
  TECH KADAK), Discover Something New hero, search, 4 shortcuts,
  Today's Kadak Pick (crown), Trending card, floating bottom nav
  (Home/Discover/Categories/My Apps/Settings).
- Design system frame: color tokens, type scale, 8pt spacing, radius.
- Play Store-style 5 install states: Not Installed, Downloading,
  Complete, Installed (OPEN | UNINSTALL), Uninstalled.
- Screen frames: Search, Categories, Collections, My Apps, App Details.
- Motion + developer handoff frame: timings, PackageManager spec,
  responsive widths 360/375/390/412, prototype flow.
- Brand rule: typography + abstract geometry only. No Rauba Bhai,
  no wolf, no mascot, no character banners.

## Honest limits

- Figma plan variable modes ko 1 mode tak limit karta hai, isliye
  "Kadak Master Tokens" collection single-mode hai; teeno theme ke
  token values design frame + Flutter tokens mein hain.
- Figma prototype interactions simulated hain; asal install detection
  Android PackageManager se app mein hai (v5.9 se).

## Flutter implementation (v6.0.0)

- 3 signature complete-UI themes: `kadak-light`, `kadak-dark`,
  `kadak-liquid-glass` — gallery mein sabse pehle, kul 36 themes.
- Home mascot-free: abstract gradient K art, header K monogram,
  Rauba carousel code hataya (assets delete nahi hue).
- Naye home sections asal catalog se: Open Source Apps, Recommended
  Games, Useful Tools, Explore Collections.
