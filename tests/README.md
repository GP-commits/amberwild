# Amberwild integration checks

Run `python3 verify.py` with Python 3, libluajit-5.1 and Luanti installed locally. These tests read the installed mod at `~/.minetest/mods/amberwild`. Set `AMBERWILD_PATH` to test a different unpacked mod, or `LUANTI_BUILTIN` to change the default `/usr/share/luanti/builtin` path. Set `AW_CHECK_MEDIA=1` to also require PNG and B3D file signatures for all referenced assets.

The suite loads the mod in fresh LuaJIT states with Luanti's vector and serialization helpers. A minimal mock supplies flat terrain, player and object references, inventories and callbacks. It intentionally omits APIs for editing terrain, replacing the host inventory, or changing game-wide settings. Inputs exercise journal permissions, command conflicts, natural spawn controls, egg placement, wildlife behavior and owner persistence.

Formation checks stack all twenty followers, move their owner and stop, measure each pair, repeat in Stay mode, then guide a smaller group through a doorway. Navigation fixtures cover steps, low ceilings, fire, cliffs, liquids and jam recovery. Hunt checks exercise prey eligibility, changing ownership, recall, cooldowns, line of sight, scripted third-party damage handlers and native loot. Wildlife checks exercise automatic, forced and disabled spawns and late registration of an external pack.

This simulation does not exercise the graphical client, actual world generation, full collision physics, network transport, or rendering of meshes and formspecs.
