package game;

/** What the player is doing (Player.state) **/
enum abstract PState(Int) from Int to Int {
	var Normal;
	var Swing;
	var Spin;
	var Roll;
	var Hurt;
	var Hold;
	var Dead;
	var Shrink;
	var Grow;
}
