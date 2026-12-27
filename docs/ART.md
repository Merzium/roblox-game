# Art direction

One world: **things that were worshipped, forgotten, and are still awake**, on islands floating in a violet dusk. Everybody makes for this page.

## Shape
- **Big, medium, small.** One big readable silhouette, two or three medium shapes that say what it is, few small details grouped in one place (usually the face). If the black silhouette could be anything, start again.
- **Chunky and soft-cornered**, like a carved toy: thick horns, big hands, heavy bases. Bevelled edges. No sticks thinner than 0.12 studs, no realistic anatomy, no noise.
- **Asymmetry once per model**: a broken horn, a missing eye, a leaning tower, one longer sleeve.
- **Faces look at the player.** Eyes are the brightest thing in a creature. Eerie and charming, never gory: this is for children.
- Every rarity earns more silhouette, not more bits: Common = one clear idea; Legendary and up = something that floats, orbits or opens.

## Colour
- Three tones + one light per model: dark mass, mid tone, accent, glow. 60 / 25 / 10 / 5.
- Dusk palette. Threshold: slate violet 4A4468, warm lamp FFC46B. Whispering Ruins: moss 5E8C5A, wet stone 7C8494, jade light 4FE0B4. Ashen Abyss: basalt 3A2A34, ember FF6A2B, bone E6D3B3. Celestial Spires: pale marble DDE4F4, night blue 3E4E8C, gold FFD978, ice light 9BE8FF. Void: ink 1A1230, magenta FF5C92, cyan 57D6FF.
- Glow is an accent: eyes, runes, cores, flames. Never a body.

## Budgets (triangles, everything on)
Common/Uncommon 1100, Rare/Epic 1400, Legendary/Mythic 1900, Divine and up 2400. Props 150-700, landmarks 1500. At most 20 pieces (limb x role x stage) per creature, 6 per prop. Whole library under 130000 (built on demand, so nobody loads it all at once).

## Sculpted props (assets/meshes/<name>.json). Sizes in studs, standing on y 0, front -Z
| Place | Names (height) |
|---|---|
| Gameplay | ChestOld (3), ChestGilded (3.4), ChestAncient (4.4), Memory (2.2, a floating broken mask shard, stands at y 0), SealStone (4), TrialAltar (6), TrialRing (radius 7, centred on the origin, faces -Z), WatchEye (2.6, centred; limbs LidUp, LidLow, Ball), Pedestal1 (2, plain), Pedestal2 (2, carved), Pedestal3 (2.4, crowned): top flat, 6 wide |
| Player ranks | Rank2 .. Rank7: what floats around the character. Origin = middle of the back, y 0 = its centre, player looks to -Z, radius under 3.5, growing from two drifting shards to a full broken halo with wings of light |
| World Tree | WorldTree1..5 (7, 20, 32, 46, 62) |
| Threshold | UmbralGate (26, 22 wide), UmbralLantern (9), UmbralStatue (14, hooded keeper), UmbralTree (18), MarketStall (10) |
| Ruins | RuinTreeA (22), RuinTreeB (16, bent), RuinHead (20, fallen stone face half in the ground: landmark), RuinArch (14), RuinPillar (12), RuinPillarBroken (6), RuinRock (5), RuinMushroom (6), RuinRoots (5, 14 wide) |
| Abyss | AbyssSkull (24, horned beast skull you can walk into: landmark), AbyssRib (16, one curved rib), AbyssSpire (20), AbyssRock (6), AbyssBrazier (7), AbyssTree (14, burnt), AbyssChain (one link pair, 6 long, hangs down from the origin) |
| Spires | SpireOrrery (26, rings round a broken sun: landmark; ring limbs spin), SpireCrystalA (12), SpireCrystalB (6), SpireArch (16), SpireAngel (15, faceless statue), SpireLamp (9), SpireCloud (5, 14 wide), SpireRock (6) |
| Arena | EclipseThrone (18) |
