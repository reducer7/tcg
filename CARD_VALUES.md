# Valuing Cards

## Pricing Booster Packs
Proposed booster pack prices
Series	Pack price	Expected resale	Return
A	$5	$3.75	75%
B	$8	$6.16	77%
C	$13	$10.27	79%
D	$21	$17.01	81%
E	$34	$28.22	83%
F	$55	$46.75	85%
G	$89	$77.43	87%
H	$144	$128.16	89%
I	$233	$212.03	91%
J	$377	$350.61	93%
K	$610	$579.50	95%
L	$987	$957.39	97%
M	$1,597	$1,581.03	99%

## Booster Pack Types

All types:
- A pack holds at least one Rare or higher card while there is one to give.
- Prices are the series pack price times the multiplier, rounded up to whole dollars. Floor values do not change.
- A bought pack's cards are chosen and reserved at purchase.
- A type sells out when no card it may hold is left. The last pack is topped up with blanks.

### NPC Set
Available only to NPCs.

NPCs get the the basic draw - which is 10 random cards with at least one rare or later card.

No price multiplier.

### Standard
Available at all times.

Never contains the negative cards - redraw. If a 10 pack cannot be made with positive cards, insert blanks (zero value cards).

Price multiplier 0.8x

### Light
Available at all times.

Never contains the negative cards - redraw. If a 10 pack cannot be made with positive cards, insert blanks (zero value cards).

The set is drawn twice from the remaining positive cards as per normal rules, and the most valuable set becomes the booster.

Price multiplier 1.25x

### Premium Holo
Available at all times.

The set is drawn two times from all remaning cards. The set with the most positive non-standard cards or most value in a tie becomes the booster.

Price multiplier 1.5x

### Special Pastel
Only available on Fridays (ordered on Friday, delivered Saturday).

The set is drawn three times from all remaning cards. The set with the most positive non-standard cards or most value in a tie becomes the booster.

Price multiplier 1.8x

### Rare Gold
Only available on when triggered

The set is drawn four times from all remaning cards. The set with the highest value wins. Any set with a gold card trumps and becomes the booster set.

Price multiplier 3x

### Noir
Only available when triggered.

The set is drawn three times from all remaining cards. The set with the most negative cards wins. Every set must contain one negative card - redraw if it does not.

Price multipler 2x

## Card Values
As there are 10 cards in a booster pack, and the expected resale is $3.75 (standard draw), this means series A common cards have no value in the cents. However - since we don't trade in cents, the only way to get value is to sell a bunde that makes at least $1.

per series:
series value = (booster pack price) * (total cards in series) / (cards in booster pack) 
rarity group value = (series value) / (number of rarity groups)
rarity card value = (rarity group value) / (number of cards of that rarity)
base rarity card value = (rarity card value) * (expected resale return)  

Worked example, assuming there are 350 common cards (490 / 1.4)
Series A:
series value = (5) * (490) / (10)
            = 245
rarity group value = (245) / (7)
            = 35
For common in series A:
rarity card value = (35) / (350)
           = 0.1
base rarity card value = (0.1) * (0.75)  
           = 0.08 (2dp - round UP)
meaning, needs to be sold in at least groups of 13 (rounds up to nearest whole no.) for a dollar
For a rare card in series A:
rarity card value = (35) / (98)
           = 0.357 (3dp)
base rarity card value = (0.357) * (0.75)  
           = 0.27 (2dp - round UP)
meaning, needs to be sold in at least groups of 4 (rounds up to nearest whole no.) for a dollar

Cards can ALWAYS be sold to Card S Mart for the base rarity card value. It creates a FLOOR. 

## Market Values
Cards trade between the player and NPC traders nightly.

Cards cannot trade for less than the FLOOR price (since Card S Mart buys them and recycles them)

Cards sold to Card S Mart as the FLOOR buyer are recycled (as above).

## NPC behaviour

NPCs start with $50, and are given $X per day to a maximum of 100 days. After which, they trade with remaining funds. 

