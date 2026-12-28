# Launch checklist

## 1. Test
Open the `.rbxl` file in Roblox Studio on a computer and press **Play**. Any red text in the Output window is a problem worth sending to Claude.
To try a match with two people, use Studio's local server test with 2 players.
To try things that need lots of aura, open **SHOP > FREE PRIZES** and enter the code `TEST`. Each use gives 1,000 aura and 5,000 Ryo. `TESTGYM` gives 1,000 strength and 1,000 stamina. The TEST button on the left opens a menu with more shortcuts. All of this only works inside Studio, never in the published game, and nothing you do while testing is saved.

## 2. Publish
**File > Publish to Roblox**. Progress, leaderboards and purchases only work in a published game.
To save progress while testing in Studio, also turn on **Game Settings > Security > Enable Studio Access to API Services**.

## 3. Turn on Robux items
In the [Creator Dashboard](https://create.roblox.com/dashboard/creations), open the game's monetization pages and create these. Each one gets an id number. Put the numbers in `src/shared/Items.luau`. Items without an id stay hidden from players.

| Type | Name | Suggested price |
| --- | --- | --- |
| Pass | VIP | 149 |
| Pass | Starter Bundle | 15 |
| Pass | Hero Bundle | 249 |
| Pass | 2x Strength | 10 |
| Pass | 2x Stamina | 10 |
| Pass | 2x Aura | 5 |
| Pass | 4x Aura | 10 |
| Pass | 8x Aura | 20 |
| Pass | 2x Ryo | 5 |
| Pass | 2x Keys | 5 |
| Pass | Auto Train | 79 |
| Pass | Nova Spirit | 79 |
| Pass | Bigger Jar | 25 |
| Developer product | 2x Everything (15 min) | 19 |
| Developer product | 500 Ryo | 9 |
| Developer product | 2,500 Ryo | 39 |
| Developer product | Mythic Crate | 49 |
| Developer product | 1 Extra Spin | 9 |
| Developer product | 5 Extra Spins | 35 |

The ids of all 13 passes and 6 developer products are already saved in the code. The game shows the price you set on Roblox, and an item that's off sale says NOT ON SALE YET.

The aura button on the main screen offers 2x, then 4x, then 8x. Each one replaces the one before it, so 8x means 8 times in total. 2x Ryo and 2x Keys show up next to it once a player owns 2x Aura. A button goes away when there's nothing left to buy.

Spirit Crates (Ryo, which Robux can buy), Mythic Crates and extra wheel spins (Robux) are [paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items). The game shows every prize and its chance before you open one, and turns them off for players Roblox says can't buy them. The 2x Keys pass is hidden from those players too, because keys open crates. Say yes to paid random items in the content questionnaire.

The first thing a player buys each week, whatever it costs, also brings a limited thank-you spirit. There are no prizes for spending the most.

Ryo bought with Robux, and the extra from the 2x Ryo pass, doesn't count on the Ryo leaderboard.

**The easy way:** send the id numbers to Claude in the project. They get saved in the code, so every new file has them.

If you have a Roblox group (community), its number goes in `GroupId` at the top of the same file. Members then get 10% more Ryo. Until it's set, players don't see anything about it. Check Roblox's current rules on group rewards before you advertise it.

## 4. Update a published game
Players keep all their progress. It's saved by Roblox under your game, not inside the file.
1. Open the new `.rbxl` file in Studio.
2. **File > Publish to Roblox As...**, then pick your existing game and its start place. Don't make a new game, because a new one starts everybody from zero.
3. In the Creator Dashboard, restart the servers for updates, so players move to the new version.

Two things to know:
- A new file replaces everything in the game. If you change something by hand in Studio, tell Claude, or the next file won't have it.
- Pass and product ids must be in `src/shared/Items.luau`, or the next file hides those items again.

Try a new file with a friend or a second account before a busy time. The Creator Dashboard keeps older versions of your place, so you can go back.

Some numbers can change without a new file. In the Creator Dashboard, under **Configs**, add `AuraTimes`, `StrengthTimes`, `StaminaTimes` or `RyoTimes`. For example, `AuraTimes` at 2 makes all aura count double for a weekend. Set it back to 1 afterwards.

## 5. Who can play
Roblox's rules as of December 2026, from [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select). Check the page, because they change.
- The account owner needs an age check, and the game needs its content questionnaire filled in. The game then opens to age-checked players 16 and over.
- Reaching players under 16 also needs 2-step verification, a refundable fee or an active Roblox Plus or Premium subscription for two months in a row, and enough engaged players in a trial period.

## 6. Get players
- Upload an icon and thumbnails from the `art` folder. There is one icon and four thumbnails. Roblox recommends games partly by how many people play after seeing them.
- Put the codes in the description: `RELEASE`, `AURA`, `SKY`.
- Set the genre in the game's settings, so the right players find it.
- Look at **Analytics** once a week. The first steps of new players are counted there (joined, first power, end of the tour, first rebirth). If many stop at one step, tell Claude which.
- The number to watch is how many new players come back the next day (D1 retention).
- Ads work best once players stay. Start small.
- Update every week or two. Return visits and time played also count toward [recommendations](https://create.roblox.com/docs/production/promotion/discovery).

## Reading feedback

Players leave feedback with **LEAVE FEEDBACK** in the game's settings, which opens Roblox's own form. Read it on the Creator Dashboard: open the game, then **Audience > Feedback**. You can't send feedback on your own game, so ask a friend to try the button.

## Sounds

The music is six phonk tracks from the Creator Store. If a track is silent, or you want others: in Studio open **Toolbox > Creator Store > Audio**, search `phonk`, right-click a track and choose **Copy Asset ID**. Put the numbers in `Music` in `src/shared/Config.luau`. `PhonkHit`, just below it, takes your own sound for popping a bubble in the gym.
