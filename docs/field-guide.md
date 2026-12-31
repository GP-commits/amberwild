# Amberwild · Field guide

Amberwild is a standalone mod for existing worlds on Luanti 5.10 with Minetest Game. It adds 20 adult voxel companions with different movement, habitats, temperaments and jobs. There are no required mod dependencies. It leaves terrain, map generation, player controls and inventory layouts alone.

## Start

For a new installation, extract the ZIP so the file mods/amberwild/init.lua exists. Enable amberwild in Select Mods for your chosen world. Restart that world after an update. Prior companions keep their owner and follow or stay mode.

Open **/amberwild** or **/aw**. Choose a portrait, then read **Find & tame**, **Skill** or **Care**. Hover over a portrait to hear from that character.

**Creative mode** or the give privilege unlocks **Get one spawn egg** and **Get care kit** in the journal. The kit gives a whistle, a wooden pail and four servings of trail mix. Leave three inventory slots free. Right-click clear ground with an egg. Try a rabbit near grass for the first gathering task or a fennec fox near water for the first scouting task.

## Taming and commands

1. Approach with the preferred food or trail mix. Sneak near shy species.
2. Right-click to feed. In survival each feeding gives one trust point, or two under the conditions in the table. Wait three seconds between feedings. Hover over the mob to see progress. Another player can start earning trust after 45 seconds of inactivity. Creative mode takes one feeding.
3. Once tamed, your companion follows you. Right-click with an empty hand to toggle following and staying. Sneak and right-click empty-handed to release. The journal keeps your record.
4. Right-click a tamed companion with a **whistle** to use its skill. Eight gather supplies and twelve scout. Gatherers need a suitable visible site within five nodes. Scouts mark visible targets for 20 seconds on your screen only. A successful gathering task has a two-minute cooldown and a scouting task takes 12 seconds to recharge. Allow three seconds between unsuccessful attempts. Jobs respect protection and don't remove blocks.

## Travelling as a group

One friend keeps her preferred distance. A group spreads into rings around you and trades places to reduce crossings. After you stop, let the group settle for a few seconds. Friends in Stay mode can step aside to separate from an existing pile. Allow room for tails, especially in doorways. Some companions need three clear blocks above the ground.

Companions can climb one block and plan short paths around walls. They check for low ceilings, dangerous drops, liquids, damage and unloaded terrain. A closed door, a long maze or a gap too wide to walk across can still leave a companion behind. Open a route and walk back within sight to guide the group through.

## Hunting

While a hunter is **following**, hold the **companion whistle**, sneak and right-click her to start one hunt. Repeat to call her back while in reach. A normal right-click with the whistle still requests her usual job. Tamed hunters are passive until asked. A search lasts up to 45 seconds, a chase up to 16 seconds. An empty-handed Stay command also cancels the hunt. Active orders end on reload.

| Hunters | Wild prey |
|---|---|
| Cat, fennec fox | Small animals such as rats and quail |
| Fox, lynx | Small animals plus hares and wild chickens |
| Wolf | All sizes, including larger game |
| Bear, leopard, lion, tiger | Medium and large animals |

Wild predators hunt during their waking hours. Hunters look for visible prey, avoid doubling up on one target, follow a lost trail briefly and return after a chase. They skip players, Amberwild companions, protected locations and animals recognized as owned, named, tamed or immature. **Keep unclaimed farm animals in a protected area.** Other mods can leave a farm animal indistinguishable from wild prey.

In Minetest Game without a supported animal pack, look for field hares and quail on grassy ground. Hares also appear on snow and conifer litter. Quail also appear in dry grass and on rainforest litter. Creative players can search for **Field hare Spawn Egg** or **Quail Spawn Egg**. Each animal drops one raw game meat. Cook it for six seconds for a roast worth five health points. Meat also feeds meat-eating companions.

Optional prey IDs include rats, bunnies and chickens from Mobs Animal with Mobs Redo, selected birds, rats and reindeer from Animalia, and selected birds, hares, boar and moose from Wilhelmines Animal World. Each pack controls its own damage and drops. Different versions may use different IDs or animal data.

## Milk and food

As a fantasy farming mechanic, all 20 species can provide milk. Right-click your fed companion with a wooden pail or an empty Minetest Game bucket. Taming counts as the first meal. After collecting, feed once and allow 180 seconds of world time before collecting again. You can feed during the cooldown. In Creative mode keep an inventory slot free for the full container.

Drink milk with left-click to restore four health points, or craft it into two pieces of cheese worth three health points each. Both methods return the vessel. Health changes depend on your game settings.

| Craft | Ingredients |
|---|---|
| Four trail mix | One apple and one leaves block, any order |
| Companion whistle | One stick, one wood plank and one leaves block, any order |
| Wooden milk pail | Top row of wood plank, stick, wood plank. Center one more plank in the next row. |
| Two trail cheese | One full milk pail or milk bucket by itself |

## Where to find each species

Each entry describes the preferred biome or local terrain. Existing terrain works. The same field journal lists the hours a species is active. Different games may have different biome names or lack specific ingredients. Trail mix works with every companion, including meat eaters in base Minetest Game.

