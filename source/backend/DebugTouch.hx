package backend;

import flixel.FlxG;

import states.editors.MasterEditorMenu;

/**
 * Ubuntu Touch helper: seven screen taps open the editor/debug menu.
 * On other menus, taps also act as accept/up/down so the game is usable
 * without a keyboard or gamepad.
 */
class DebugTouch
{
	static var tapCount:Int = 0;
	static var lastTapMs:Float = 0;

	public static function update(elapsed:Float):Void
	{
		#if ubuntuTouch
		var now:Float = Date.now().getTime();
		if (now - lastTapMs > 1500)
			tapCount = 0;

		var currentName:String = Type.getClassName(Type.getClass(FlxG.state));
		var inEditor:Bool = currentName != null && currentName.indexOf('states.editors') >= 0;
		var inGame:Bool = currentName == 'states.PlayState';

		var uiTaps:Int = 0;
		for (touch in FlxG.touches.list)
		{
			if (!touch.justPressed) continue;

			uiTaps++;
			tapCount++;
			lastTapMs = now;

			if (tapCount >= 7)
			{
				tapCount = 0;
				if (!inEditor)
					MusicBeatState.switchState(new MasterEditorMenu());
				return;
			}
		}

		var uiSwipes:Bool = !inGame && FlxG.swipes.length > 0;
		if (!inGame && (uiTaps > 0 || uiSwipes))
		{
			TouchInput.beginFrame();
			TouchInput.setPressed('accept', false);
			TouchInput.setPressed('ui_up', false);
			TouchInput.setPressed('ui_down', false);
			TouchInput.setPressed('ui_left', false);
			TouchInput.setPressed('ui_right', false);

			for (touch in FlxG.touches.list)
			{
				if (!touch.justPressed) continue;

				if (touch.y < FlxG.height * 0.2)
					TouchInput.setPressed('ui_up', true);
				else if (touch.y > FlxG.height * 0.8)
					TouchInput.setPressed('ui_down', true);
				else
					TouchInput.setPressed('accept', true);
			}

			// Swipe gestures also navigate menus/editors.
			for (swipe in FlxG.swipes)
			{
				if (swipe.distance < 30) continue;

				var dx:Float = swipe.endPosition.x - swipe.startPosition.x;
				var dy:Float = swipe.endPosition.y - swipe.startPosition.y;
				if (Math.abs(dx) > Math.abs(dy))
					TouchInput.setPressed(dx < 0 ? 'ui_left' : 'ui_right', true);
				else
					TouchInput.setPressed(dy < 0 ? 'ui_up' : 'ui_down', true);
			}

			TouchInput.endFrame();
		}
		#end
	}
}
