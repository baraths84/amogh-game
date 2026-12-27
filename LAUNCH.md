# Launch checklist

## 1. Test
Open the `.rbxl` file in Roblox Studio on a computer and press **Play**. Any red text in the Output window is a problem worth sending to Claude.
To try a match with two people, use Studio's local server test with 2 players.

## 2. Publish
**File > Publish to Roblox**. Progress, leaderboards and purchases only work in a published game.
To save progress while testing in Studio, also turn on **Game Settings > Security > Enable Studio Access to API Services**.

## 3. Turn on Robux items
In the [Creator Dashboard](https://create.roblox.com/dashboard/creations), open the game's monetization pages and create these. Each one gets an id number. Put the numbers in `src/shared/Items.luau`. Items without an id stay hidden from players.

| Type | Name | Suggested price |
| --- | --- | --- |
| Pass | VIP | 299 |
| Pass | 2x Strength | 199 |
| Pass | 2x Stamina | 199 |
| Pass | 2x Aura | 349 |
| Pass | Auto Train | 149 |
| Developer product | 2x Everything (15 min) | 49 |
| Developer product | 500 Cash | 49 |
| Developer product | 2,500 Cash | 199 |

Nothing for sale is random, so Roblox's rules for paid random items don't apply. Cash bought with Robux doesn't count on the cash leaderboard.

## 4. Who can play
Roblox's rules as of December 2026, from [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select). Check the page, because they change.
- The account owner needs an age check, and the game needs its content questionnaire filled in. The game then opens to age-checked players 16 and over.
- Reaching players under 16 also needs 2-step verification, a refundable fee or an active Roblox Plus or Premium subscription for two months in a row, and enough engaged players in a trial period.

## 5. Get players
- Make a bright icon and thumbnails. Roblox recommends games partly by how many people play after seeing them.
- Put the codes in the description: `RELEASE`, `AURA`, `DOWNTOWN`.
- Update often. Return visits and time played also count toward [recommendations](https://create.roblox.com/docs/production/promotion/discovery).
