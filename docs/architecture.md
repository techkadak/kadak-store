# Architecture

Feature-first modular Flutter:

- `lib/app/` — app, bootstrap, router, configuration
- `lib/core/` — network, storage, database, errors, logging, utilities
- `lib/design_system/` — tokens, themes (9), typography (7 fonts), components
- `lib/shared/` — models, providers, widgets
- `lib/features/` — home, categories, app_details, browser, cleaner, more

State: Riverpod. Navigation: go_router shell (5 tab, state preserve).
Backend responsibilities (discovery, release monitoring, admin) server par
rahengi — secrets Android app mein kabhi nahi.
