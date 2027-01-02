# Huss Valley for Eggs: guide by stage

Everything below is already in `huss-valley-for-eggs-24.rbxl`. You don't have to paste or place anything. This guide says what each part is, where it sits in Studio's Explorer, and how to test it.

**Before you start:** open the file in Roblox Studio and press **Play**. In Studio only, a purple **TEST** button at the top right gives money, levels, brainrots, a rebirth, +200 m in a race, "5 seconds left", the next disaster, a rare spawn or a special race next, a free Huss Pack, or the next huss sound. Under it stands which file you have open, such as FILE 24.

## New in file 24

On a phone, your CREATOR button goes away while a window, big words or a race is on the screen, so it never covers the shop tabs.

## New in file 23

**Watch an ad, get a helmet.** After their third race, players see a purple button on the left in the safe zone: WATCH AN AD, Bonk Helmet for 5 min. While it lasts, no bonk takes their eggs. The Shop (More) sells the same helmet as the 5-Minute Helmet, because Roblox only allows an ad to give something the game also sells.

To turn it on:

1. Make the developer product **5-Minute Helmet** for 29 Robux and put its number in `ReplicatedStorage > Shared > Items`, at `helm`. Until then players don't see the button.
2. On create.roblox.com: your game > Monetization > Ads > Settings > Rewarded Video > turn on **Serving enabled**, and pick the 5-Minute Helmet as the reward.
3. Roblox only shows ads when the game is public, has an approved maturity questionnaire and about 2,000 different visitors a month, and its owner is 13 or older, ID verified, with 2-step verification on.

The button only shows when Roblox has an ad for that player. In Studio it always shows and gives the helmet without an ad, so you can try it.

## New in file 22

Fixes from a test in real Studio on a phone screen: the shop tabs land on their titles, the results window leaves room for the egg button, Don Voltino stands beside you and never in front of the camera, arrows that showed as empty boxes are gone, and the egg button, the disaster squares, the speed + and the CREATOR button no longer cover each other on a phone.

## New in file 21

Where a line further down says something else, this part counts.

- **Luck:** 2x and 4x Luck are on sale. 4x while 2x runs turns it into 4x for 30 minutes or more. 2x while 4x runs waits and starts after it. The Luck window shows the chance of every rarity in every valley before you buy (Client > LuckPanel, `Economy.chances`). Not sold where Roblox doesn't allow paid random items.
- **Eggs in the inventory:** every egg has its own slot from number 3 on. Tap it to hold it. A new egg is in your hand right away.
- **Open from anywhere:** E, or the big button on a phone, works in the whole safe zone. The first 10 eggs open at once. Later ones go into your base to grow, and E hatches them from anywhere when they're ready. Next to a shop, E is for the shop.
- **The upgrade stand** is gone while you race, only on your own screen.
- **Red bubbles:** eggs that are ready, an upgrade you can pay for, a full page of the index, a rebirth (Client > Nudges).
- **Welcome back:** what your base made, eggs that are ready, the 7-day prize and the free spin.
- **Next goal** shows how far you are, like Speed 1.2K / 3K. **Sounds:** the rarer the brainrot, the more notes.
- **Less lag:** things far away or behind you move less often.

## From file 20: your eggs

This file is built from your own file. Where an older line below says something else, this part counts.

- **Mystery eggs:** on the track you pick up eggs and don't see who's inside. The first 10 hatch at once. After that it takes 30 seconds, 2, 5 or 10 minutes, 1 hour or 5 hours, by rarity (`HatchSeconds` in Shared > Config).
- **The reveal:** a brainrot you never had fills the screen when it hatches. Secret and Fantastic ones always do.
- **Your pen:** 10 places, and the sign in front of it adds one at a time up to 20 (`BasePrices`). Money goes straight into your wallet.
- **Upgrades stand:** speed, strength and carrying, all in one window.
- **Bat and traps:** slots 1 and 2, from your first race on, with 3 traps a race.
- **Rebirth:** needs 5,000 speed and gives 2.25x money. Each one costs 60 times more than the last, and 200 times more from the 9th on. That keeps the last valley far away: about 23 hours in a test run. Numbers: `Rebirth` in Shared > Config.
- **Speed walls and Money / Second** from file 19 are back in.
- **Servers:** set the server size to 4 in Roblox, because there are 4 pens and a 5th player is sent away.
- **Trading** is not in this file.

## The 100 smooth brainrots

