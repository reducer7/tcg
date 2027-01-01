# Holo Dread: Finite Card Universe and Market Simulation

## 1. Objective

Implement a procedurally generated, finite trading-card universe for Holo Dread Story Mode.

Each new Story Mode playthrough generates a unique universe of physical cards.

The total population, individual card identities, finishes and scarcity are established during game initialization.

The universe must remain persistent throughout that playthrough.

The system should support a simulated collector marketplace in which cards are gradually discovered, traded, collected and sold.

**Core principle: Cards are created once. Ownership and availability change over time.**

## 2. Card Universe

Generate the following combinations:

- Series: A through M (13 series)
- Types: 1 through 13 (13 types)
- Total base card identities: 169
- Finishes: 16

Each series/type combination receives its own independently generated population of every finish.

For example:

- A-01 Standard
- A-01 Foil
- A-01 Holo
- A-01 Gold
- A-01 Deep Black
- A-02 Standard
- B-01 Standard

Each card/finish combination has a finite number of physical copies.

## 3. Finish Distribution

| Finish | Mean copies | Variation | Type |
|---|---:|---:|---:|
| Standard | 200 | ±10 | Positive |
| Foil | 20 | ±10 | Positive |
| Holo | 20 | ±10 | Positive |
| Cosmos | 20 | ±10 | Positive |
| Cracked Ice | 15 | ±5 | Positive |
| Reverse Holo | 15 | ±5 | Positive |
| Rainbow | 6 | ±3 | Positive |
| Gold | 2 | ±1 | Positive |
| B+W | 10 | ±5 | Negative |
| Misprint | 10 | ±5 |  Negative |
| Dot Matrix | 10 | ±5 |  Negative |
| Black Mould | 10 | ±5 |  Negative |
| Cursed | 5 | ±2 |  Negative |
| Mascara Rain | 5 | ±2 |  Negative |
| Double Cursed | 1 | Fixed | Negative |
| Deep Black | 1 | Fixed | Negative |
| Blank | x | Varaible | None |

Blank cards are fillers when a 10 pack cannot be made up from the remaining cards. They have no value and are discarded.

### Generation rules

1. Use a bounded normal distribution centred on the specified mean.
2. Interpret ± values as hard bounds, not standard deviations.
3. Round generated quantities to whole numbers.
4. Enforce a minimum of one copy per finish.
5. Double Cursed and Deep Black always receive exactly one copy per series/type combination.
6. Generate quantities independently for each series/type/finish combination.
7. Store the universe generation seed for reproducibility.

Expected universe size: approximately 59,150 physical cards.

The actual population will vary between playthroughs.

## 4. Physical Card Identity

Every physical card must have a unique identifier.

Store at least:

- Physical card ID
- Series
- Type
- Finish
- Current owner
- Current location or inventory
- Discovery status
- Condition
- Acquisition history

Cards must never be duplicated accidentally.

Ownership transfers must preserve physical card identity.

## 5. Rarity

Rarity should be derived after universe generation rather than assigned during individual card creation.

The system must support these rarity labels:

1. Common 1 in 1.4
2. Rare 1 in 5
3. Super Rare 1 in 14
4. Ultra Rare 1 in 40
5. Super Ultra Rare 1 in 222
6. Super Duper Ultra Rare 1 in 2,041
7. Single Issue (single card in the universe)
8. Unknown (future)

Keep finish, population, rarity and market value as separate attributes.

Do not assume that a particular finish always corresponds to a particular rarity.

Unknown must remain available for future narrative mechanics.

## 6. Initial Card State

At initialization, all physical cards exist in the universe database.

They do not necessarily belong to collectors yet.

Cards may occupy states including:

- Undiscovered supply
- Unopened booster inventory
- Collector inventory
- Player inventory
- Marketplace listing
- In transit

A marketplace listing is a status of an existing card, not a new physical copy.

Cards must not be generated when opening packs.

Pack opening allocates existing cards from the available unopened supply.

