# ORBITAL

**Small outside. Vast within.**

A minimalist space-exploration game for Android (portrait). Vector-clean visuals with a
pixel post-process, pseudo-3D depth, and a living procedural universe — built in Godot 4.7.

> Status: early development. This repository is updated continuously with tested,
> playable iterations. Each release ships a downloadable Android APK.

## Play

- **Android:** download the latest APK from [Releases](../../releases) and install.
- **Web (preview):** [Play in browser](https://maxy618.github.io/orbital/) _(when available)_.

## Development

Engine: **Godot 4.7** (GL Compatibility renderer for mobile performance).

```bash
# Run from source
godot --path .
```

### Architecture (extensible)

- `autoload/` — `Game` (state + procedural universe), `SaveManager`, `AudioManager`, `SceneRouter`.
- `scenes/` — `boot`, `title`, `settings`, `space`, (planet surface, etc. as they land).
- Systems are data-driven and added without rewriting callers.

## Releases

See [Releases](../../releases) for changelogs, feature lists, known issues, and APK builds.

## License

Source code and original assets: © ORBITAL contributors. Third-party assets are tracked in
[CREDITS.md](CREDITS.md) with their licenses (CC0 / Public Domain preferred).