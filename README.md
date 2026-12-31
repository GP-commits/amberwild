# Amberwild

**20 voxel companions for Minetest Game** · Luanti 5.10+ · Beta 0.1.0 · No required mods

![A panda, wolf, fox, rabbit and red panda walking together through a meadow](docs/friends.png)

Look for Vela at dusk in the woods. Bring an apple, sneak up slowly and feed her until she trusts you. Once she joins you, use a whistle to ask her for help on the trail.

Each companion has a favorite food, a daily routine and a distinctive walk. Eight gather supplies and twelve scout for nearby resources. Travel with a group, send a hunter after wild prey or keep a herd for milk and cheese.

[Field guide](docs/field-guide.md) · [All species and skills](docs/field-guide.md#where-to-find-each-species) · [Server settings](docs/field-guide.md#settings)

## Install

1. [Download the mod](https://github.com/GP-commits/amberwild/archive/refs/heads/main.zip) and extract it.
2. Rename the extracted folder from `amberwild-main` to `amberwild`. Move it into your Luanti user data folder under `mods`. Check that you have `mods/amberwild/init.lua`.
3. Select a Minetest Game world, open **Select Mods**, enable **Amberwild** and start the world. Existing worlds work too.

## Meet your first companion

Type **`/amberwild`** or **`/aw`** in chat. Pick a portrait to see where to look, when to visit and what food to bring.

**Survival** · Craft an apple and a leaves block together to make four servings of trail mix. Every species accepts it. Wait three seconds between feedings and watch the trust meter.

**Creative** · Choose **Get one spawn egg** and **Get care kit** in the journal. Try Clover the rabbit near grass. Place the egg on clear ground, feed her once and try the whistle.

| To do this | Right-click your companion with |
| --- | --- |
| Switch between Follow and Stay | An empty hand |
| Gather supplies or mark a nearby resource | A whistle crafted from a stick, a wood plank and leaves |
| Start or cancel a hunt | A whistle while sneaking, with a following hunter |
| Collect milk after feeding | A wooden pail or empty Minetest Game bucket |
| Release a companion | An empty hand while sneaking |

## The whole pack

![Twenty Amberwild models shown in two rows, from the fox to the badger](docs/cast.png)

*Both illustrations are Blender renders of the mod’s models. See the [field guide](docs/field-guide.md) for names, habitats, recipes and skills.*

## Running a server

Natural spawning and hunting are enabled by default. Protect unclaimed livestock or disable hunting with `amberwild_hunting = false`. In automatic mode, hares and quail spawn when no supported external prey is registered. Compatibility with third-party animals has been tested with simulated entities. Tall companions may need three blocks of headroom.

## Contributing and credits

Read the [contribution guide](CONTRIBUTING.md) and [code of conduct](CODE_OF_CONDUCT.md) before filing an issue or sending a patch.

Created by **GP-commits** with AI-generated code and assets. See the [credits and AI disclosure](LICENSE.txt). Code and configuration use [GPL-3.0-only](LICENSES/GPL-3.0-only.txt). Artwork and documentation use [CC BY-SA 4.0](LICENSES/CC-BY-SA-4.0.txt).