They are already inside. You imported them once, and this file uses the numbers Roblox gave them, so you never have to import them again. They sit in ReplicatedStorage > SmoothFiles, and Output says "Smooth brainrots: 100 of 100" when you press Play. They belong to the account that imported them, so publish the game from that same account.

**Where the scripts are**

| Place in Explorer | What's in it |
| --- | --- |
| ServerScriptService > Server (Script) | The rules. Everything that counts happens here. 26 ModuleScripts inside |
| ReplicatedStorage > Shared (Folder) | Numbers, brainrots, valleys, looks. 25 ModuleScripts |
| StarterPlayer > StarterPlayerScripts > Client (LocalScript) | What a player sees and hears. 45 ModuleScripts inside |
| ReplicatedFirst > Loading (LocalScript) | The loading screen |
| ReplicatedStorage > Remotes (Folder) | Ask, State, Note, Race, Trade, Snap: how screens and server talk |
| Workspace > Map | The plaza, entrance, shops, leaderboards and track |

The 4 bases are built when the game starts, in Workspace > Bases, so you only see them while playing. A player who joins gets one of them.

## Stage 1: map and bases
- **Scripts:** Server > Bases. Shared > Plots (where things stand), Zones (the 27 valleys, 100 m each).
- **Objects:** Workspace > Map > Plaza (the safe zone), Gate, SellShop, ItemShop, Wheel, Fuse, Limited (Cristallino Supremo), LuckyEgg (Lucky Block), Invite, Gift, Boards, Track.
- **Test:** press Play. The very first time you start inside your own base, and the big egg comes. After that you start on the green COLLECT ZONE of your own base. The race entrance is in the middle. The leaderboards, Speed, Sell, Strength and the wheel are at the right end, and the item shop, the Fuse Machine, both eggs, Invite a Friend and the Free Gift are at the left end. The 4 Christmas bases stand side by side against the back wall. Yours has your name on it.

- **Base skins:** go to the item shop and open the Base Skins card, to buy a look with game money or change it. Candy, Ice, Lava, Gold, Galaxy and Husatron also raise what your base earns, and the best one you own always counts, whichever you use. Husatron, the rarest, also needs a run to valley 27. Prices, colors and shapes are in Shared > Skins.
- **The look:** every flat piece has studs, each valley has its own floor color, and tall orange walls run along the whole track. The colors are at the top of `scripts/build_map.py`.
- **Winter:** snow falls, and the grass, wall tops and edges are snowy. To bring the green back, set `Winter = false` in Shared > Config.
- **Safe zone:** built after your pictures by `scripts/plaza.py`. The floor is blue and white everywhere, also under the bases.
- **Sell stand:** hold E, tap a brainrot under MY BRAINROTS and press SELL twice.
- **Fuse Machine:** hold E, pick 3 of the SAME brainrot and pay with game money. Out comes one that earns more than all three together, with 5% to 30% luck for an extra level. Limited ones and prizes can't go in. Numbers: `Fuse` in Shared > Config.
- **Cristallino Supremo:** the limited brainrot stands on the gold spot himself, and you buy him there.
- **Jingle Egg:** your egg window, for Robux. Six animals with 40, 27, 18, 10, 4 and 1%. Each always earns 10% more than your best other brainrot, so it grows with you. They can't be traded, fused or leveled up. The list is in Shared > Eggs, the window in Client > EggShop.
- **Free Gift:** opens the 7-day prizes. **Invite a Friend:** 10% more money for every friend in your server.
- **The big sign** counts down to the next disaster, and the small one on top to the next weekly theme.
- **On the grass** ten brainrots wait at the start of the race. The same ones are there when you run (Shared > Meadow).
- **Scenery:** Track > Scenery has one folder for each valley. Only the valleys near you are loaded (Client > Valleys), so phones run smoother.
- **Speed to get in:** a sign at the start of each valley, green if you're fast enough, yellow if you're a little slower and red if you can't get in. The recommended speeds go from 100 to 1.4 million: 1,000 in valley 2, 3,000 in valley 3 and 5,000 in valley 4. You may be a little slower: 400 in valley 2, up to 2,000 from valley 4 on, and 5,000 from valley 10 on. If you're slower than that, a red wall with the speed you need stops you, and it stops the other racers too. A few new valleys open at a time: 3 past the farthest one you've been in, and from valley 10 on just the next one. Numbers: `Gate` in Shared > Config and `speed` in Shared > Zones.

