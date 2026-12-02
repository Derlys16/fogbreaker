# Fogbreaker

Fogbreaker is a WoW Forever addon (interface 16001) to finish the exploration Legacy challenges as fast as possible: optimized routes, flight paths, learned and shared terrain. See [art/curseforge-description.md](art/curseforge-description.md) for the full feature list.

## Development

```
python3 build.py              # checks (compile, duplicates, translations en/de/es, notes), smoke test, zip in dist/
python3 build.py bump 2.14.0  # bump the version in both .toc files (then add the Changelog entries)
```

Requires Python 3 and liblua 5.4 (`apt install liblua5.4-0`).

## Release

Push a tag `vX.Y.Z` matching `## Version` in the `.toc`. The *Release* workflow builds, tests, uploads the zip to CurseForge (`tools/curseforge_upload.py`, secret `CF_API_KEY`, project id in `## X-Curse-Project-ID`) and creates a GitHub release.

Formerly *Explore Forever*: saved data from `ExploreForever.lua` is picked up if the file is renamed `Fogbreaker.lua`. Slash command: `/fog` (English or French subcommands).

License: MIT.
