## 6.1.0 — Cinematic Launch + Social Popup Sequence

- App khulte hi 3 second ka cinematic splash: kaala background, laal +
  neon-lime glow, particles, logo reveal, Rauba Bhai entry, ghoomta
  energy ring, metallic KADAK STORE title sweep, loading particles,
  phir smooth fade-out.
- Splash ke baad teen social cards ek-ek karke 3D flip se: pehle
  Instagram, phir YouTube, phir Telegram — Rohit ki bheji asal card
  photo hi hai, design nahi badla. Button dabane par asal profile/
  channel khulta hai, wapas aane par agla card. X ya Maybe Later se
  card skip. Ek session mein ek hi baar, fresh launch par dobara.
- Baaki sab waisa hi: themes, navigation, auth, download manager,
  update popup — kuch nahi toota.

## 6.0.0 — Figma Master Design

- Figma file Kadak Store Motion v5.9 mein naya page Kadak Master v6.0:
  Light / Dark / Liquid Glass phone designs, design system, 5 install
  states, Search/Categories/Collections/My Apps/App Details screens,
  motion + developer handoff. Koi mascot/character nahi.
- App mein 3 naye signature complete-UI themes: Kadak Light, Kadak Dark,
  Kadak Liquid Glass (kul 36 themes, 27 complete-UI), gallery mein sabse
  pehle.
- Home mascot-free: abstract gradient hero, header avatar ki jagah K
  monogram, Trending/Today's App artwork ki jagah abstract geometry.
  Rauba banner carousel code home se hataya (assets delete nahi hue).
- Home mein naye asal sections: Open Source Apps, Recommended Games,
  Useful Tools, Explore Collections — sab asal catalog se, fake data nahi.

## 5.9.0 — Playful Refresh, Motion, Install System

- Figma motion spec: elastic pull-to-refresh, staggered card entrance.
- Play Store style install system: PackageManager asal installed check, Open/Uninstall, uninstall ke baad Install, resume refresh.
- Home se Rauba Bhai banners section hataya (assets safe).

## 5.8.0 — 6 Photo Themes

- Rohit ki 6 reference photos jaise naye complete-UI themes: PicaVerse
  (neela-gulabi glossy avatar), VidDown Yellow (peela-kaala hard shadow),
  Neon Buttons (kaale par cyan-violet-pink glow), Focus Glass (aurora
  frosted sheesha), Zenith (safed-violet saaf dashboard), Neo-Brutal
  Collections (cream, kaali border, folder tab).
- Har theme mein poora home badalta hai — background effect, card shape,
  nav style, radius, shadow/glow, typography aur animation sab alag;
  sirf rang nahi. Kul 33 themes (24 complete-UI).
- Purana peela neo-brutal theme ab 'Neo-Brutal Yellow' naam se hai
  (saved theme waisa hi rahega).

## 5.7.0 — Download Network Auto-Retry Fix

- LibrePods jaisi download net atke par fail ho jaati thi: ab connection
  error/timeout/stall (45s khamoshi)/adhoora download par app khud 3 baar
  partial file se resume karke dobara try karta hai.
- Download request par Kadak Store User-Agent, 20s connect timeout,
  redirect limit 8; fail ho toh wajah (HTTP code / error type) screen par.
- Catalog ka sha256 ab download validation mein use hota hai.
- 0 bytes par "Size nahi diya" ki jagah "0 MB" dikhta hai.

## 5.6.0 — Homepage Exact Order Restructure

- Home sections exact order: Header, Welcome Hero (Hi Rohit / Discover Something New + 4 shortcuts), Today's Featured App, Rauba Bhai carousel (har slide headline/subtitle), Search, Categories (Apps/Games/Tools/More, asal counts), Latest Updates ticker, Trending Apps (ranked cards), New & Updated Apps, Recently Added.
- Har section par headline + subtitle; bottom nav Today/Apps/Games/Search/My Apps.
- 360/375/390/414/430 widths par overflow test.

## 5.5.0 — Premium Neon Home Redesign

- Home reference style: Kadak Store header (Store neon), Hi Rohit
  greeting + Rauba Bhai artwork, Today's Picks / Trending /
  Collections / All Categories quick tiles.
- TODAY'S APP banner asal catalog app ke saath — naam, version,
  tagline aur Get App button jo asal download shuru karta hai.
- Search pill, Apps / Games / Tools / More category cards asal
  counts ke saath (Wallpapers section nahi hai), Latest Update
  ticker asal app naam/version ke saath.
- New & Updated Apps premium dark-glass neon cards: asal icon,
  naam, version chip, description, Download button, pehle card par
  crown. Fake rating/downloads nahi, har button asal kaam karta hai.

## 5.4.0 — Update Download Corrupt File Fix

- Asal wajah fix: har version ki download file ab alag naam par jaati
  hai. Pehle purani version ki file par naye update ka hissa jud jaata
  tha, isliye 100% par download fail aur "package appears to be
  invalid" aata tha.