| Companion | Personality and gait | Habitat | Food and trust goal | Double trust | Whistle skill |
|---|---|---|---|---|---|
| Vela · Fox | Inquisitive · Brush trot | Edges of deciduous woods | Apple or berries · 3 | Sneak while feeding | **Fruit finder**. Marks a visible apple or ripe blueberry bush. |
| Runa · Wolf | Loyal · Pack lope | Snowy taiga and pine groves | Fish or meat · 4 | Stand still | **Pack guard**. Flags a visible monster or reports time to dawn or dusk. |
| Clover · Rabbit | Timid · Paired spring | Open grassland away from flowers | Grass or wheat · 2 | Sneak while feeding | **Seed gatherer**. Finds one wheat seed in nearby grass. |
| Sola · Leopard | Patient · Silent stalk | Sandstone desert and rocky dry hills | Fish or meat · 4 | Feed at night | **Trail tracker**. Marks an unclaimed Amberwild wanderer in sight. |
| Fern · Deer | Watchful · High step | Clearings in deciduous forests | Grass or wheat · 4 | Sneak while feeding | **Florist**. Marks nearby wildflowers for dyes or decoration. |
| Ember · Tiger | Solitary · Shoulder roll | Lowland rainforest near jungle trees | Fish or meat · 4 | Stand still | **Fire lookout**. Warns of visible lava or flames on the surface. |
| Mei · Panda | Easygoing · Bamboo waddle | Rainforest glades and jungle grass | Grass or wheat · 2 | Feed in daylight | **Kindling**. Collects one stick near a tree or bamboo. |
| Pepper · Raccoon | Mischievous · Curious shuffle | Wooded banks 3 to 5 nodes from water | Apple or berries · 3 | Feed at night | **Lost and found**. Marks a dropped item in sight without picking it up. |
| Hazel · Squirrel | Restless · Gathering bound | Beside deciduous tree trunks | Seeds or saplings · 3 | Feed near a tree | **Tree nursery**. Finds one apple tree sapling near apple tree leaves. |
| Brook · Otter | Playful · River sway | Within 2 nodes of open water | Fish or meat · 2 | Feed near water | **River potter**. Collects one clay lump at the water's edge. |
| Freya · Lynx | Reserved · Snow step | Snowy grassland and cold desert | Fish or meat · 4 | Feed at dawn or dusk | **Snow scout**. Marks a patch of visible snow or ice. |
| Ursa · Bear | Protective · Heavy amble | Under conifers on pine litter | Apple or berries · 3 | Feed in daylight | **Berry picker**. Gathers blueberries near a ripe bush. |
| Briar · Goat | Headstrong · Crag scramble | Tundra and exposed stone slopes | Grass or wheat · 3 | Feed near stone | **Pathfinder**. Marks higher ground with room to stand on a rocky or grassy hill. |
| Nyx · Cat | Independent · Tiptoe prowl | Grassland dunes and sandy beaches | Fish or meat · 3 | Stand still | **Lamplighter**. Locates a nearby outdoor torch or lamp. |
| Dune · Fennec fox | Alert · Sand scamper | Red desert sand | Apple or berries · 3 | Feed at night | **Water scout**. Marks open water in sight, even at night. |
| Flint · Badger | Methodical · Low trudge | Conifer clearings and pine dunes | Seeds or saplings · 3 | Stand still | **Gravel sifter**. Finds one flint near a gravel patch. |
| Maple · Red panda | Shy · Branch balance | Rainforest hills at height 18 or more | Apple or berries · 3 | Feed near a tree | **Camp cook**. Makes one trail mix near foliage. |
| Zuri · Zebra | Sociable · Hoof march | Open dry grass in the savanna | Grass or wheat · 2 | Feed in daylight | **Fiber gatherer**. Gathers one cotton tuft near wild cotton or dry grass. |
| Nala · Lion | Confident · Regal stride | Savanna shade near acacia trunks | Fish or meat · 4 | Feed at night | **Roll call**. Counts your other visible companions and marks the closest. |
| Iris · Skunk | Cautious · Plume parade | Flower patches in grassland | Apple or berries · 3 | Sneak while feeding | **Mushroom scout**. Marks brown mushrooms in sight for cooking. |

## Settings

* `amberwild_natural_spawn` defaults to true. Turn it off to use eggs only.
* `amberwild_spawn_cap` defaults to eight companions within 40 nodes, including tamed and egg-spawned animals. The range is 0 to 32. This limit prevents further natural spawns and does not restrict eggs.
* `amberwild_milk_interval` controls the seconds between collections. The default is 180.
* `amberwild_hunting` enables hunting by default. Turn it off to disable both wild and commanded hunts.
* `amberwild_wild_hunting` defaults to true. Turn it off for whistle-only hunting.
* `amberwild_wildlife` defaults to `auto`. In Minetest Game this adds wild game animals only when no supported external prey IDs are registered. Choose `on` for both sources or `off` for external packs and manual eggs only. The separate wildlife cap is three nearby animals or the spawn cap if lower. Wildlife checks one area every 14 seconds and obeys the natural spawning switch.
* `amberwild_extra_prey` accepts comma-separated exact entity IDs such as `example:partridge,example:hare`. New IDs count as medium prey. Add only wild animal species whose ownership and age fields the mod can recognize.

The companion spawner checks one nearby patch every five seconds. Light, protection, headroom and terrain affect spawn success. Natural spawns may leave after three active minutes away from players. Egg-spawned animals and tamed companions persist.

## Credits and licenses

Amberwild by GP-commits. This release includes AI-generated code and assets. See [LICENSE.txt](../LICENSE.txt) for the credits and licensing terms. Code is GPL-3.0-only. Artwork and documentation are CC BY-SA 4.0.
