# Sky's Paint & Race

An original kids' game: design and paint your own car, then drive it through themed worlds. Made with Godot 4.3. All art and sound are made from code, so there are no asset files.

## What is in the game

- **Paint in 3D**: the 3D button puts the car on a turntable. The padlock across from it holds the car still while she paints; tap again to let it move.
- **Paint studio**: finger painting on the car, three brush sizes, paint bucket, eraser, undo, rainbow paint, glitter paint and six stamps.
- **Parts**: five car bodies (including a monster truck), four wheel styles, five animal drivers with wagging tails, and twelve add-ons that can be worn together. Some are bought with stars.
- **Garage**: keeps every car. Each car has buttons to repaint it, give it to player 2, take a photo, or throw it away (two taps).
- **Thirteen worlds**: Sunny Hills, Squishy Swamp, Dino Valley, Moon Hop, Beach Blast, Jungle Stomp, Frosty Peaks, Spooky Swamp, Lava Land, Mars Dash, Cloud City, Deep Sea Dive and Rainbow Galaxy. Ramps, big ramps, hills, dips, rumble strips, mud puddles and car washes.
- **Stars, no losing**: collect stars, do flips for bonus stars, spend stars on parts.
- **Two players**: split screen, player 1 on top.
- **Track builder** (hammer button on the world screen): four save slots. Tap pieces to add them (flat, hill, dip, bumps, ramp, big ramp, mud, car wash), tap a piece on the track to remove it, pick the world, and pick how cars run: normal, floaty or turbo.

## Controls

| | Touch | Controller | Keyboard |
|---|---|---|---|
| Menus and painting | tap and drag | left stick or d-pad moves the pointer, A taps, B goes back | mouse |
| Leave a race | home button | Start | click the home button |
| Go | right side of the screen | A, right trigger or stick right | D (or Right arrow) |
| Brake and reverse | left side of the screen | B, X, left trigger or stick left | A (or Left arrow) |
| Jump | yellow arrow button | Y or stick up | W (or Up arrow), Space |
| Back flip / forward flip | blue round-arrow buttons | left / right shoulder button | Q / E (player 2: comma / period) |

With two players, player 1 uses A and D or the first controller, and player 2 uses the arrow keys or the second controller. On a touch screen each player uses their own half.

## Running it

Open the folder in Godot 4.3 or newer and press Play. To make builds, use Project > Export (Linux for the Steam Deck, Web for tablets).

## Code map

- `scripts/game.gd`: saved data, star shop, lists of colors, parts and worlds.
- `scripts/studio.gd`: the paint studio.
- `scripts/car_visual.gd`, `scripts/car_design.gd`: how a car is drawn and saved.
- `scripts/track.gd`, `scripts/racer.gd`, `scripts/race.gd`, `scripts/backdrop.gd`: the tracks and driving.
- `scripts/builder.gd`: the track builder.
- `scripts/garage.gd`, `scripts/menu.gd`, `scripts/track_select.gd`: the other screens.
- `scripts/cursor.gd`: the controller pointer. `scripts/sfx.gd`: sound effects.
