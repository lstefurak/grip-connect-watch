# Device test checklist

None of this has been tried on real hardware yet. Run it once per watch and device pair you own; skip the rest.

You need a known weight (a 10 or 20 kg plate is ideal) and something to hang it from.

## Install

- **Wear OS:** turn on wireless debugging on the watch, connect with `adb`, then run `./gradlew :wear:installDebug`. Allow every permission it asks for on the first connect.
- **Apple Watch:** generate and open the project as in the [README](../README.md#build), pick your team under Signing & Capabilities, and run it on the watch. Allow Bluetooth and Health on the first connect.

## Every device

| | Do this | Expect |
|---|---|---|
| [ ] | Turn the device on and pick it in the app | "Searching…", then "Live · N Hz" within 15 s. **Write down N.** |
| [ ] | Hang the known weight | The right weight, steady |
| [ ] | Take it off and tap **Tare** | 0.0, and the reading keeps updating afterwards |
| [ ] | Hang the weight again | The same weight as before |
| [ ] | Tap the number three times | kg, lbs, N, then back to kg, each converted correctly |
| [ ] | Tap **Reset**, then pull | Peak and Mean start again from this pull |
| [ ] | **Reset**, drop your wrist for 2 minutes and pull hard once while it is down | On raising it: still "Live", and Peak shows that pull |
| [ ] | **Reset**, press the crown to leave the app, pull hard once, wait a minute and go back in | Same readout, and Peak shows that pull |
| [ ] | Turn the device off | "Lost signal" (up to 10 s on the WH-C06) |
| [ ] | Leave the readout (swipe back, or **Done**) and connect again | "Live" again without restarting anything |

## Force Board

- [ ] While it is live, close the app completely. The board is free again: the PitchSix app, or this one reopened, can connect to it straight away.

## Progressor

- [ ] After **Tare**, readings pause for about half a second and come back by themselves. "Progressor stopped sending data" is a failure. The app assumes the unit stops measuring after a tare; this confirms it.
- [ ] The rate is about 80 Hz on both watches.

## WH-C06

- [ ] The app matches the scale's own display.
- [ ] Switch the scale itself to lb. The app should still show the right weight; if it is off by 2.2x, the scale sends its display unit and we have to read it.
- [ ] Write down the rate with your wrist up, and just after raising it. This scale is read by scanning, which either watch may slow down or stop in the background, so it is the likeliest to fail the wrist-down test.

## Wear OS

- [ ] While live, the watch face shows a dumbbell icon, and tapping it returns to the running readout.
- [ ] Pick the WH-C06 with the scale off, then press the crown. The icon is gone after about 2 minutes.

## Apple Watch

- [ ] While live, the watch face shows the workout icon, and tapping it returns to the running readout.
- [ ] Afterwards, the Fitness app has no new workout.
- [ ] Turn off Health access for the app in Settings and connect. Live readings still work with the wrist up, and the Connect screen then explains why they stop with it down.
- [ ] Note the battery level before and after a normal session.

## If something fails

Note the watch model and OS version, the device, the step, and the exact text at the top of the screen.
