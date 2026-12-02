# Fogbreaker

Fogbreaker is a WoW Forever addon (interface 16001) to finish the exploration Legacy challenges as fast as possible: optimized routes, flight paths, learned and shared terrain. See [art/curseforge-description.md](art/curseforge-description.md) for the full feature list.

## Development

```
python3 build.py              # checks (compile, duplicates, translations en/de/es, notes), smoke test, zip in dist/
python3 build.py bump 2.14.0  # bump the version in both .toc files (then add the Changelog entries)
```

Requires Python 3 and liblua 5.4 (`apt install liblua5.4-0`).

## Release

Bump the version (`python3 build.py bump X.Y.Z`, add the Changelog entries) and push to `main`. When the `.toc` version has no release yet, the *Release* workflow builds, tests, uploads the zip to CurseForge (`tools/curseforge_upload.py`, secret `CF_API_KEY`, project id in `## X-Curse-Project-ID`), then creates the `vX.Y.Z` tag and GitHub release.

Formerly *Explore Forever*: saved data from `ExploreForever.lua` is picked up if the file is renamed `Fogbreaker.lua`. Slash command: `/fog` (English or French subcommands).

License: MIT.
