FLASH À BACK — modular dark stone environment assets

All artwork is PNG with alpha. Individual pieces are organized by purpose; no Godot project or collision resources are included.

TERRAIN ATLAS: terrain/terrain_atlas_256.png is a 768x768 image with nine 256x256 tiles, zero margin/separation. The individual tiles in terrain/tiles/ are identical to the atlas. Atlas coordinates (x,y):
(0,0) top-left outer corner; (1,0) floor/top edge; (2,0) top-right outer corner
(0,1) left wall; (1,1) solid stone fill; (2,1) right wall
(0,2) bottom-left outer corner; (1,2) ceiling/bottom edge; (2,2) bottom-right outer corner
Names describe the exposed side of a SOLID block, not the side of the room. Build the ceiling using bottom-edge tiles and the floor using top-edge tiles. Extend runs using the middle edge tiles. Use fill tiles behind/below solid terrain. Inner corners are not separately authored; use the fill and edge pieces to construct rectangular geometry. Tile seams were blended for repeat runs but not tested in Godot.

GODOT 4: Copy the folder into res://assets/ (or your project's chosen asset directory). Make a TileSet and a TileMapLayer with tile size 256x256 and atlas texture region size 256x256. Set physics layer(s) and collision shapes for solid tiles. Use Sprite2D with StaticBody2D and CollisionShape2D for irregular platforms and slopes; set one_way_collision only when appropriate. For spikes use Area2D if they are hazards. Decorations use Sprite2D without collision; use a PointLight2D for glowing mushrooms if desired. Set linear texture filtering for painted art. Standalone sprites have variable native sizes, so scale them to your character and room dimensions. No baked directional lighting was added.

CLAUDE: Read asset_manifest.json for file paths and dimensions. Reuse the artwork instead of drawing placeholder terrain. Keep the existing project structure and physics layers; place assets as separate nodes or tile cells, not as a prebuilt room image. Build the room's solid boundaries and parkour platforms first, then place details independently. Keep the grayscale art dark, with muted organic accents. Do not treat decorative mushrooms or plants as collision geometry unless specified. The optional floor strips are earlier composite variants, not intended as individual modular tiles.
