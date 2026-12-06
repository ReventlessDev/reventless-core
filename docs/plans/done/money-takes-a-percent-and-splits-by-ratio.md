# Plan: money takes a percent and splits by ratio, each with its rounding said

**Date:** 2026-12-06<br/>
**Status:** ✅ Done 2026-12-06. The author confirmed the [decisions](#decisions) and decided the
[open questions](#open-questions) as recommended. Built as planned, with one difference: the
refusal past the exact range ([MR2](#mr2-a-percent-of-an-amount)) is not there, since a percent of
at most 100 never makes an amount larger. `Money.snap` is public too, for `PricePer.convert`,
which snaps without rounding.<br/>
**Part of:** a wider plan that orders this work with the code that calls these functions. This
plan holds core's part, and nothing in it waits on another repo.<br/>
**Facts from:** this repo at `603eeb883`, surveyed 2026-12-06.

## In plain words

Core's [`Money`](../../../reventless/spec/src/semantic/Money.res) adds, sums, multiplies by a whole
count and splits evenly. It refuses two things on purpose. `times` takes no rate, because a percent of an amount is
seldom a whole number of cents, so *applying a rate is a rounding decision the domain has to
state*. And `allocate` splits into equal parts only: *a caller that needs uneven
shares wants a split by ratio, which is a different function and not this one*.

Every app that taxes, discounts or shares needs both. Today its code leaves money to do them: it
takes the amount as a float, multiplies, and calls `make`, which rounds half away from zero
whether or not the rule says so. A discount that must be rounded down, the tax held in a gross
price, and a payout shared by contract are each written by hand, and each can be a cent out.

This plan adds the missing functions. Each one that can leave a fraction of a minor unit takes
its **rounding** as an argument, so the rule is said at the call:

- **a percent of an amount**: 15 % of €10.50 is €1.58 rounded half away from zero, and €1.57
  rounded down;
- **the percent held in an amount**: the 19 % tax in a gross €275.15 is €43.93;
- **a split by ratio whose parts add up to the whole**: €100.00 by 1 to 2 is €33.33 and €66.67;
- **shares by ratio, each rounded on its own**: €50.00 over three equal shares, rounded down, is
  €16.66 three times, which is €49.98. The caller sums them, and that sum is the total.

Nothing on the wire changes. No field type is added, and no stored value changes shape.

The steps are **MR1 to MR6**. **MR** stands for *money, by a rate*. **MRD** are the decisions,
**MRQ** the open questions.

| Step | What | Size |
|---|---|---|
| MR1 | `Money.rounding` and `Money.round`: the roundings an amount can take, defined once | S |
| MR2 | `Money.percentOf`: a percent of an amount | S |
| MR3 | `Money.percentIncluded`: the percent held in an amount | S |
| MR4 | `Money.allocateBy`: a split by ratio whose parts add up to the whole | S–M |
| MR5 | `Money.sharesBy`: shares by ratio, each rounded on its own | S |
| MR6 | The comments of `times` and `allocate`, and the docs | S |

## Steps

### MR1. The roundings, defined once

- **The type.** `type rounding = HalfAwayFromZero | Down`. *Half away from zero* is what an
  invoice is checked by: 2.5 minor units is 3, and -2.5 is -3. *Down* drops the fraction: 2.9 is
  2, and -2.9 is -2, so a refund rounds like the charge it reverses
  ([MRQ1](#open-questions)).
- **The function.** `Money.round(x, ~rounding): float` rounds a count of minor units that is not
  whole yet. Before it rounds, it snaps the count to a millionth of a minor unit, since a product
  of floats lands a hair off where it should be exact (0.29 × 100 is 28.999999999999996). Without
  the snap, *down* would turn that hair into a whole cent.
- **One definition.** [`PricePer`](../../../reventless/spec/src/semantic/PricePer.res) has `snap` and
  `roundHalfAway` of its own today, and `Money.make` rounds half away from zero inline. Both call
  `Money.round` after this step. Neither changes what it returns
  ([MRQ2](#open-questions)).

**Tests:** `MoneyTest`: each rounding at a half, just under and just over it, on both sides of
zero; the hair case under *down*. `PricePerTest` passes unchanged.

### MR2. A percent of an amount

`Money.percentOf(m, ~percent: Percent.t, ~rounding): result<t, string>`.

- The percent is core's [`Percent`](../../../reventless/spec/src/semantic/Percent.res), on its scale
  of 0 to 100: `~percent=15.0` is 15 %. A number outside that scale, or one that is not finite,
  is refused with `Percent.fromFloat`'s reason ([MRQ3](#open-questions)).
- It multiplies the minor units by the percent, divides by 100, and rounds once
  ([MR1](#mr1-the-roundings-defined-once)). The currency stays.
- `~rounding` has no default. A call that does not say its rounding does not compile
  ([MRD1](#decisions)).
- A result past the largest count a float holds exactly is refused, as `times` refuses it.

**Tests:** `MoneyTest`: 15 % of €10.50 is €1.58 half away and €1.57 down; the same for -€10.50,
which gives -€1.58 and -€1.57; 20 % of €383.34 is €76.67 half away and €76.66 down; 19 % of ¥1050
is ¥200 and ¥199; a percent with decimals (7.7 %); 0 % is zero in the amount's currency and 100 %
the amount itself; 101, -1 and a number that is not finite refused, each with its reason.

### MR3. The percent held in an amount

`Money.percentIncluded(m, ~percent: Percent.t, ~rounding): result<t, string>`.

A price that includes its tax holds it: the tax in a gross amount at 19 % is the amount times 19,
divided by 119. This is not `percentOf`, which would take 19 % of the gross and give too much.
Written by hand it is a float division, with the rounding left to `make`.

- It multiplies the minor units by the percent, divides by 100 plus the percent, and rounds once.
- The rest is as [MR2](#mr2-a-percent-of-an-amount): `Percent`'s scale, a rounding without a
  default, the same refusals.
- The part without the percent is the amount less the result, by `add` with the result negated.
  The function does not return it, so the two parts always add back up to the amount.

**Tests:** `MoneyTest`: the 19 % in €275.15 is €43.93; the 19 % in €287.00 is €45.82, and the 20 %
in the same amount €47.83; 0 % is zero; the amount less the result plus the result is the amount,
over a grid of amounts and percents.

### MR4. A split by ratio whose parts add up

`Money.allocateBy(m, ~ratios: array<float>): result<array<t>, string>`.

- **The ratios** are weights on any scale: `[1.0, 2.0]`, `[30.0, 70.0]` and a list of prices all
  work. Each is finite and not negative, and at least one is above zero. An empty list, a
  negative weight and a list of zeros are refused, each with its reason.
- **The parts add back up to the amount**, by construction. Each part first gets its share with
  the fraction dropped. The minor units left over then go one each to the parts whose dropped
  fraction was largest, and among equal fractions to the earliest
  ([MRD3](#decisions)). €100.00 by 1 to 2 is €33.33 and €66.67: the second part dropped the
  larger fraction and gets the cent.
- **It takes no rounding.** No part is rounded on its own; the leftover is handed out, which is
  the only way the parts can add up.
- **Equal ratios give what `allocate` gives.** €10.00 by three equal weights is €3.34, €3.33 and
  €3.33, as `allocate(~into=3)` returns today. `allocate` itself is not changed.
- **A weight of zero gets nothing**, and keeps its place in the result, so the caller's parts and
  the result line up by index.
- **A negative amount splits like a positive one**, away from zero: a refund divides like the
  charge it reverses.

**Tests:** `MoneyTest`: €141.60 by 100, 50 and 27 is €80.00, €40.00 and €21.60; €100.00 by 1 to 2;
€50.00 by three equal weights is €16.67, €16.67 and €16.66; equal weights against `allocate` over
a grid of amounts and counts; the parts sum to the amount over a grid of amounts and weights; a
zero weight; one part; -€100.00 by 1 to 2; ¥10 by 1 to 2; each refusal with its reason.

### MR5. Shares by ratio, each rounded on its own

`Money.sharesBy(m, ~ratios: array<float>, ~rounding): result<array<t>, string>`.

Some rules round each share and take the total from the shares, not the other way round: a
discount shared over the people in a booking, each rounded down, where the booking's discount is
the sum of theirs. Then the shares need not add up to the amount that was shared.

- Each part is the amount times its weight, divided by the sum of the weights, rounded on its own
  ([MR1](#mr1-the-roundings-defined-once)). The ratios follow the rules of
  [MR4](#mr4-a-split-by-ratio-whose-parts-add-up).
- **The sum of the parts can differ from the amount**, in either direction: €50.00 over three
  equal shares is €49.98 rounded down and €50.01 rounded half away from zero. The comment says so
  first, and names `allocateBy` for a caller that needs the parts to add up
  ([MRD4](#decisions)).
- The caller gets the total with `Money.sum`.

**Tests:** `MoneyTest`: €50.00 over three equal shares under each rounding, with their sums;
weights that divide evenly give the same parts as `allocateBy`; a negative amount under *down*;
the refusals of [MR4](#mr4-a-split-by-ratio-whose-parts-add-up).

### MR6. The comments and the docs

- `times`' comment says that a rate goes *through `amount`, the arithmetic, and `make` back*. It
  names `percentOf` instead. Its example figure is corrected too: 15 % of €10.50 is €1.575, not
  the €8.925 it says. `allocate`'s comment names `allocateBy` where it says a split by
  ratio is *a different function and not this one*.
- The docs' semantic types page (`packages/doc`) gains *Money by a percent* and *Money split by
  ratio*, each with the two ways side by side: the tax on a net price and the tax in a gross one,
  parts that add up and shares each rounded.

## Decisions

| # | Decision | Why |
|---|---|---|
| **MRD1** | A function that can leave a fraction of a minor unit takes `~rounding`, with no default | The rounding is a rule of the domain. A default would let a call leave it unsaid, which is what `times` refuses a rate for |
| **MRD2** | Two roundings now: half away from zero, and down | They are the two the first rules need. Each further one is a variant case and a line in `round` ([MRQ5](#open-questions)) |
| **MRD3** | `allocateBy` hands the leftover to the largest dropped fractions, ties to the earliest; `allocate` stays as it is | The largest fraction is the part that lost most, so the result is nearest to the exact shares. Ties to the earliest make equal weights agree with `allocate` |
| **MRD4** | Parts that add up and shares each rounded are two functions with two names, not one function with a flag | They answer different rules, and a caller who picks the wrong one is a cent out with nothing to show it. Two names make the choice visible at the call |
| **MRD5** | `times` keeps taking a whole count | A count times whole minor units is exact, and that property is what `times` exists to keep |
| **MRD6** | A percent is `Percent.t`, on its scale of 0 to 100 | One scale for a rate everywhere: the field that holds a tax rate is already typed with it |

## Open questions

Numbered **MRQ1 to MRQ5**, each with a recommendation. Decided as recommended by the author on
2026-12-06.

**MRQ1. Does *down* drop the fraction, or go to the lower number?** They differ below zero:
-2.9 minor units is -2 when the fraction is dropped and -3 when the lower number is taken.
**Recommendation: drop the fraction.** A refund is then the charge it reverses with the sign
turned, as `make` and `allocate` already hold. Revisit if a rule needs the lower number, and add
it as a third rounding under its own name then.

**MRQ2. Does `PricePer.charge` take the rounding too?** It rounds half away from zero today, and
[the quantities plan](../a-field-holds-a-quantity-in-its-unit.md) said to take the rule as an
argument once a market needs another one
([QCQ1](../a-field-holds-a-quantity-in-its-unit.md#open-questions) there). **Recommendation: not in
this plan.** `charge` calls the one `Money.round` and keeps its rule, so no caller changes.
Revisit when an app charges a quantity under another rounding: the argument is then one line.

**MRQ3. Is a percent above 100 or below 0 accepted?** A surcharge of 150 % and a negative rate
exist. `Percent` runs from 0 to 100, and a field typed with it refuses both.
**Recommendation: no, `Percent`'s scale holds here too.** A surcharge above the amount is rare,
and a discount is a percent taken off, not a negative percent. Revisit when an app has a rate
above 100 %: the place to widen is `Percent`, once, and not this function.

**MRQ4. Is the percent held in an amount part of this plan?** It was not in what the author
first agreed, which named a percent of money and a split by ratio. **Recommendation: yes.** A shop
whose prices include tax needs it for its first order, and the alternative is the float division
by hand that this plan exists to end. It is small ([MR3](#mr3-the-percent-held-in-an-amount)).
Revisit only if the author wants it left out.

**MRQ5. Does core add half to even now?** Banks often round a half to the even neighbour.
**Recommendation: no.** No rule at hand uses it, and a rounding nobody calls is untested in
practice. Revisit when an app bills in a market whose law says so.

## Verification

- `MoneyTest` and `PricePerTest` pass, the second unchanged.
- The spec suite and `pnpm run build` stay green, and `rescript format` leaves the tree clean.
- `AdminApiSchemaDriftTest` passes unchanged: nothing on the wire moved.
- A plugin that calls none of the new functions builds and behaves as before.

## Out of scope

- Exchange rates: a percent of an amount stays in the amount's currency.
- A rounding named as data, in a schema or a definition. `rounding` is a type for code; how a
  reader of a definition spells it is the reader's.
- A rate compounded over time, such as interest.
- A new field type. `Percent` and `Money` are the fields; these are functions on them.
- Changing the example apps to call the new functions.

## Risks

- **The wrong split, silently.** `allocateBy` and `sharesBy` differ by a cent on some inputs and
  not on others, so a test with round figures passes with either. Each function's tests include
  the case where they differ, and each comment starts with what the other one does.
- **The hair under *down*.** Half away from zero hides a float's hair; *down* turns it into a
  whole minor unit. The snap of [MR1](#mr1-the-roundings-defined-once) is what prevents it, and
  its test is the one that must not be dropped.
- **A percent with many decimals.** The snap is to a millionth of a minor unit. An amount past a
  billion minor units times a percent with several decimals has no such fraction left in a float.
  `round` leaves such a product as it is, as `PricePer` does today, and the refusal past the
  exact range still holds.