## Stage 2: the race
- **Scripts:** Server > Race, Course, Guard. Client > RaceView, Runner, Arrow.
- **Objects:** Map > Gate > Entry (invisible, starts the race).
- **Test:** follow the arrow and walk in, or press JOIN RACE on the right. You line up with the other racers while the Husatron waits outside behind you. After 3, 2, 1 the clock runs from 4:00 to 0:00 and you're back in the safe zone.
- **Loading screen:** only shows when the game still has to load after 1.5 seconds. It has a bar with the real percentage and a SKIP button when it's full. The words "BRAINROT 5 GAMES" are `WORDS` at the top of ReplicatedFirst > Loading.
- **Roads:** there is a road before every valley but the first, with two lanes. Trucks keep coming on both, with a gap now and then. Before one comes out, you see its lights in the tunnel and hear it honk. A hit throws you 9 to 20 meters back, but you keep your brainrots. How fast and how far is in Shared > Trucks.
- **V.I.P rooms:** 41 of them, inside the walls of the valleys, with a gold door, a gold carpet and a big sign that sticks out over the track. The first is about 50 m after the start. Without the pass nobody gets in, and walking up to the door says so at most every 30 seconds. With it the doors open for you, the Husatron goes after another racer, and he leaves you alone for 10 seconds (`VipSeconds` in Shared > Config). Each room works once a race. In Studio, TEST > "V.I.P on/off" lets you look inside.
- **The first 3 minutes**, once per player, one thing at a time (Client > Opening, numbers in Shared > Config > `First`, `Glance` and `Opening`):
  1. You look up, and the big egg falls and crashes into your base. Hatch it, and Jinglini Monkini comes out ($6,000 a second, one per player, can't be traded or sold).
  2. The first race, 30 seconds: the Husatron comes right away, everything goes into slow motion, and you press Q (or tap HUSS) to send him flying. The slow motion waits 8 seconds for you and then husses by itself, so nobody gets stuck. Grab a brainrot and run home.
  3. Don Voltino runs over and throws you a free aura spark: a glowing ball that flies to you, circles around you and goes into you. Then a small meteor shower mutates Jinglini.
  4. The second race. You walk in and line up like always, 3, 2, 1, GO, and after 3.5 seconds of running everyone is teleported to Secret Valley for ten seconds: "A FANTASTIC SPAWNED IN THIS BIOME!" You see it from close up and run for it, but the Husatron always gets there first. You lose nothing.
  5. Back home a small bar at the top shows how much speed you need for it. An arrow leads to the Upgrades stand, where you buy your first speed.
  6. The arrow leads on to your basketball court ($30K). Once it's yours, a message says that it upgrades your huss and how much longer you huss now. Then Don Voltino comes over one last time and says "Good job! You're on your own now!" with confetti, and the 7-day prizes open. To add your own sound or picture there, put its number at `GoodbyeSound` or `GoodbyePicture` in Shared > Config.
- **The speech box:** Don Voltino says every step of it in one short line at the bottom of the screen (Client > Talk). After the opening he goes on with the rest, one thing at a time and only when you can pay for it, with the arrow at the real spot: leveling up a brainrot, strength, the backpack, then the index and rebirths. In your first long race he also explains power-ups, the bat and the ramps, each when it is in front of you. Each one stays until you've done it, for a minute at most. The words are in the LESSONS list of the Client script and in Client > Opening. **Test it:** TEST > "New player" starts over.
- **7-day prizes:** coins, Huss Juice, coins, the Bubblegum Trail, a Bonk Helmet, coins and the Party Base. Missing a day only pauses it. After day 7 it starts again, with coins instead of things you already have. A new day starts at midnight UTC. All of it is in Shared > Days. The gear also opens them.
- **Leaving early:** walk back over the green BACK TO BASE mat at the start. You keep what you carry, but get no prize money. The first racer back with at least one brainrot gets $10K, and the bots try for it too. The amount is `HomeBonus` in Shared > Config.
- **Sprint:** hold Shift (or the SPRINT button) to run faster, for as long as you like.
- **Bat:** from your third race on, click (or tap BAT) to swing. A racer you hit goes flying and drops up to 4 brainrots, and you can pick those up. Racers swing back at most 4 times in a race: you see the bat go up first, so you can run out of reach. If they hit you, you drop your newest brainrot right there. The Golden Bat reaches farther and is ready sooner. Numbers: `Bat` in Shared > Config.
- **Power-ups:** glowing things every 40 meters. Run into one: TURBO (5 seconds of very fast running), SHIELD (blocks one hit, 20 seconds), MAGNET (brainrots fly to you, 7 seconds) or GIANT BAT (hits everyone around you, 12 seconds). Numbers: `Powers` in Shared > Config.
- **Ramps:** three orange ramps before every road. Run over one and you jump over the trucks.
- **Special races:** from your fifth race on, about 1 of 5 is a GOLDEN RACE (a quarter of the brainrots are golden, 2x prizes), a MOON RACE (very high jumps) or a POWER PARTY (power-ups everywhere). TEST > "Special race" makes the next race one. The rules of all of this are in Server > Fun, what you see is in Client > FunView.
- **Huss:** press Q (or the round purple button with the basketball, which shows how many you have left) to shoot sideways and then run 1.7x faster for 2 seconds. Beginners have one per race. The button is gone when you have none left, and comes back in the next race. When the Husatron is close, it also sends him flying back about 19 meters, and the screen shakes a little. In a valley you're too slow for he doesn't fly as far.
- **Close calls:** he almost has you and you get away: that pays a tenth of a first prize for that distance, at most 3 times in a race. The numbers are in Shared > Config, under `Husatron`.
- **A rare one at home:** the first of each Legendary or Brainrot God you bring home, and every Secret and Fantastic, gets the whole screen for 3 seconds.
- **The next goal:** the results after a race end with a bar for what you're closest to: the next valley or your next rebirth (Shared > Goals).
- **Rare spawns:** about 1 of 30 races has a Secret (from valley 11 on) and 1 of 50 a Fantastic (from valley 18 on) waiting for you, with a glowing message. They stand in the farthest valley you can get into. Numbers: `Surprises` in Shared > Config.
- **Huss trainer:** your own basketball court in front of your base (Server > Trainer, Client > TrainerView). Only you see it. Its arrow shows once you have the money, and what floats over it hides when you are more than 10 meters away. It costs $30K of game money, and the first huss level comes with it. Just stand on it: you shoot hoops by yourself and your huss trains. Every huss level adds 0.2 seconds, and every fourth one adds a huss per race. Level 20 is the highest: 6 husses of 6 seconds. The court has 10 levels, each 1.8x faster with its own color. Numbers: `Huss` and `Trainer` in Shared > Config.
- **The x2 button:** the round purple button shows up on the court now and then. Tap it in time and your huss trains twice as fast for a while.
- **PLAY GAMES** shows up while you stand on the court: BAT DODGE, BRAINROT ROW, HUNGRY LOG (a snake), FIND PAIRS (memory) and BONK HIM (hit the Husatron, not the cloud). They pay coins, more for a better score, and sometimes an extra huss for the next race. The first 10 games a day pay (`GamePay` in Shared > Config). They are in Client > Arcade and CourtGames.
- **The huss sound** is the one you uploaded, and it stops after 1.9 seconds so it's over before the next huss. Its number is `HussSound`, near the top of Shared > Config. If Roblox can't load it, the game uses a free sound from Roblox's store. TEST > "Next huss sound" plays yours and 5 free ones, one by one.

## Stage 3: racers
- **Scripts:** Server > Racers. Client > Friends.
- **Test:** the other five are your Roblox friends, with names and avatars. With fewer than 5 friends there are fewer racers. Someone with no friends gets made-up racers.

## Stage 4: the Husatron
- **Scripts:** Server > Husatron. Numbers in Shared > Config > `Husatron`.
- **Test:** stand still in a race (not your first one). He bonks you, everything on your head is gone, and you fly 22 to 60 meters back. He always chases you, except after a V.I.P room. A bot never draws him away. Tapping a brainrot card tosses it, so you run lighter.
- **Too slow for a valley?** His speed fits the recommended speed of the valley you're in. With half of it he gets you within about 10 meters, with 80% after 20 to 30 meters, and with all of it you get through. The first valley is fair for everyone. Numbers: `Bands` and `TooSlow`.
- **To change his look or name:** his model is `MAKE.husatron` in Shared > Looks, his sounds are `Tung` and `Bonk` in Client > Sounds, and what he shouts is `Calls` in Config. His name is in the texts of Client > Hud and RaceView.

## Stage 5: carrying
- **Scripts:** Server > Race (checks each pick-up). Client > Stack. The sums are in Shared > Economy.
- **Test:** hold E next to a brainrot (on a phone, hold the button on the screen). Rarer ones take longer, from 0.35 to 1 second, and you move slowly while holding. The times are `HoldSeconds` in Shared > Config. You carry them over your head with both arms, and new ones fly onto the pile. Pick up several: the pile swings and grows, kilos go up, speed goes down right away. You start with room for 3.

- **Timers:** the red clock over each brainrot on the track counts down 25 to 60 seconds. At zero it leaves and another one takes its place, but never while you're picking it up. The times are `PickupLasts` in Shared > Config.

## Stage 6: the 100 brainrots
- **Scripts:** Shared > Brainrots (name, rarity, income, weight, home valley), Looks and MoreLooks (their models). Chances per valley are in Zones.
- **Homes:** every brainrot lives in one valley, 3 to 5 in each. When you find a brainrot, it's usually one from that valley, and sometimes a visitor from an earlier one. `AtHome` in Shared > Config sets how often.
- **Test:** open INDEX. The valleys are on the left, and each has its own page. The ones you found dance, and jump when you tap them. The others are dark shapes with a question mark. Find every brainrot of a valley and you earn 2% more money forever (`PageBonus` in Shared > Config). TEST > "6 brainrots" gives one of each rarity.

## Stage 7: money and upgrades
- **Scripts:** Server > Shop, Sessions. Prices in Shared > Config.
- **Test:** after a race, walk into the green COLLECT ZONE. The brainrots stand in your base and money shows on the green pads. Step on a pad to take it. Press SPEED or STRENGTH on the right, or stand on the circle at a shop's counter and hold E (on a phone, hold the button on the screen), to buy +1, +5 or +10. Speed and strength have no maximum; the backpack stops at 5 brainrots. The speed number climbs into the thousands, while your real running speed grows much more slowly, so you can still steer. Later levels add more to the number than the first ones. `SpeedCurve` in Config sets how big the numbers get, and `RunPower` how much of it you feel. After changing them, change `speed` in Zones too.
- **Speed and strength** stand side by side at the bottom left, each with a plus. Three races without buying one, with enough money for it, and an arrow leads to that shop. Brainrots from farther valleys are heavier, so strength keeps helping: 5 more levels are always felt.
- **Aura sparks:** Don Voltino walks around the safe zone with the next one you can get in his hand. A new one flies to you as a ball in its own color (Client > AuraBall and VoltView), and your aura comes on when it lands. The first spark is free, the others cost game money. They make you run faster and lightning jumps off you, softly, without flashing the screen. There are 14, and 8 of them have a shape of their own: ice, a wave, petals, coins, comets, a dragon, planets, and one angel and one devil wing (Client > AuraStyles). Names, prices and speeds are in Shared > Auras.
- **Leveling up brainrots:** tap Plot on the right side of the screen and pick a brainrot. Each level earns 1.5 times more.

- **Item shop:** the stand beside the Fuse Machine, and everything in it costs game money. New stock comes at midnight UTC for everyone, and each player can buy 1 or 2 of each a day. Prices follow the most money a second you ever made, so they stay expensive. Every fourth day there is a rare item: the Fire, Frost, Slime or Rainbow Trail, or the Rainbow Base. The Base Skins card there opens the looks for your base. RESTOCK fills up the same items again for Robux; nothing in it is random. Each of those comes back after 20 days. All of it is in Shared > Stock.
- **The limited brainrot:** Cristallino Supremo stands on his own gold spot and makes $300M a second. Only 10 will ever exist, in all servers together. While someone has Roblox's payment window open, one is put aside for them, so nobody should pay for one that's gone. It can be traded but not sold, and never disappears to make room. The rules are in Server > Limited.
- **The wheel**, next to the strength stand: one free spin a day, and more for Robux. The board beside it shows every chance, and each part of the wheel shows its picture and its chance. The eight parts are equally wide, so go by the numbers. 1% is a brainrot. Prizes are in Shared > Spins, the rules in Server > Wheel.
- **Lucky blocks:** at the top of the SHOP, with the button and all five chances on one card. It falls into your base and you hold E to open it.
- **Weekly themes:** Lava, Ice, Candy and Galaxy change the wheel and the lucky block together, every Monday at midnight UTC. A block keeps the theme of the week you bought it in. To add a theme, copy one in Shared > Themes and change it. What comes out of the wheel and the blocks can't be traded.
- **Disasters:** one every 15 minutes (at :00, :15, :30 and :45), for 60 seconds, with a countdown on the big wooden sign. Several can be on at once if you start them yourself. The squares at the bottom right only show while they are on, each with its picture and the time left. It mutates some brainrots on the track and at least one in every base:

| Disaster | Mutation | Money | How often |
| --- | --- | --- | --- |
| Rain | Soaked | 1.5x | 12% |
| Sandstorm | Sandy | 1.6x | 9% |
| Tornado | Windy | 1.75x | 9% |
| Fog | Foggy | 1.8x | 8% |
| Blizzard | Frozen | 2x | 8% |
| Slime rain | Slimy | 2.1x | 7% |
| Bubble storm | Bubbly | 2.2x | 6% |
| Candy rain | Sugary | 2.3x | 6% |
| Petal storm | Blossom | 2.4x | 5% |
| Volcano | Lava | 2.5x | 6% |
| Thunderstorm | Charged | 2.75x | 5% |
| Meteor shower | Cosmic | 3x | 4% |
| Rainbow rain | Rainbow | 3.25x | 4% |
| Gold rain | Golden | 3.5x | 3% |
| Eclipse | Shadow | 3.75x | 2% |
| Northern lights | Aurora | 4x | 2% |
| Ghost night | Ghostly | 4.25x | 2% |
| Husatron storm | Huss | 5x | 1.3% |
| Black hole | Void | 6x | 0.7% |

  A better mutation can replace a worse one, never the other way. They stay through carrying, saving, levels and rebirths, and the dots on a card in the INDEX show which ones you had. TEST > "Next disaster" plays them one by one. Numbers are in Shared > Storms, the rules in Server > Weather, and what falls from the sky in Client > StormView.

- **Traits:** 1 of 10 brainrots you pick up gets one from the Husatron. It wears something for it, such as sunglasses or a crown, and earns more, on top of any mutation. They are in Shared > Traits:

| Trait | Money | How often, of all traits |
| --- | --- | --- |
| Cool | 1.5x | 24.0% |
| Party | 1.5x | 22.0% |
| Chef | 1.75x | 16.0% |
| Cowboy | 2x | 12.0% |
| Bonked | 2.25x | 9.0% |
| Wizard | 2.5x | 7.0% |
| Rich | 3x | 5.0% |
| Angel | 3.5x | 3.0% |
| Royal | 4x | 1.5% |
| Sahur | 5x | 0.5% |

## Stage 8: screen and animations
- **Scripts:** Client > Hud, Panels, Ui, Rig, Displays, Sounds.
- **Animations:** every brainrot does its own little act every few seconds, in bases and in races. They are in Client > Acts: `List` says who does what, `Things` what flies.
- **HUSS button:** on phones it is a round button with a little guy running, on computers a small "Press Q to Huss" (Client > Round and Hud).
- **Test:** press every button. The **gear** next to Roblox's chat button opens the settings: sound, and **Slow Mode**, which makes you walk at a normal speed around the bases. **Friend Boost** at the bottom left is 10% more money for every Roblox friend in your server, up to 50% (Server > Party). In Studio's Device Emulator, pick a phone: there's a SPRINT button, a HUSS button and a button to hold for picking up.

- **Shop and Rebirth** have the look of your picture. The names, prices, pictures and colors of shop items are in Shared > Items.
- **The drawn pictures** in the menus are two pictures you uploaded to Roblox. Their numbers are `Pictures.Ids` in Shared > Pictures, and the drawings are in `art/pictures`. If a number is 0, small 3D models show instead.
- **Boosts:** Huss Juice is 1.5x speed and the Golden Bat 2x money, for 10 minutes each. They only count down while you play, and buying again adds time. A Bonk Helmet keeps your brainrots through 3 bonks, but you still get thrown back. Try them with TEST > "Huss Pack".

## Your creator panel
- **Scripts:** Server > Creator, Client > CreatorPanel.
- **Who gets it:** only the account that owns the game on Roblox, or the owner of the group if a group owns it. The server checks that for every press, so cheaters can't use it. To let someone else in, put their user id in `Creators` in Shared > Config. In Studio everybody has it, so you can test it.
- **GIVE:** pick a player or EVERYONE HERE, type a number (10, 5k and 2m work) and press what they get: speed, strength, money, husses, lucky blocks or a Huss Pack. For a brainrot, type its name or a rarity. Limited ones and prizes can't be given, and given money doesn't count on the boards.
- **EVENTS:** as many disasters at once as you like (press one again to stop it, or STOP ALL DISASTERS), 2x money for 10 minutes, a Secret or Fantastic in everyone's next race, or a special race for everyone. The switch at the top sends it to this server or to all of them.
- **MESSAGE:** shows on every screen, up to 150 letters: in your server at once, then in all others. Studio has no other servers, so there you only see it yourself. It goes through Roblox's text filter first, as Roblox asks for.
- **Badge:** [CREATOR] stands in gold before your name in the chat.
- **Leaderboard:** Roblox's own list at the top right shows Speed first, then Money/s.

## Stage 9: saving, rebirths
- **Scripts:** Server > Saves, Data, Boards, Store.
- **Test saving:** publish first, then turn on Game Settings > Security > **Enable Studio Access to API Services**. Play, stop, and play again.
- **Weekly top 10:** the Money / Second and Speed boards take turns with these two, for the most money and the most brainrots brought home. The top 10 of each get its brainrot, Banconotto Milionario or Trofeone Campionino ($6M a second, can't be traded). A week ends on Monday at midnight UTC, and the prizes come about 5 minutes later, or on the next visit. Money from Robux doesn't count, and nothing you do in Studio does. The rules are in Server > Weekly.
- **Test rebirths:** TEST > "Rebirth".

## Stage 10: testing
- The code comes with 1,512 automatic checks: `python3 tests/run.py`. They play the real scripts in a small imitation of Roblox, so they can't show everything.
- In Studio, open View > Output. Send any red text to Claude.

# Publish

1. **File > Publish to Roblox As...** and make a **new** game. Don't pick Anime Aura Trainer, or it gets replaced.
2. In the game's settings, set the **maximum players to 4**. There are 4 bases.
3. Upload `art/icon.png`, and `art/thumbnail-main.png` (yours) as the first thumbnail. The other three can go after it.
4. Fill in the content questionnaire in the [Creator Dashboard](https://create.roblox.com/dashboard/creations). Say **yes** to paid random items: wheel spins, lucky blocks, luck boosts and Jingle Eggs cost Robux and are random, and the Fuse Machine counts too, because its game money can be bought with Robux. Say that there is mild cartoon violence too, because of the bats. The chances of spins, blocks and eggs are shown before buying, and players in places where Roblox doesn't allow them can only use the free spin. You can see that with Studio's Test > Player Emulator. The rules are at https://create.roblox.com/docs/production/monetization/paid-random-items. Players can trade other brainrots with each other.
5. **Before the game goes public**, create these for Robux and put their numbers in Shared > Items, or send them to Claude. Until then the buttons show, but pressing one only says it isn't on sale yet and charges nothing.

| Type | Name | Suggested price |
| --- | --- | --- |
| Pass, done and in the game | 2x Money | 149 |
| Pass, done and in the game | Turbo Shoes (15% faster) | 99 |
| Pass, done and in the game | Giant Backpack (carry 2 more) | 99 |
| Pass, done and in the game | V.I.P (the V.I.P rooms) | 149 |
| Developer product | Cristallino Supremo (only 10) | 199 |
| Developer product | Wheel Spin (one more spin) | 25 |
| Developer product | Lucky Block (one block) | 49 |
| Developer product | 1 Jingle Egg | 59 |
| Developer product | 3 Jingle Eggs | 149 |
| Developer product | 10 Jingle Eggs | 479 |
| Developer product | 50 Jingle Eggs | 2,099 |
| Developer product | Huss Juice (1.5x speed, 10 minutes) | 49 |
| Developer product | Bonk Helmet (3 bonks) | 59 |
| Developer product | 5-Minute Helmet (no bonk takes your eggs, also the reward for an ad) | 29 |
| Developer product | Golden Bat (2x money, 10 minutes) | 49 |
| Developer product | Huss Pack (all three) | 119 |
| Developer product | Restock (fills up the item shop for that player) | 49 |
| Developer product | Money Truck (30 minutes of income) | 39 |
| Developer product | Speed Boost (2,000 or 20% more speed, whichever is more, kept after a rebirth) | 179 |
| Developer product | Strength Boost (2,000 or 20% more strength, whichever is more, kept after a rebirth) | 179 |

**Updating later:** open the new file, then File > Publish to Roblox As... and pick this same game. Progress is kept. Changes made by hand in Studio are lost with a new file, so tell Claude about them.