## 7. Nightly Market Simulation

Each night, simulate 10 external collectors participating in the card economy.

For the initial balancing model, assume each collector opens one 10-card booster pack per night.

This is a configurable assumption, not a permanent gameplay rule.

The simulation should:

1. Select cards from the remaining unopened supply.
    1a. Pack must contain at least one Rare or higher card. Reselect if it does not.
2. Assign newly discovered physical cards to collectors.
    2a. Collector A, B, C... etc.
3. Update ownership and discovery records.
4. Evaluate which cards collectors retain.
5. Generate potential marketplace listings.
6. Simulate purchases and sales.
7. Update market prices and transaction history.
8. Record noteworthy market events.

No new physical cards may be created during this process.

Collectors should eventually support different preferences and trading behaviours.

## 8. Player Participation

The intended player economy should support purchasing approximately 0–2 booster packs per in-game day, depending on available funds.

This is an affordability target, not a hard purchase limit.

Initial balancing assumptions:

- Each booster contains 10 cards.
- The player may purchase zero packs.
- Player purchases consume existing unopened supply.
- The player may acquire cards through marketplace trades.
- Marketplace trades do not reduce the total card population.


Pack pricing, player income and economic progression will be balanced separately.

## 9. Market Model

Track these concepts independently:

**Total population:** The number of physical copies that exist.

**Discovered population:** The number of copies that have entered circulation.

**Available supply:** Copies currently offered for sale.

**Market value:** Estimated trading value based on scarcity, collector demand and transaction history.

Market value should not be determined by rarity alone.

A relatively common card may become expensive because of demand.

A very scarce card may have little demand.

The marketplace should evolve naturally as collectors discover and exchange cards.

The FLOOR price is always the minimum a card can be traded for, as Card S Mart will buy it at that price (see CARD_VALUES.md).

## 10. Determinism and Persistence

The universe must be reproducible from its generation seed and configuration.

The nightly simulation should support deterministic replay for testing.

Save:

- Universe generation seed
- Generated population
- Physical card identities
- Ownership records
- Discovery states
- Marketplace listings
- Transaction history
- Current simulation day
- Simulation random state

Loading a saved game must not regenerate the universe.

## 11. Economy Harness

Once the core simulation exists, create a developer-only Economy Lab for testing and balancing.

The harness should eventually allow developers to:

- Generate a new universe using a specified seed.
- Inspect total population by series, type and finish.
- Inspect rarity classifications.
- Advance the simulation by a configurable number of nights.
- Monitor unopened supply.
- Inspect collector inventories.
- Review market listings and transactions.
- Track price movements.
- Detect duplicate or missing physical card IDs.
- Reset and replay simulations deterministically.

The Economy Lab must use the same underlying systems as Story Mode.

Do not implement a separate economy exclusively for testing.

## 12. Acceptance Criteria

- [ ] All 169 base card identities are generated.
- [ ] All 16 finishes are supported.
- [ ] Every generated physical card has a unique ID.
- [ ] Population counts respect configured distribution bounds.
- [ ] Single-copy finishes have exactly one copy per base identity.
- [ ] Universe generation is reproducible.
- [ ] Cards are never duplicated during opening or trading.
- [ ] Ownership transfers preserve physical identity.
- [ ] Nightly collector simulation consumes finite unopened supply.
- [ ] Market trades do not create or destroy cards.
- [ ] Simulation state persists across saves.
- [ ] The system handles depleted supply gracefully.

## 13. Implementation Guidance

First inspect the existing Holo Dread project and identify any current card, pack, inventory or marketplace systems.

Do not replace functioning systems without reviewing their integration points.

Implement the underlying card universe and ownership model first.

Then implement the nightly collector simulation.

Only build the Economy Lab once those systems are functional.

Keep the population distribution, collector count, cards per pack and market behaviour configurable.

Do not implement unapproved narrative events or supernatural mechanics at this stage.

Cards will just be the Series letter and Type number as a large font inside the existing template frame for cards.


