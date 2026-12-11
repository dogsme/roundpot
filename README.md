# RoundPot

**Chip in for a round. Hit the target, or everyone gets refunded.**

RoundPot is a threshold pot with a last-call deadline, built as a single
[Gno.land](https://gno.land) realm. Anyone opens a round with a title, a
target in GNOT, a duration, and a payee (the barkeep). Anyone chips in
GNOT. The moment the pot reaches the target, the whole pot is paid to the
payee in that same transaction. If last call passes without reaching the
target, anyone can trigger refunds and every contributor gets their money
back in full. The creator can cancel a round only while it is still empty.

This is an assurance contract: open contributions from anyone, one
threshold, one deadline, all or nothing. A savings circle rotates
payouts among members paying fixed shares, and a tab sits between two
parties. A RoundPot round pays one named payee if the pot reaches its
target in time, and refunds everyone if it misses. Between
contribution and settlement the GNOT sits in the realm, and the
contract has no call that lets an operator move it.

- Site and simulator: https://dogsme.github.io/roundpot/
- Realm: `gno.land/r/g17p6hclwtftr23k8zpz57l6zxztugxl7q42z4rv/roundpot`
- Network: Gno.land Onyx testnet, chain `onyx-1`
- Deployment status: live on Onyx testnet at block height 1,787,218.
  Deploy transaction: `ad6b1abb0860621e0e0029b789ebffdb8abd263ce03f9f07a0dd1f834d603c38`
- Demo round: round 0, "First round on the house", open at 2 of 5 GNOT
  raised, realm balance 2 GNOT
- Browse: https://onyx.testnets.gno.land/r/g17p6hclwtftr23k8zpz57l6zxztugxl7q42z4rv/roundpot

## How a round settles

| From | Call | Condition | To | Money |
| --- | --- | --- | --- | --- |
| `open` | `Contribute` | Before last call, pot reaches target | `paid` | Whole pot to payee, immediately |
| `open` | `Contribute` | Before last call, pot below target | `open` | Held by the realm |
| `open` | `Refund` | At or after last call, target missed | `refunded` | Every contributor repaid in full |
| `open` | `Cancel` | Creator only, zero contributions | `cancelled` | Nothing to move |

## Functions

Amounts on chain are in ugnot, where 1 GNOT is 1,000,000 ugnot.

| Function | What it does |
| --- | --- |
| `CreateRound(title, target, durationMinutes, payee)` | Open a round, returns the round id. Title 1-64 safe chars, target at least 1 GNOT and at most 1,000,000 GNOT, duration 0-43,200 minutes. |
| `Contribute(id)` | Payable. Send ugnot with the call. Reverts after last call or on a closed round. Pays the pot out when the target is reached. |
| `Refund(id)` | After last call, when the target was missed: refunds every contributor. Anyone may call it. |
| `Cancel(id)` | Creator only, while the round is still empty. |
| `RoundCount()` / `StatusOf(id)` | Round count and one round status (`open`, `paid`, `refunded`, `cancelled`, `unknown`). |
| `ContributionOf(id, addr)` / `RoundInfo(id)` | One address total in a round; one-line machine-readable summary. |
| `Render(path)` | gnoweb pages: `""` lists rounds, `"round/<id>"` shows one round. |

All state-changing calls must come directly from a user account. The realm
checks the caller (`IsUserCall`) and the send envelope (`OriginSend`)
together, per the
[effective-gno payment guidance](https://github.com/gnolang/gno/blob/master/docs/resources/effective-gno.md#verifying-inbound-coin-payments).
Titles are restricted to a safe character set at creation because they
render into the gnoweb markdown page. The render path reads a single
denomination balance (`GetCoin`), so sending the realm a new coin type
cannot inflate the cost of viewing the page.

## Try it

The [site](https://dogsme.github.io/roundpot/) includes a browser
simulator that runs the same validation and transitions as the realm,
with play balances. It moves no real funds.

To call the realm with `gnokey`:

```bash
# Open a round: 2 GNOT target, 60 minutes, payee is the barkeep
gnokey maketx call \
  -pkgpath "gno.land/r/g17p6hclwtftr23k8zpz57l6zxztugxl7q42z4rv/roundpot" \
  -func CreateRound \
  -args "Friday round" -args 2000000 -args 60 \
  -args <payee-address> \
  -gas-fee 1000000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
  <your-key>

# Chip in 1 GNOT to round 0 (coins travel with the call)
gnokey maketx call \
  -pkgpath "gno.land/r/g17p6hclwtftr23k8zpz57l6zxztugxl7q42z4rv/roundpot" \
  -func Contribute -args 0 \
  -send 1000000ugnot \
  -gas-fee 1000000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
  <your-key>

# After last call on a missed round, anyone can refund everyone
gnokey maketx call \
  -pkgpath "gno.land/r/g17p6hclwtftr23k8zpz57l6zxztugxl7q42z4rv/roundpot" \
  -func Refund -args 0 \
  -gas-fee 1000000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
  <your-key>
```

## Develop locally

```bash
git clone https://github.com/dogsme/roundpot
cd roundpot/roundpot

# Toolchain: gno v1.8.1, with GNOROOT pointing at the matching
# gnolang/gno source tree (for the stdlib).
export PATH="$HOME/.gno/bin:$PATH"
export GNOROOT="$HOME/tools/gno"

bash check.sh   # format check + gno test (6 unit tests + end-to-end filetest)
gnodev .        # local devnet + gnoweb on http://127.0.0.1:8888
```

The filetest (`roundpot/filetests/roundpot_filetest.gno`) walks the full
money flow with exact balance assertions: Alice and Bob fill a 2 GNOT
round and Carol the payee receives 2,000,000 ugnot; a missed 5 GNOT round
refunds Alice her 1,000,000 ugnot; an empty round is cancelled by its
creator. The realm balance returns to zero after each settlement.

## Repository layout

| Path | Contents |
| --- | --- |
| `index.html` | Product site and simulator (static, hash-routed) |
| `roundpot/roundpot.gno` | The realm, 349 lines, stdlib only |
| `roundpot/roundpot_test.gno` | 6 unit tests |
| `roundpot/filetests/` | End-to-end money-flow filetest |
| `roundpot/check.sh` | Format check plus test run |

## Roadmap

- Now: threshold rounds on Onyx testnet, gnoweb pages, browser simulator.
- Next: wallet-native chipping in from the app page, shareable round
  links with live progress, contribution history from chain state.
- Later: embeddable pot widget, recurring rounds, mainnet deployment
  when Gno.land mainnet is ready.

The settlement rules stay fixed as features are added: payouts stay
all or nothing, the realm holds open pots, and cancel stays limited
to empty rounds.

## License

MIT
