# Open market

**Market (Buy/Sell)** on the computer. The other collectors and you offer cards
for sale and bid for cards. Nothing changes hands until overnight.

## What you can do

| Tab | What it does |
| --- | --- |
| For sale | Buy a card at the asking price. The money is set aside and you can undo until you sleep. |
| Wanted | Sell a card you hold to someone bidding for it. |
| Sell a card | Ask your own price for a card (minimum $1). |
| Make a bid | Pick series, card and finish, and name a price. |
| My offers | Answer counter offers, and withdraw your asks and bids. |

Your asks and bids stand for 7 nights. An NPC may take one, ignore it or make a
counter offer, which lasts for that day only. Completed deals are listed under
Orders → Trades. Research shows recent sales and the cards the market has seen
each NPC get.

Cards you sell here fetch what someone will pay. Card - S - Mart (its Sell screen)
still buys anything at floor value.

## Price charts

**Chart** on any open market row opens that card and finish's prices by day; on
**Make a bid** it charts whichever card is picked. **Close chart** or Escape goes
back.

* **Price line** - the last open market sale, or the floor until there has been
  one. Bids and offers never move it, and neither do sales to Card - S - Mart.
* **Floor** - always drawn as a dashed ghost line.
* **Markers** - a dot for each sale, and a triangle on the day each bid
  (pointing up) or offer (pointing down) was made, counter offers included. They
  stay after the bid or offer has gone. One far above the rest is pinned to the
  top of the chart.

Sales from older saves are charted, but their past bids and offers were not kept.

## Prices

* **Floor** - from [CARD_VALUES.md](CARD_VALUES.md). Everyone knows it.
* **Minimum** - no trade happens below $1, or below the floor if that is higher.
* **Guide** - floor × (1 + premium). This is what everyone reckons a card is
  worth.
* **Premium** - from what the market has seen, not from how many cards exist:
  4% for each day since that series, card and finish was last seen (up to 50
  days), plus 50% if it has never been seen.

NPCs bid low and open with high asking prices; now and then an ask is 4-12 times
what they would take. Mr. Thirteen alone knows how many of a negative card
(mascara rain, black mould, cursed and so on) Card - S - Mart still has, pays
accordingly, and never sells one.

## The collectors

All start with $50 and are paid daily for the first 100 days, then live on what
they have. Each night they may buy one NPC booster from the same supply as you,
keep what they like and list the rest.

| Name | A day | How they deal |
| --- | --- | --- |
| Marty | $10 | Cautious: bids low, sells readily, keeps $60 back |
| Grimey | $12 | Wants one of each, overpays, asks the earth and keeps almost everything |
| Specsie | $10 | Erratic, sometimes all in, sells cheaply |
| Lokso | $60 | Chases whatever is hot, overpays, sells cheaply |
| Atticus | $100 | Completes early series in positive finishes |
| Verconia | $60 | Saves up for the rare finishes |
| Michaelangelo | $20 | Cheap packs, sells everything cheaply, and has bills that keep rising |
| Stix | $120 | Hunts cursed and deep black cards |
| Penny Post | $70 | Completes a favourite series |
| Mr. Thirteen | $120 | Wants negative cards at almost any price |

Michaelangelo's bills start on day 6 at $1 a day and rise by $1 every 5 days.

### Going bust

After pay stops, an NPC with less than $5 is bust, and stays bust. They buy
nothing more, and offer everything they have at rock bottom prices (40% of
guide). This is the time to pick up bargains.

## Balance

Run the collectors against one another, without a player:

```
godot --headless --path . --script res://tests/market_sim.gd -- 200 10
```

The numbers are days and seeds. Over 10 runs of 200 days:

| Name | Bust | Cash | Cards (floor value) | Sold | Bought |
| --- | --- | --- | --- | --- | --- |
| Marty | 0/10 | $257 | $596 | 101 | 15 |
| Grimey | 10/10 | $863 | $0 | 19 | 166 |
| Specsie | 10/10 | $522 | $0 | 112 | 231 |
| Lokso | 9/10 | $4062 | $929 | 144 | 85 |
| Atticus | 0/10 | $3942 | $4356 | 60 | 21 |
| Verconia | 0/10 | $150 | $5140 | 23 | 20 |
| Michaelangelo | 10/10 | $0 | $0 | 177 | 1 |
| Stix | 0/10 | $422 | $8696 | 49 | 41 |
| Penny Post | 0/10 | $99 | $6212 | 46 | 24 |
| Mr. Thirteen | 9/10 | $1082 | $9226 | 0 | 126 |

Cash, cards and trades are averages per run. A run sees about 750 sales with a
median price of $4. Bust collectors can end with cash, raised by selling up
after they went bust. The tuning numbers are `TRAITS` and `BILLS_EVERY` in
[collector_market.gd](scripts/market/collector_market.gd).
