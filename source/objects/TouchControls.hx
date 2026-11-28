package objects;

import flixel.FlxG;
import flixel.group.FlxSpriteGroup;
import backend.TouchInput;

/**
 * Four-lane full-height touch zones for Ubuntu Touch.
 *
 * The screen is split into four equal vertical columns:
 *   0-25%   = note_left
 *   25-50%  = note_down
 *   50-75%  = note_up
 *   75-100% = note_right
 *
 * Touches are tracked by touchPointID, so multiple fingers can hold
 * different lanes at the same time. Sliding a finger into another column
 * releases the old lane and presses the new one.
 */
class TouchControls extends FlxSpriteGroup
{
	static inline var LANE_COUNT:Int = 4;

	static var laneNames:Array<String> = [
		'note_left',
		'note_down',
		'note_up',
		'note_right'
	];

	// touchPointID -> lane index
	var touchLanes:Map<Int, Int> = new Map<Int, Int>();

	var lanePresses:Array<Bool> = [false, false, false, false];
	var laneReleases:Array<Bool> = [false, false, false, false];

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		TouchInput.beginFrame();

		var activeIds:Map<Int, Bool> = new Map<Int, Bool>();
		var laneCount:Array<Int> = [0, 0, 0, 0];

		for (i in 0...LANE_COUNT)
		{
			lanePresses[i] = false;
			laneReleases[i] = false;
		}

		for (touch in FlxG.touches.list)
		{
			if (!touch.pressed) continue;

			var id:Int = touch.touchPointID;
			var lane:Int = laneFromX(touch.x);
			activeIds.set(id, true);

			if (!touchLanes.exists(id))
			{
				// New touch in this lane.
				touchLanes.set(id, lane);
				lanePresses[lane] = true;
			}
			else if (touchLanes.get(id) != lane)
			{
				// Slide into an adjacent lane: release old, press new.
				var oldLane:Int = touchLanes.get(id);
				laneReleases[oldLane] = true;
				lanePresses[lane] = true;
				touchLanes.set(id, lane);
			}
		}

		// Ended touches are removed from FlxG.touches on the following frame,
		// so release any tracked ID that is no longer active.
		var staleIds:Array<Int> = [];
		for (id in touchLanes.keys())
		{
			if (!activeIds.exists(id))
				staleIds.push(id);
		}

		for (id in staleIds)
		{
			laneReleases[touchLanes.get(id)] = true;
			touchLanes.remove(id);
		}

		for (id in touchLanes.keys())
			laneCount[touchLanes.get(id)]++;

		for (i in 0...LANE_COUNT)
			TouchInput.setPressed(laneNames[i], laneCount[i] > 0);

		TouchInput.endFrame();

		// A new finger may press a lane that another finger is already holding.
		// TouchInput.endFrame() only sees the combined state, so force the
		// per-finger press/release edges here.
		for (i in 0...LANE_COUNT)
		{
			var name:String = laneNames[i];
			if (lanePresses[i])
				TouchInput.justPressedMap.set(name, true);

			if (laneReleases[i] && laneCount[i] == 0)
				TouchInput.justReleasedMap.set(name, true);
		}
	}

	static function laneFromX(x:Float):Int
	{
		var laneWidth:Float = FlxG.width / LANE_COUNT;
		var lane:Int = Math.floor(x / laneWidth);

		if (lane < 0) lane = 0;
		if (lane >= LANE_COUNT) lane = LANE_COUNT - 1;

		return lane;
	}
}
