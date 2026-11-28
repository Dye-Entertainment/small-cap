package game;

/**
	Collision categories in the physics2d world (evogine.Physics2D). Every entity has a collider
	whose category follows what it is right now; queries pick categories with a mask.
**/
class Collision {
	/** Solid tiles and the map's edges (TILE_CATEGORY in src/script/game_bindings.h) **/
	public static inline var TILES = 1;
	/** Blocks the player and enemies (bushes, pots, chests, closed doors, ...) **/
	public static inline var SOLID = 2;
	/** Blocks the player only (villagers) **/
	public static inline var SOLID_NPC = 4;
	public static inline var ENEMY = 8;
	/** Everything else in the area (pickups, warps, switches, effects, ...) **/
	public static inline var OTHER = 16;
	/** The player's feet, which walk into things **/
	public static inline var PLAYER = 32;
	/** The player's body, which gets hurt **/
	public static inline var PLAYER_HURT = 64;

	public static inline var PLAYER_BLOCKERS = TILES | SOLID | SOLID_NPC;
	public static inline var ACTOR_BLOCKERS = TILES | SOLID;
	public static inline var ANY_ENTITY = SOLID | SOLID_NPC | ENEMY | OTHER;

	/** The category an entity's collider should have now; 0 takes it out of every query **/
	public static function categoryOf(e:Entity):Int {
		if (!e.alive || e.hidden) {
			return 0;
		}
		if (e.blocksMovement()) {
			return e.kind == Npc ? SOLID_NPC : SOLID;
		}
		return e.isEnemy() ? ENEMY : OTHER;
	}
}