- Download Complete tabhi hoga jab exact size, SHA-256 checksum
  (GitHub release se), ZIP/APK structure aur Android package check
  sab pass hon. Galat file khud delete hokar ek baar saaf download
  dobara shuru hoga; phir bhi fail ho toh asal wajah screen par.
- Resume sirf sahi Content-Range par; 416/range mismatch par purani
  file saaf karke fresh download. Retry galat file ko kabhi reuse
  nahi karega.

## 5.3.0 — Today Home + Rauba Bhai Banner Carousel

- Home reference style: Kadak Store / Today heading, header ke neeche
  Rohit ke 5 Rauba Bhai banners ka hero carousel (upload order,
  artwork unchanged, mascot crop nahi), 5 second auto-slide, swipe
  par pause, tappable indicators.
- New & Updated Apps Get cards asal catalog se, Productivity
  Boosters collection banner asal count ke saath, Browse by
  Categories rang-birange tiles — har tile asal list kholta hai.
- Bottom nav reference jaisa: Today / Apps / Games / Search /
  My Apps; Settings avatar se khulta hai.
- App Details reference se aur match: tagline + platform/open-source
  chips, Details/Screenshots/Reviews/Related tabs (asal section par
  scroll), What's New card sirf asal release notes par, download
  button ke saath official-source menu. Fake rating/downloads nahi.

## 5.2.0 — Download Experience + Wallpaper Section Removed

- Wallpaper section poora hataya: home section, route, settings entry
  aur gallery screen code gayab; assets pubspec se bahar.
- Download experience reference jaisa: animated glass panel, asal
  progress/speed/ETA, Pause/Resume/Cancel, Download Complete popup
  (Install Now / Open File / Share), permission dialog, installer
  status states (ready/waiting/failed), My Apps mein wahi panel sync.
  Fake progress/data kabhi nahi, saare theme tokens se rang.

## 5.1.0 — Dark Popup + Play Store Details + Installer Fix

