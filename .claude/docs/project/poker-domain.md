# Poker domain: No-Limit Texas Hold'em

Read this before touching `backend/poker/`, `table_manager`, or any UI that shows betting. Use these terms exactly in code, tickets and commits, so "bet" never means "raise".

## Glossary

| Term | Meaning |
|---|---|
| Button (BTN, dealer) | Seat marking the nominal dealer; moves one seat clockwise each hand |
| Small blind (SB) / Big blind (BB) | Forced bets posted before the deal by the two seats left of the button. BB = the table's minimum bet |
| Hole cards | The 2 private cards each player gets |
| Board / community cards | Shared cards: flop (3), turn (1), river (1) |
| Street | A betting round: preflop, flop, turn, river |
| Check | Pass without betting (only when there's no bet to match) |
| Bet | First wager in a street |
| Call | Match the current bet |
| Raise | Increase the current bet. In our protocol amounts are **"raise to X"** (total for the street), never "raise by X" |
| Fold | Give up the hand |
| All-in | Put in all remaining chips |
| Pot / main pot / side pot | Chips at stake. A side pot exists when a player is all-in for less than others bet |
| Uncalled bet | Part of a bet nobody matched; returned to the bettor |
| Showdown | Remaining players reveal; best hand(s) win |
| Muck | Discard a hand without showing |
| Kicker | Side card that breaks ties between equal-ranked hands |
| Split pot / chop | Pot divided between tied winners |
| Heads-up | Exactly two players |
| UTG | "Under the gun": first to act preflop, left of the BB |
| Stack | A player's chips at the table |
| Sit-and-go (SNG) | Tournament that starts when the seats fill |
| Blind level | Tournament stage; blinds rise on a schedule |
| Action timer / timebank | Time a player has to act before the server acts for them |
| Rail / railbird | Spectator |

Chips are **integers**. Never floats.

## Hand flow

1. Move the button. Post SB and BB. Shuffle (secure RNG). Deal 2 hole cards to each seated, active player.
2. **Preflop** betting. First to act: left of the BB (UTG). The BB acts last and has the *option* to raise even if everyone just called.
3. **Flop** (3 cards), betting. **Turn** (1 card), betting. **River** (1 card), betting. Post-flop, the first active player left of the button acts first.
4. **Showdown** if more than one player remains. Otherwise the last remaining player wins without showing.

**Heads-up exception**: the button posts the **small** blind, acts **first preflop** and **last post-flop**.

## Betting rules (no-limit)

- Minimum bet = BB. Maximum = the player's whole stack.
- **Minimum raise**: the raise increment must be at least the largest bet or raise increment made earlier in the same street. Example: BB 100, raise to 300 (increment 200) → next minimum re-raise is to 500.
- **Short all-in**: an all-in of less than a full raise does **not** reopen betting for a player who already acted and isn't facing at least a full raise when action returns. That player may only call or fold.
- A street ends when every player who can still act has acted since the last full raise and all have matched the current bet (or are all-in), or only one player hasn't folded.
- If at most one player can still act (everyone else is all-in), no more betting. Deal the remaining streets, then showdown.

## Pots

- **Return uncalled bets first.**
- **Side pots**: take each player's total contribution this hand. Sort the distinct all-in amounts. For each level, the pot layer is the sum of `min(contribution, level) − previous_level` over all players. Eligible players: those who haven't folded **and** contributed at least that level. Folded players' chips stay in the pots, but they're never eligible.
- **Split pots**: divide evenly. **Odd chip(s)** go to the first eligible winner clockwise from the button (our rule; document it in the README).

## Hand evaluation

Best 5 cards out of 7 (2 hole + 5 board). Ranking, high to low:

1. Straight flush (an ace-high straight flush is a royal flush)
2. Four of a kind: quads rank, then kicker
3. Full house: trips rank, then pair rank
4. Flush: compare all five cards from the highest down
5. Straight: highest card. **A-2-3-4-5 ("wheel") is a 5-high straight, the lowest.** The ace is low only in that straight.
6. Three of a kind: trips rank, then two kickers
7. Two pair: high pair, low pair, kicker
8. One pair: pair rank, then three kickers
9. High card: all five cards in order

Suits never break ties. If the board itself is the best hand for everyone still in, they all chop.

## Design choices we make (document in README)

- **Showdown reveal**: simplest version is to reveal all remaining hands automatically. Decide before building the UI.
- **Button when players bust**: simplified moving button (next occupied seat). Watch the 3 → 2 players transition so no one posts the BB twice in a row.
- **Timeout / disconnect**: on timer expiry the server checks if legal, otherwise folds. Same for disconnected players. Decide whether a player who misses N hands is sat out.
- **Tournaments**: blinds rise on a schedule (by time or by hands); a player with 0 chips is eliminated and gets a finishing position; no rebuys.

## Fairness and security (evaluators will ask)

- Shuffle with a cryptographically secure RNG: `random.SystemRandom().shuffle(deck)` (Fisher–Yates under the hood). The engine takes the RNG as a parameter, so tests can pass `random.Random(seed)`.
- The deck never leaves the server.
- **Hole cards are sent only to their owner.** Never send full state for the client to filter: anyone can open devtools.
- Spectators never see hole cards before showdown, or a player could watch their own table from a second account.
- Every action is validated server-side: right player, right street, legal type, legal amount, enough chips.
- Play money only. No purchases, no cash-out. The Terms of Service say so.

## Engine test checklist

Each of these deserves at least one unit test in `backend/poker/tests/`:

- Heads-up blind posting and action order, preflop and post-flop
- BB option when everyone limps
- Minimum raise after a raise; re-raise sizing
- Short all-in that does **not** reopen action; short all-ins that add up to a full raise
- Uncalled bet returned (everyone folds to a bet; a big all-in only partly called)
- Side pots with 3+ all-ins at different amounts, including a folded contributor
- Split pot with an odd chip
- Wheel straight; ace-high straight; flush vs straight; kicker decides; board plays
- Everyone all-in before the river: board runs out with no more betting
- Player times out facing a bet (fold) vs with no bet (check)
- 3 → 2 players: button and blinds stay correct
