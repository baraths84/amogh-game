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
| Pass | 2x Strength | 10 |
| Pass | 2x Stamina | 10 |
| Pass | 2x Aura | 5 |
| Pass | 4x Aura | 10 |
| Pass | 8x Aura | 20 |
| Pass | 16x Aura | 40 |
| Pass | 2x Ryo | 5 |
| Pass | 4x Ryo | 10 |
| Pass | 8x Ryo | 20 |
| Pass | 16x Ryo | 40 |
| Pass | 2x Keys | 5 |
| Pass | 4x Keys | 10 |
| Pass | 8x Keys | 20 |
| Pass | 16x Keys | 40 |
| Pass | Auto Train | 79 |
| Pass | Nova Spirit | 79 |
| Developer product | 2x Everything (15 min) | 19 |
| Developer product | 500 Ryo | 9 |
| Developer product | 2,500 Ryo | 39 |
| Developer product | Mythic Crate | 49 |

Each Aura, Ryo and Keys pass replaces the one before it, and the game only offers the next one. Ryo and Keys are offered on the main screen once a player owns 2x Aura.

Spirit Crates (Ryo, which Robux can buy) and Mythic Crates (Robux) are [paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items). The game shows every prize and its chance before you open one, and turns both off for players Roblox says can't buy them. The Keys passes are hidden from those players too, because keys open crates. Say yes to paid random items in the content questionnaire.

Ryo bought with Robux, and the extra from the Ryo passes, doesn't count on the Ryo leaderboard.

## 4. Who can play
Roblox's rules as of December 2026, from [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select). Check the page, because they change.
- The account owner needs an age check, and the game needs its content questionnaire filled in. The game then opens to age-checked players 16 and over.
- Reaching players under 16 also needs 2-step verification, a refundable fee or an active Roblox Plus or Premium subscription for two months in a row, and enough engaged players in a trial period.

## 5. Get players
- Make a bright icon and thumbnails. Roblox recommends games partly by how many people play after seeing them.
- Put the codes in the description: `RELEASE`, `AURA`, `SKY`.
- Update often. Return visits and time played also count toward [recommendations](https://create.roblox.com/docs/production/promotion/discovery).

## Sounds

The music is six phonk tracks from the Creator Store. If a track is silent, or you want others: in Studio open **Toolbox > Creator Store > Audio**, search `phonk`, right-click a track and choose **Copy Asset ID**. Put the numbers in `Music` in `src/shared/Config.luau`. `PhonkHit`, just below it, takes your own sound for popping a bubble in the gym.
