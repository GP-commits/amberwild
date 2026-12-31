# Contributing to Amberwild

For bugs, include the Luanti and game versions, enabled animal packs, relevant settings, steps to reproduce, expected behavior and what happened. Remove personal paths, player names, server addresses and secrets from logs and screenshots.

For patches, keep each change focused. Explain how you tested it and include before and after images for visual changes. Credit sources, identify AI-generated material and submit only work you can share under the [project licenses](LICENSE.txt).

From the repository root on Linux, run the [simulation suite](tests/README.md) with Python 3, LuaJIT 5.1 and Luanti installed.

```sh
AMBERWILD_PATH="$PWD" AW_CHECK_MEDIA=1 python3 tests/verify.py
```

For gameplay changes, also try a fresh Minetest Game world. Check the journal, tame a companion, toggle Stay and reload the world to verify ownership.
