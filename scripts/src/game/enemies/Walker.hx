package game.enemies;

import render.Gfx;

/** Beetles and ants: wander, and charge when the player lines up with them **/
class Walker extends Enemy {
	final speed:Float;
	final chaseSpeed:Float;
	final animation:String;

	public function new(kind:Kind, speed:Float, chaseSpeed:Float, animation:String) {
		super(kind);
		this.speed = speed;
		this.chaseSpeed = chaseSpeed;
		this.animation = animation;
	}

	public static function beetle():Walker {
		return new Walker(Beetle, 0.5, 1.3, "beetle_");
	}

	public static function ant():Walker {
		return new Walker(Ant, 0.8, 1.2, "ant_");
	}

	override function maxHp():Int {
		return kind == Beetle ? 3 : 1;
	}

	override function act(world:World):Void {
		var dist = distanceToPlayer(world);
		timer -= World.TICK;
		var s = speed;
		if (dist < 64.0 && (Math.abs(toPlayerX) < 10.0 || Math.abs(toPlayerY) < 10.0)) {
			dir = Dir.toward(toPlayerX, toPlayerY);
			s = chaseSpeed;
		} else if (timer <= 0.0) {
			timer = world.rng.nextRange(0.8, 2.0);
			dir = world.rng.nextInt(0, 3);
		}
		if (!world.moveActor(this, dir.dx() * s, dir.dy() * s)) {
			dir = world.rng.nextInt(0, 3);
			timer = world.rng.nextRange(0.4, 1.2);
		}
		touchDamage(world, 1);
	}

	override function draw(world:World):Void {
		var o = drawOptions(world);
		o.flipX = dir == Left;
		Gfx.drawAnimation(animation + dir.spriteName(), anim, x, y, o);
	}
}
