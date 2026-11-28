package game.enemies;

import native.NativeMap.MapObjectData;

/**
	Base of every enemy: getting hit (knockback, hurt flash, dying with a drop), touch damage, and
	the scene's Enemy component ("kind", "color").
**/
class Enemy extends Entity {
	/** Player position relative to this enemy's middle, set by distanceToPlayer **/
	var toPlayerX = 0.0;
	var toPlayerY = 0.0;

	public function new(kind:Kind) {
		super(kind);
	}

	override function isEnemy():Bool {
		return true;
	}

	function maxHp():Int {
		return 1;
	}

	override function setup(world:World, object:MapObjectData):Bool {
		if (world.peaceful && kind != Boss) {
			return false;
		}
		// Dungeon enemies stay dead
		if (world.rooms && world.hasFlag(flag)) {
			return false;
		}
		variant = prop("color") == "" ? "g" : prop("color");
		hp = maxHp();
		hw = 6.0;
		hh = 5.0;
		timer = world.rng.nextRange(0.2, 1.2);
		dir = world.rng.nextInt(0, 3);
		return true;
	}

	override function update(world:World):Void {
		if (hurt > 0.0) {
			hurt -= World.TICK;
		}
		if (knockT > 0.0) {
			knockT -= World.TICK;
			world.moveActor(this, knockX, knockY);
			if (kind != Boss) {
				return;
			}
		}
		act(world);
	}

	/** One tick of behaviour **/
	function act(world:World):Void {}

	override function onSwordHit(world:World, damage:Int, stamp:Int):Void {
		hitStamp = stamp;
		takeDamage(world, damage, world.player.x, world.player.y);
	}

	public function takeDamage(world:World, damage:Int, fromX:Float, fromY:Float):Void {
		if (hurt > 0.0 || !alive) {
			return;
		}
		hp -= damage;
		hurt = 0.35;
		var dx = x - fromX;
		var dy = (y - hh) - (fromY - 4.0);
		var len = Math.max(0.01, Math.sqrt(dx * dx + dy * dy));
		var knock = knockback();
		knockX = dx / len * knock;
		knockY = dy / len * knock;
		knockT = 0.18;
		world.spawnEffect("hit", x, y - hh - z, 0.12);
		onDamaged(world);
	}

	function knockback():Float {
		return 2.2;
	}

	function onDamaged(world:World):Void {
		Sfx.play("hit", 0.9, world.rng.nextRange(0.95, 1.1));
		if (hp <= 0) {
			alive = false;
			world.spawnEffect("poof", x, y - hh - z, 0.32);
			Sfx.play("enemy_die", 0.8);
			if (world.rooms && flag != "") {
				world.setFlag(flag);
			}
			world.spawnDrop(x, y);
		}
	}

	/** Distance from this enemy's middle to the player's; also sets toPlayerX/Y **/
	function distanceToPlayer(world:World):Float {
		toPlayerX = world.player.x - x;
		toPlayerY = (world.player.y - 4.0) - (y - hh);
		return Math.sqrt(toPlayerX * toPlayerX + toPlayerY * toPlayerY);
	}

	function touchDamage(world:World, damage:Int):Void {
		var p = world.player;
		var ex0 = x - hw + 1.0;
		var ex1 = x + hw - 1.0;
		var ey0 = y - hh * 2.0 - z + 1.0;
		var ey1 = y - z;
		if (ex0 < p.x + 5.0 && ex1 > p.x - 5.0 && ey0 < p.y && ey1 > p.y - 13.0) {
			if (kind == Bat || z < 6.0) {
				p.hurt(world, damage, x, y - hh);
			}
		}
	}
}
