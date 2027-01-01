# Rent

Rent is due Sundays - it must be paid before Monday morning (sleep cycle)

Rent starts at $12.

Rent and late fees use whole-dollar funds. The 10% fee on $12 rounds up to $14.
Paying a late bill clears that bill but retains the repeat-miss count; paying
on time resets it.

## Waking up

The new day is introduced first. Then, if the landlord has knocked, the player
is turned to the door with the dialogue "A knock at the door." After the
landlord has let himself in, the line is "You feel a draft - and that something
is missing..."

## Messages

Messages are grouped by sender (only the Landlord for now). A number bubble shows
unread messages on the Messages app and on each sender; opening a sender marks
theirs as read.

## Paying Rent

Rent is paid via a "Bills" section on the PC. A reminder is also stuck to the wall in hand writing "Pay Rent today!", and scrawled on the calendar.

Player cannot pay partial rent.

Player cannot pay rent with cards or other assets. Just funds.

## Successfully paying rent

Player gets a reciept message from the landlord in messages immediately. Rent notice on the wall gets a tick (is removed on Monday morning)

Also gets a tick on the calendar

Rent is due next Sunday.

## Missing Rent

### First time
Player gets a knock on the door. Opening the door - a notice posted to the door "Overdue rent!"

Note on wall "Pay Rent today!" stays.

Rent reminder on calendar stays.

A message in the PC - rent is overdue - please pay immediately

If player pays rent by Wednesday night, rent is considered paid - see successfully paying rent.

Otherwise go to Third Time for penalties

### Second time
Player gets a knock on the door. Opening the door - a notice posted to the door "Overdue rent!"

Note on wall "Pay Rent today!" stays.

Rent reminder on calendar stays.

A message in the PC - rent is overdue - please pay immediately

If player pays rent by Monday night, rent is considered paid - see successfully paying rent.

Otherwise go to Third Time for penalties

### Third time or missed First or Second time
Player gets a knock on the door. Opening the door - a notice posted to the door "Overdue rent! Fees applied 10%"

Note on wall "Pay Rent today!" stays, added "+10%"!

Rent reminder on calendar stays.

A message in the PC - rent is overdue fines have been applied - please pay immediately

If player pays rent within three days plus 10%, rent is considered paid - see successfully paying rent.

Otherwise go to Fourth Time for penalties

### Fourth Time or missed Third Time
Player gets a knock on the door. Opening the door - a notice posted to the door "Overdue rent! Rent doubled this week!"

Note on wall "Pay Rent today!" stays, added "Doubled!"

Rent reminder on calendar stays.

A message in the PC - rent is overdue fines have been applied, rent is doubled - please pay immediately

If player pays rent by two days doubled, rent is considered paid - see successfully paying rent.

The doubled bill is $12 for the overdue week, the $1.20 late fee and $24 in
doubling, rounded up to $38. The $0.80 of rounding is the landlord's "tribute".
Paying it advances the next due date by two weeks.

Otherwise go to Fifth Time for penalties

### Fifth Time or missed Fourth Time
Player gets a knock on the door. Opening the door - a notice posted to the door "Overdue rent! Eviction in three days"

Note on wall "Pay Rent today!" stays, added "Eviction in three days"!

Rent reminder on calendar stays.

A message in the PC - rent is overdue eviction in three days!

The player cannot pay the rent - the notice is "Eviction"

While it cannot be paid, Bills offers a "Plead" button. Pressing it changes it to
"Plea pending. Chances are slim" and has no other effect.

### Eviction (missed fifth time)
Two things can happen:

1. If the player has insufficient funds and card assets (market value -20%) to cover the doubled bill ($38), the player is evicted and the game is over. Animation is player in the hall as the room door slams shut "Game over" in foil. Fade to black. Stats screen, and back to start screen.
2. If the player has sufficient funds and card assets, the player awakes to the door open. There is a note posted to the door with "I have helped myself to square the ledger, don't be late again!" written across it. Funds + random cards -20% to make the doubled bill ($38) are 'confiscated' from the players inventory. Some cards cannot be confiscated - we will work that later. The landlord takes the cards. Rent cycle starts again. 

### After the landlord has helped himself
There are no more grace periods. If rent is not paid by Monday morning, he lets
himself in again and takes it - $12 in cash, or if the player is short, cards
worth at least $12 (as few extra as possible, and as many cards as it takes).
Cash is left alone when cards are taken. If the cards alone cannot cover it,
cash and random cards are taken together. The note and message read "I told you
not to be late". If funds and cards cannot cover it, the player is evicted and
the game is over.

## What cards are worth to the landlord
A card counts as its floor value (see CARD_VALUES.md) less 20%.

"Missing" written in red is left in a taken card's binder pocket, until another
copy of it fills the pocket.

His message in the PC lists the cash and cards he took.

The door note is a dot-matrix printout, laid out as in LANDLORD_NOTES.md, and can
be clicked to read it close up. An overdue notice itemises the bill; an eviction
notice leaves its amounts as $XX, $YY and $ZZ, as it cannot be settled; after
the landlord has helped himself it lists what he took, with his tribute being
whatever he kept above what was owed.