NPCs randomly choose which cards to trade based on personalities below. 

| NPC | Personality | Trading Behaviour | Quirk | Daily Add |
|---|---|---|---|
| Marty | The Bargain Hunter | Lowballs everything. Buys in bulk and rarely pays above 65% of market value. | Always claims he's doing you a favour. | $10 |
| Grimey | The Collector | Pays premiums for missing cards in her collection. Almost never sells anything. | Occasionally asks for cards that shouldn't exist. | $12 |
| Specsie | The Gambler | Makes unpredictable offers, sometimes wildly above market value. | Will occasionally bet his entire inventory on one trade. | $10 |
| Lokso | The Trend Chaser | Buys whatever is currently popular, driving temporary price spikes. | Changes their favourite series almost daily. | $60 |
| Atticus | The Traditionalist | Prefers Standards and older series. Dislikes flashy finishes. | Refuses to acknowledge cursed cards. | $100 |
| Verconia | The Speculator | Hoards scarce cards and sells when supply drops. | Somehow knows when particular cards are about to become rare. | $60 |
| Michaelangelo | The Desperate Seller | Frequently needs cash and accepts below-market offers. | His financial situation deteriorates over time. | $20 |
| Stix | The Occultist | Pays enormous premiums for Cursed, Double Cursed and Deep Black finishes. | Sometimes offers strange objects instead of money. | $120 |
| Penny Post | The Completionist | Collects entire series and pays extra for the final missing cards. | Becomes increasingly obsessive as sets near completion. | $70 |
| Mr. Thirteen | The Unknown | Trades rarely, with offers that appear economically irrational. Sells anything back unless it is a negative card type | Sometimes possesses cards that haven't been released. | $120 |

## NPC purchase profiles

| NPC | A-C | D-F | G-I | J-K | L-M | Save Chance |
|---|---:|---:|---:|---:|---:|---:|
| Marty | 65% | 25% | 8% | 2% | 0% | 10% |
| Grimey | 30% | 30% | 25% | 10% | 5% | 45% |
| Specsie | 35% | 25% | 20% | 15% | 5% | 15% |
| Lokso | 20% | 30% | 30% | 15% | 5% | 20% |
| Atticus | 45% | 35% | 15% | 5% | 0% | 25% |
| Verconia | 10% | 20% | 35% | 25% | 10% | 65% |
| Michaelangelo | 75% | 20% | 5% | 0% | 0% | 5% |
| Stix | 10% | 15% | 25% | 30% | 20% | 60% |
| Penny Post | 25% | 30% | 25% | 15% | 5% | 40% |
| Mr. Thirteen | 0% | 10% | 20% | 25% | 45% | 75% |

### NPC daily
1. Add the NPC's daily income to their cash balance.
2. Roll against their saving probability.
3. If saving, purchase nothing.
4. Otherwise, select a preferred price band using their weights.
5. Select a series within that band.
6. Check whether they can afford the pack.
7. If not, choose an affordable alternative or save (another save test)
8. Purchase up to the one-pack daily limit for NPCs

## Market Research
Only cards that go on sale ownership become known to the player in market research. 
Player can see NPCs estimated sets - but only if they card was obtained on the open market
NPCs that sell back to Card S Mart at the floor are unknown.

## Selling Cards

The players and NPC can always sell cards to Card-S-Mart for tthe FLOOR price. 

Sales are finalised overnight.

The player sells these in the PC.

They can be selected from the binder (mark/unmark for sale) to auto pop the sale list, or sell dupes will auto populate a list to sell all dupes. Also available as an option in the binder.

On the PC the sale list: it's a scrollable list sortable by floor price, name or series. A checkmark next to cards to be sold.

Cards checked overnight are sold, and the sale is recorded in the ledger. Funds appear automatically.

Sold cards become part of  Card-S-Marts stock.


## Trading/Sell/Buy with NPCS
TBA