- Follow & Like popup hamesha dark premium (#080D09/#111A12, neon lime),
  cream theme par bhi saara text readable; 3D flip + 6 variants barkarar.
- App Details Play Store style: share/menu, asal stats, download panel
  saare states, screenshots fullscreen zoom (asal hi), About Read More,
  features metadata se, reviews asal nahi toh empty, developer/similar
  asal catalog se, bottom action bar, PC par APK button nahi.
- Installer asal fix: Android 11+ package-visibility queries, APK
  validity check, cache mein staged copy, URI grant har installer ko,
  ACTION_VIEW + ACTION_INSTALL_PACKAGE dono, wajah ke saath error.
  Download par PK magic check — HTML file completed nahi banti.

## 5.0.0 — Install Fix + Source Pack Merge

- 🔧 Install ek click par khulega — asal wajah mili: download file documents folder mein thi jahan se Android installer ko permission nahi milti thi, isliye 2-3 click par bhi kuch nahi hota tha. Ab file sahi folder mein jaati hai, purani file ho toh cache copy se installer khulta hai, aur ek automatic retry bhi hai
- 💬 Installer phir bhi na khule toh wajah aur agla step screen par dikhega
- 🧹 Kadak Cleaner mein completed downloads saaf karne ka option — asal count/size, confirm ke baad sirf Kadak Store ki APK files hategi
- 📦 Bheji gayi complete source zip audit karke merge ki — baaki features pehle se behtar maujood the, fake sample catalog aur bhari design images nahi li

## 4.9.0 — Social Popup Patch Review

- 🔍 Bheji gayi social popup zip safety-check ki — koi secret/malicious code nahi, lekin code purana duplicate tha aur compile bug bhi tha, isliye poora copy nahi kiya
- ✅ Zip ke achhe hisse existing popup mein jode — sirf https social link khulega, double-tap se link do baar nahi khulega
- ↩️ Back button dabane par popup flip-out animation se band hoga, achanak gayab nahi hoga

## 4.8.0 — Install Button Fix + Update Popup Inline

- 🔧 Install button beech mein dead nahi hoga — APK file gayab ho toh wajah + Dobara Download, permission na ho toh Settings, installer na khule toh feedback; double-tap guard
- ⏸️ Pause→Resume race fix — purani download run nayi run ka button/status nahi bigaadegi; adhoora download completed nahi banta
- 🚀 App khulte hi premium update popup poori detail ke saath — version, size, What's New
- ⬇️ Update popup ke andar hi download — asal progress, pause/cancel, complete hote hi wahi Install button; download section jaana nahi padta

## 4.7.0 — Effects Library, Chalti Headline

- 🎬 1344 motion effect variants — 12 categories (card, button, headline, navigation, hero, popup, download, loading, background, section, icon, badge) × 14 primitives × 8 directions, har ek asal render hota hai
- 📰 Headline chalti rehti hai — home ticker marquee loop, chhoone par rukta hai; headline styles ab 12 (Marquee, Wave Letters, Gradient Shift, Typewriter, Bounce Letters, Glow Pulse, Underline Draw naye)
- 🎴 Card animation styles ab 20 — Slide Up/Down, Zoom, Bounce Drop, Swing, Spiral, Wave, Glitch, Curtain, Heartbeat naye
- 👆 Har button par press scale + glow, navigation icon bounce, hero pill floating, background mein chamakte particles, loading showcase animation
- ⚙️ Settings mein Effect Intensity (Halka/Medium/High/Full Kadak) aur effects count; reduced motion par sab decorative band

# Changelog

## 4.6.0 — Card Animation Styles

- 🎴 10 card animation styles reference videos se — Stack Swipe, Wallet Fan, Scatter Grid, Diagonal Cascade, 3D Flip, Cube Rotate, Neon Trace, Orbit Sparkle, Morph Expand, 3D Tilt
- 👆 Today's Apps swipe-stack carousel — card ghumta, jhukta aur peeche wale dikhte hain
- ✨ Home hero, tiles, trending aur saare app cards par staggered animation; dabane par halka 3D tilt
- ⚙️ Settings → Appearance mein Card Animation select, live preview, choice save rehti hai
- ♿ Reduced motion on ho toh decorative animation band

## 4.5.0 — Reference Home, 6 Nav Styles, Follow Popup

- 🏠 Reference home — Hi Rohit, search pill, New Apps ticker, Today's Highlight hero, 6 tiles, Today's New Apps cards, Trending banner
- 🎨 Naye themes — Neon Lime (default), Retro Pixel, Liquid Glass, Rainbow, Ninja Orange, Pirate Blue, Cursed Purple, Titan Red (original mascot, copyrighted art nahi)
- 🧭 Navigation Bar ke 6 styles — Neon Glass, Liquid Glass, Anime, Pixel Retro, Minimal iOS, Cyberpunk; live preview, turant apply, save rehta hai
- 💌 Follow & Like popup har fresh launch par 3D flip ke saath, 6 theme designs, YouTube/Instagram/Telegram asal link
- 🖥️ Platform filter — All/Android/PC/Games, platform badge, PC par Available on PC + official page, APK button nahi
- 📚 Home sections — Editor Picks, Android Apps, PC Software (asal catalog data hi)

## 4.4.0 — 10 Complete UI Themes + 5-5 Style Options

- 🎨 10 reference-style themes — Pastel Travel, Neo-Brutal Doodle, Teal Glass, Cream Burgundy Shop, Cream Gold Glass, Lime Finance, Neo-Brutal Collections, Lime Cartoon, Lavender Study, Retro Coffee
- 🖼️ Theme gallery carousel + bada live preview, Apply par poora app badalta hai
- ⬇️ 5 downloading animation styles — 3D Cube, Orbit Ring, Liquid Wave, Rocket, Block Stack (asal progress)
- 🧭 5 navigation bar styles — Floating Pill, Full Bar, Glass Dock, Brutal Block, Center Circle
- 🔠 5 headline styles — Bold, Serif, Neon Glow, Outline, Marker
- 💾 Sab choices save rehte hain, restart par wapas

## 4.3.0 — Asal logo aur artwork

- 👑 Rohit ka Kadak Store logo — app icon, splash, header aur login par
- 🖼️ Home hero, Today's App aur member card par asal artwork
- 🤖 Welcome, tour aur login par mascot characters
- 🎨 Themes preview mein asal background photos
- 🌌 Wallpaper Backgrounds — 12 wallpapers, preview aur favourite
- 📸 Instagram-YouTube card par asal follow/subscribe photos

## 4.2.0 — Pink Kadak Store, splash aur download manager

- 💗 Naya pink-magenta look, photo wale design hisaab se
- ✨ Cinematic splash, welcome aur 5-step tour pehli baar
- 🏠 Home par hero, Daily Updates, New Apps Today aur Top 3
- 🏆 Explore mein podium, Top 10 ranking aur category chart
- ⬇️ App ke andar download — asal progress, pause/resume
- 📲 Download ke baad Android installer se install
- 🔄 Update Center — Kadak Store ka naya version yahin milega
- 👤 Guest mode bina login ke pura app
- ⚙️ Settings mein themes, font, motion sab save rehta hai

## 4.1.0 — Naya Kadak Store shuru

- 👑 Naya repo, shuru se premium Kadak Store
- 🏠 Home par asal catalog, search aur Today's Pick
- 🎨 9 themes aur 7 font choices
- 🧭 Neeche 5 tab — Apps, Categories, Browser, Cleaner, More
- 🌐 Miku Browser andar hi
- 🧹 Kadak Cleaner — sirf apni cache, confirm ke baad
- 🔖 App save karo, restart ke baad bhi rahega
