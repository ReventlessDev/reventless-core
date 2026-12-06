open JestGlobals

// `Money` is the first semantic type whose correctness is arithmetic rather
// than grammatical. A branded scalar is right when it rejects the values it
// should; this one is right when it *knows how precise an amount may be*, and it
// can only do that because the currency travels with the number.
//
// So the load-bearing currency below is JPY: it has no minor unit at all, where
// every other admitted code has two decimals. A suite that only exercises EUR
// proves nothing that a hardcoded `/100` would not also pass.
describe("Money:", () => {
  let m = (minorUnits, currency): Money.t => {minorUnits, currency}

  describe("the currency table is generated from the standard:", () => {
    testSync(
      "every currency has an exponent — the whole point of closing the type",
      () => expect(Currency.all->Array.every(c => Currency.exponent(c) >= 0))->toBe(true),
    )

    testSync(
      "the codes the framework admits are there",
      () =>
        expect(
          ["EUR", "USD", "GBP", "JPY", "CHF", "CNY"]->Array.every(
            code => Currency.fromString(code)->Result.isOk,
          ),
        )->toBe(true),
    )

    // The set is curated, so a code ISO defines is not necessarily a code this
    // type admits. Rejected the same way an invented one is — the caller's next
    // move is to admit it in the generator, not to correct the spelling.
    testSync(
      "a dormant ISO code is not a currency here",
      () =>
        expect(
          ["AED", "TND", "SGD", "ZAR"]->Array.some(code => Currency.fromString(code)->Result.isOk),
        )->toBe(false),
    )

    // The entries ISO carries with no minor unit. Admitting them would make
    // `exponent` partial, which is the one property this type exists to have.
    testSync(
      "the metals and the sentinels are not currencies",
      () =>
        expect(
          ["XAU", "XAG", "XDR", "XXX", "XTS"]->Array.some(
            code => Currency.fromString(code)->Result.isOk,
          ),
        )->toBe(false),
    )

    testSync(
      "the exponents match ISO 4217",
      () =>
        expect(
          ["EUR", "JPY", "SEK"]->Array.map(
            code =>
              switch Currency.fromString(code) {
              | Ok(c) => Currency.exponent(c)
              | Error(_) => -1
              },
          ),
        )->toEqual([2, 0, 2]),
    )

    // The failure this type exists to prevent, and the one that already cost
    // this program a day: two spellings of one currency that simply never match.
    testSync(
      "a lower-case code is rejected, not repaired",
      () => expect(Currency.fromString("eur")->Result.isOk)->toBe(false),
    )

    testSync(
      "the rejection says what it wanted and shows the value",
      () =>
        expect(
          switch Currency.fromString("eur") {
          | Error(why) => why->String.includes("ISO 4217") && why->String.includes("eur")
          | Ok(_) => false
          },
        )->toBe(true),
    )

    // `fromString` is derived from `all`, so this cannot drift — which is the
    // reason it is derived rather than a third generated switch.
    testSync(
      "every listed currency round-trips through its code",
      () =>
        expect(
          Currency.all->Array.every(
            c =>
              switch Currency.fromString(Currency.toString(c)) {
              | Ok(back) => back == c
              | Error(_) => false
              },
          ),
        )->toBe(true),
    )
  })

  describe("format places the decimal point from the currency:", () => {
    let format = (minorUnits, currency) => Money.format(m(minorUnits, currency))

    testSync("two decimals for EUR", () => expect(format(1000.0, EUR))->toBe("10.00 EUR"))

    // The case that decides whether the exponent is real or decorative.
    testSync("none for JPY", () => expect(format(1000.0, JPY))->toBe("1,000 JPY"))

    testSync(
      "an amount under one unit keeps its leading zero",
      () => expect(format(5.0, EUR))->toBe("0.05 EUR"),
    )
    testSync("zero", () => expect(format(0.0, EUR))->toBe("0.00 EUR"))
    testSync(
      "thousands are grouped",
      () => expect(format(123456789.0, USD))->toBe("1,234,567.89 USD"),
    )
    testSync("a refund is money", () => expect(format(-2550.0, EUR))->toBe("-25.50 EUR"))
  })

  // The boundary a form, a supplier feed or any other decimal-speaking caller
  // converts through. Nothing downstream of it holds a decimal.
  describe("make counts an amount as people say it:", () => {
    testSync(
      "EUR scales by 100",
      () => expect(Money.make(~amount=10.5, ~currency=EUR))->toEqual(m(1050.0, EUR)),
    )

    // The reason this lives on the type rather than at each call site: written
    // by hand it is `*. 100.0`, which is wrong for this one.
    testSync(
      "JPY scales by 1",
      () => expect(Money.make(~amount=1000.0, ~currency=JPY))->toEqual(m(1000.0, JPY)),
    )

    testSync(
      "it rounds to a whole minor unit",
      () =>
        expect((
          Money.make(~amount=10.004, ~currency=EUR).minorUnits,
          Money.make(~amount=10.006, ~currency=EUR).minorUnits,
        ))->toEqual((1000.0, 1001.0)),
    )

    // `Math.round` alone rounds half toward positive infinity, so a refund would
    // round the other way from the charge it reverses.
    testSync(
      "a half rounds away from zero in both directions",
      () =>
        expect((
          Money.make(~amount=2.5, ~currency=JPY).minorUnits,
          Money.make(~amount=-2.5, ~currency=JPY).minorUnits,
        ))->toEqual((3.0, -3.0)),
    )

    testSync(
      "what it produces is always valid money",
      () =>
        expect(
          Money.validateMinorUnits(Money.make(~amount=0.1 +. 0.2, ~currency=EUR).minorUnits),
        )->toEqual(Ok(30.0)),
    )

    testSync(
      "amount is its inverse for an amount as people say it",
      () => expect(Money.amount(Money.make(~amount=1234.56, ~currency=EUR)))->toBe(1234.56),
    )

    testSync(
      "and gives a form the figure it shows",
      () =>
        expect((Money.amount(m(1050.0, EUR)), Money.amount(m(1000.0, JPY))))->toEqual((
          10.5,
          1000.0,
        )),
    )
  })

  describe("add checks the currency rather than assuming it:", () => {
    testSync(
      "same currency adds",
      () => expect(Money.add(m(100.0, EUR), m(50.0, EUR)))->toEqual(Ok(m(150.0, EUR))),
    )

    // §15.1's second rider. The branded-scalar shape would have made this
    // unrepresentable by deleting the currency; keeping it means the mix is
    // caught instead of silently summed into a meaningless number.
    testSync(
      "different currencies do not",
      () => expect(Money.add(m(100.0, EUR), m(50.0, USD))->Result.isOk)->toBe(false),
    )

    testSync(
      "and the refusal names both amounts",
      () =>
        expect(
          switch Money.add(m(100.0, EUR), m(50.0, USD)) {
          | Error(why) => why->String.includes("1.00 EUR") && why->String.includes("0.50 USD")
          | Ok(_) => false
          },
        )->toBe(true),
    )

    testSync(
      "exactness is why the amount is in minor units",
      () =>
        // The float equivalent — 0.1 +. 0.2 — is not 0.3.
        expect(Money.add(m(10.0, EUR), m(20.0, EUR)))->toEqual(Ok(m(30.0, EUR))),
    )

    // The case that decided this representation: a decimal amount summed over a
    // page of rows lands a cent out and looks entirely plausible doing it.
    testSync(
      "and it stays exact over a long run",
      () =>
        expect(Money.sum(Array.make(~length=10, m(10.0, EUR))))->toEqual(Some(Ok(m(100.0, EUR)))),
    )

    testSync(
      "sum refuses at the first currency that does not match",
      () =>
        expect(
          Money.sum([m(100.0, EUR), m(50.0, EUR), m(1.0, GBP)])->Option.map(Result.isOk),
        )->toEqual(Some(false)),
    )

    testSync(
      "the sum of no amounts has no currency to be in",
      () => expect(Money.sum([])->Option.isNone)->toBe(true),
    )
  })

  // Quantity, not rate. The distinction is the whole reason this is exact: whole
  // minor units times a whole count needs no rounding decision, where a
  // percentage of an amount always does.
  describe("times multiplies by a count:", () => {
    testSync(
      "a line item is its unit price times its quantity",
      () => expect(Money.times(m(1050.0, EUR), ~by=3))->toEqual(Ok(m(3150.0, EUR))),
    )

    testSync(
      "none of something is nothing, in the same currency",
      () => expect(Money.times(m(1050.0, EUR), ~by=0))->toEqual(Ok(m(0.0, EUR))),
    )

    testSync(
      "a negative count reverses the sign",
      () => expect(Money.times(m(1050.0, EUR), ~by=-2))->toEqual(Ok(m(-2100.0, EUR))),
    )

    // No rounding is possible here, which is the point: the operands are whole
    // and so is everything they can produce.
    testSync(
      "what it produces is always valid money",
      () =>
        expect(
          switch Money.times(m(333.0, EUR), ~by=7) {
          | Ok(product) => Money.validateMinorUnits(product.minorUnits)
          | Error(_) => Error("refused")
          },
        )->toEqual(Ok(2331.0)),
    )

    // Past 2^53 a `float` stops being an exact integer, and every guarantee in
    // the module is stated over that range. Refused rather than quietly wrong.
    testSync(
      "a product past the exact-integer range is refused",
      () => expect(Money.times(m(9_000_000_000_000_000.0, EUR), ~by=3)->Result.isOk)->toBe(false),
    )

    testSync(
      "and the refusal says what it could not stay inside",
      () =>
        expect(
          switch Money.times(m(9_000_000_000_000_000.0, EUR), ~by=3) {
          | Error(why) => why->String.includes("exact")
          | Ok(_) => false
          },
        )->toBe(true),
    )
  })

  // The last cent has to go somewhere, and the failure this prevents is the one
  // that looks like nothing: three shares of €3.33 are €9.99.
  describe("allocate splits an amount without losing a unit:", () => {
    let amounts = r => r->Result.getOr([])->Array.map(part => part.Money.minorUnits)

    testSync(
      "€10.00 into three is 3.34, 3.33, 3.33",
      () =>
        expect(amounts(Money.allocate(m(1000.0, EUR), ~into=3)))->toEqual([334.0, 333.0, 333.0]),
    )

    testSync(
      "and those add back up to what was split",
      () =>
        expect(Money.allocate(m(1000.0, EUR), ~into=3)->Result.getOr([])->Money.sum)->toEqual(
          Some(Ok(m(1000.0, EUR))),
        ),
    )

    // The property, over sizes where the remainder lands differently each time.
    testSync(
      "a split always adds back up to the whole",
      () =>
        expect(
          [1.0, 2.0, 7.0, 1000.0, 1001.0, 999999.0]->Array.every(
            amount =>
              [1, 2, 3, 7, 11]->Array.every(
                into =>
                  Money.allocate(m(amount, EUR), ~into)->Result.getOr([])->Money.sum ==
                    Some(Ok(m(amount, EUR))),
              ),
          ),
        )->toBe(true),
    )

    testSync(
      "every part is a whole minor unit",
      () =>
        expect(
          Money.allocate(m(1000.0, EUR), ~into=7)
          ->Result.getOr([])
          ->Array.every(part => Money.validateMinorUnits(part.minorUnits)->Result.isOk),
        )->toBe(true),
    )

    testSync(
      "a split into one is the amount itself",
      () => expect(amounts(Money.allocate(m(1000.0, EUR), ~into=1)))->toEqual([1000.0]),
    )

    testSync(
      "more parts than units leaves the tail at zero",
      () => expect(amounts(Money.allocate(m(2.0, EUR), ~into=4)))->toEqual([1.0, 1.0, 0.0, 0.0]),
    )

    // A refund divides like a charge: away from zero, and still summing back.
    testSync(
      "a negative amount splits away from zero",
      () =>
        expect(amounts(Money.allocate(m(-1000.0, EUR), ~into=3)))->toEqual([
          -334.0,
          -333.0,
          -333.0,
        ]),
    )

    // The currency that has no unit to hand out below the whole one.
    testSync(
      "yen split three ways are whole yen",
      () => expect(amounts(Money.allocate(m(10.0, JPY), ~into=3)))->toEqual([4.0, 3.0, 3.0]),
    )

    testSync(
      "a split into no parts at all is refused",
      () =>
        expect((
          Money.allocate(m(1000.0, EUR), ~into=0)->Result.isOk,
          Money.allocate(m(1000.0, EUR), ~into=-1)->Result.isOk,
        ))->toEqual((false, false)),
    )
  })

  describe("round says how a count becomes whole:", () => {
    let both = x => (Money.round(x, ~rounding=HalfAwayFromZero), Money.round(x, ~rounding=Down))

    testSync(
      "at a half",
      () => expect((both(2.5), both(-2.5)))->toEqual(((3.0, 2.0), (-3.0, -2.0))),
    )

    testSync(
      "just under a half",
      () => expect((both(2.49), both(-2.49)))->toEqual(((2.0, 2.0), (-2.0, -2.0))),
    )

    testSync(
      "just over a half",
      () => expect((both(2.51), both(-2.51)))->toEqual(((3.0, 2.0), (-3.0, -2.0))),
    )

    testSync("down drops the fraction toward zero", () => expect(both(-2.9))->toEqual((-3.0, -2.0)))

    // The test that must not be dropped: without the snap, down turns a float's hair into a
    // whole cent.
    testSync(
      "a float's hair is not a minor unit under down",
      () => expect(Money.round(0.29 *. 100.0, ~rounding=Down))->toBe(29.0),
    )

    testSync(
      "a negative zero is zero",
      () => expect(Object.is(Money.round(-0.4, ~rounding=Down), 0.0))->toBe(true),
    )
  })

  describe("percentOf takes a percent, rounded as said:", () => {
    let both = (amount, currency, percent) => (
      Money.percentOf(m(amount, currency), ~percent, ~rounding=HalfAwayFromZero),
      Money.percentOf(m(amount, currency), ~percent, ~rounding=Down),
    )

    testSync(
      "15% of €10.50 is €1.58 half away and €1.57 down",
      () => expect(both(1050.0, EUR, 15.0))->toEqual((Ok(m(158.0, EUR)), Ok(m(157.0, EUR)))),
    )

    testSync(
      "and of -€10.50, -€1.58 and -€1.57",
      () => expect(both(-1050.0, EUR, 15.0))->toEqual((Ok(m(-158.0, EUR)), Ok(m(-157.0, EUR)))),
    )

    testSync(
      "20% of €383.34 is €76.67 and €76.66",
      () => expect(both(38334.0, EUR, 20.0))->toEqual((Ok(m(7667.0, EUR)), Ok(m(7666.0, EUR)))),
    )

    testSync(
      "19% of ¥1050 is ¥200 and ¥199",
      () => expect(both(1050.0, JPY, 19.0))->toEqual((Ok(m(200.0, JPY)), Ok(m(199.0, JPY)))),
    )

    testSync(
      "a percent with decimals: 7.7% of €10.50 is €0.81 and €0.80",
      () => expect(both(1050.0, EUR, 7.7))->toEqual((Ok(m(81.0, EUR)), Ok(m(80.0, EUR)))),
    )

    testSync(
      "0% is zero in the amount's currency, 100% the amount itself",
      () =>
        expect((both(1050.0, JPY, 0.0), both(-1050.0, EUR, 100.0)))->toEqual((
          (Ok(m(0.0, JPY)), Ok(m(0.0, JPY))),
          (Ok(m(-1050.0, EUR)), Ok(m(-1050.0, EUR))),
        )),
    )

    testSync(
      "a percent off its scale is refused with Percent's reason",
      () =>
        expect(
          [101.0, -1.0, Float.Constants.nan]->Array.map(
            percent =>
              Money.percentOf(m(1050.0, EUR), ~percent, ~rounding=Down) ==
                Percent.fromFloat(percent)->Result.map(_ => m(0.0, EUR)),
          ),
        )->toEqual([true, true, true]),
    )
  })

  describe("percentIncluded takes the percent an amount holds:", () => {
    let held = (amount, percent) =>
      Money.percentIncluded(m(amount, EUR), ~percent, ~rounding=HalfAwayFromZero)

    testSync(
      "the 19% in €275.15 is €43.93",
      () => expect(held(27515.0, 19.0))->toEqual(Ok(m(4393.0, EUR))),
    )

    testSync(
      "the 19% in €287.00 is €45.82, the 20% €47.83",
      () =>
        expect((held(28700.0, 19.0), held(28700.0, 20.0)))->toEqual((
          Ok(m(4582.0, EUR)),
          Ok(m(4783.0, EUR)),
        )),
    )

    testSync("0% is zero", () => expect(held(28700.0, 0.0))->toEqual(Ok(m(0.0, EUR))))

    testSync(
      "the amount less the result, plus the result, is the amount",
      () =>
        expect(
          [1.0, 99.0, 27515.0, -28700.0, 123457.0]->Array.every(
            amount =>
              [0.0, 7.0, 7.7, 19.0, 20.0, 100.0]->Array.every(
                percent =>
                  [Money.HalfAwayFromZero, Down]->Array.every(
                    rounding =>
                      switch Money.percentIncluded(m(amount, EUR), ~percent, ~rounding) {
                      | Ok(tax) =>
                        Money.add(
                          m(amount, EUR),
                          {...tax, minorUnits: -.tax.minorUnits},
                        )->Result.flatMap(net => Money.add(net, tax)) == Ok(m(amount, EUR))
                      | Error(_) => false
                      },
                  ),
              ),
          ),
        )->toBe(true),
    )

    testSync(
      "a percent off its scale is refused",
      () => expect(held(28700.0, 101.0)->Result.isOk)->toBe(false),
    )
  })

  // Parts that add up: the leftover is handed out, never rounded per part.
  describe("allocateBy splits by ratio into parts that add up:", () => {
    let amounts = r => r->Result.getOr([])->Array.map(part => part.Money.minorUnits)
    let split = (amount, ratios) => amounts(Money.allocateBy(m(amount, EUR), ~ratios))

    testSync(
      "€141.60 by 100, 50 and 27 is €80.00, €40.00 and €21.60",
      () => expect(split(14160.0, [100.0, 50.0, 27.0]))->toEqual([8000.0, 4000.0, 2160.0]),
    )

    testSync(
      "€100.00 by 1 to 2 is €33.33 and €66.67: the larger dropped fraction gets the cent",
      () => expect(split(10000.0, [1.0, 2.0]))->toEqual([3333.0, 6667.0]),
    )

    // Where allocateBy and sharesBy differ.
    testSync(
      "€50.00 by three equal weights is €16.67, €16.67 and €16.66",
      () => expect(split(5000.0, [1.0, 1.0, 1.0]))->toEqual([1667.0, 1667.0, 1666.0]),
    )

    testSync(
      "equal weights give what allocate gives",
      () =>
        expect(
          [1.0, 2.0, 7.0, 1000.0, 1001.0, -1001.0, 999999.0]->Array.every(
            amount =>
              [1, 2, 3, 7, 11]->Array.every(
                into =>
                  Money.allocateBy(m(amount, EUR), ~ratios=Array.make(~length=into, 2.5)) ==
                    Money.allocate(m(amount, EUR), ~into),
              ),
          ),
        )->toBe(true),
    )

    testSync(
      "the parts add up to the amount",
      () =>
        expect(
          [1.0, 7.0, 1000.0, 1001.0, -9999.0, 999999.0]->Array.every(
            amount =>
              [
                [1.0, 2.0],
                [30.0, 70.0],
                [0.1, 0.2, 0.3],
                [3.0, 0.0, 7.0, 11.0],
                [19.99, 4.5],
              ]->Array.every(
                ratios =>
                  Money.allocateBy(m(amount, EUR), ~ratios)->Result.getOr([])->Money.sum ==
                    Some(Ok(m(amount, EUR))),
              ),
          ),
        )->toBe(true),
    )

    testSync(
      "a weight of zero gets nothing and keeps its place",
      () => expect(split(10000.0, [1.0, 0.0, 2.0]))->toEqual([3333.0, 0.0, 6667.0]),
    )

    testSync("one part is the amount", () => expect(split(10000.0, [3.0]))->toEqual([10000.0]))

    testSync(
      "-€100.00 by 1 to 2 splits away from zero",
      () => expect(split(-10000.0, [1.0, 2.0]))->toEqual([-3333.0, -6667.0]),
    )

    testSync(
      "¥10 by 1 to 2 is ¥3 and ¥7",
      () =>
        expect(amounts(Money.allocateBy(m(10.0, JPY), ~ratios=[1.0, 2.0])))->toEqual([3.0, 7.0]),
    )

    testSync(
      "no ratios, a negative one, one not finite and only zeros are refused, each with its reason",
      () =>
        expect(
          [[], [1.0, -1.0], [1.0, Float.Constants.positiveInfinity], [0.0, 0.0]]->Array.map(
            ratios =>
              switch Money.allocateBy(m(10000.0, EUR), ~ratios) {
              | Error(why) =>
                [
                  "no ratios",
                  "not below zero",
                  "not below zero",
                  "every ratio is zero",
                ]->Array.findIndex(reason => why->String.includes(reason))
              | Ok(_) => -1
              },
          ),
        )->toEqual([0, 1, 1, 3]),
    )
  })

  // Shares each rounded: the sum is what the shares make, not the amount.
  describe("sharesBy rounds each share on its own:", () => {
    let shares = (amount, ratios, rounding) =>
      Money.sharesBy(m(amount, EUR), ~ratios, ~rounding)->Result.getOr([])

    testSync(
      "€50.00 over three equal shares is €16.66 each rounded down, €49.98 in all",
      () => {
        let parts = shares(5000.0, [1.0, 1.0, 1.0], Down)
        expect((parts, Money.sum(parts)))->toEqual((
          [m(1666.0, EUR), m(1666.0, EUR), m(1666.0, EUR)],
          Some(Ok(m(4998.0, EUR))),
        ))
      },
    )

    testSync(
      "and €16.67 each rounded half away, €50.01 in all",
      () => {
        let parts = shares(5000.0, [1.0, 1.0, 1.0], HalfAwayFromZero)
        expect((parts, Money.sum(parts)))->toEqual((
          [m(1667.0, EUR), m(1667.0, EUR), m(1667.0, EUR)],
          Some(Ok(m(5001.0, EUR))),
        ))
      },
    )

    testSync(
      "weights that divide evenly give allocateBy's parts",
      () =>
        expect(
          Money.sharesBy(m(14160.0, EUR), ~ratios=[100.0, 50.0, 27.0], ~rounding=Down),
        )->toEqual(Money.allocateBy(m(14160.0, EUR), ~ratios=[100.0, 50.0, 27.0])),
    )

    testSync(
      "a negative amount under down drops the fraction toward zero",
      () =>
        expect(shares(-5000.0, [1.0, 1.0, 1.0], Down))->toEqual([
          m(-1666.0, EUR),
          m(-1666.0, EUR),
          m(-1666.0, EUR),
        ]),
    )

    testSync(
      "the ratios are refused as allocateBy refuses them",
      () =>
        expect(
          [[], [1.0, -1.0], [0.0, 0.0]]->Array.map(
            ratios => Money.sharesBy(m(10000.0, EUR), ~ratios, ~rounding=Down)->Result.isOk,
          ),
        )->toEqual([false, false, false]),
    )
  })

  describe("the schema:", () => {
    let parsed = (raw: JSON.t) =>
      switch raw->S.parseOrThrow(~to=Money.schema) {
      | m => Some(m)
      | exception _ => None
      }
    let parses = raw => parsed(raw)->Option.isSome
    let refusal = (raw: JSON.t) =>
      try {
        let _ = raw->S.parseOrThrow(~to=Money.schema)
        ""
      } catch {
      | JsExn(e) => e->JsExn.message->Option.getOr("")
      | S.Exn(e) => e.message
      }

    let money = (amount, currency) =>
      JSON.Encode.object(
        Dict.fromArray([
          ("amount", JSON.Encode.float(amount)),
          ("currency", JSON.Encode.string(currency)),
        ]),
      )

    testSync(
      "carries the money id",
      () => expect(Money.schema->S.castToUnknown->Semantic.has(~id="money"))->toBe(true),
    )

    // The vocabulary id is a string contract with a consumer in another repo
    // that nothing type-checks across the boundary. Compared to a literal on
    // purpose, exactly as the branded scalars are.
    testSync("and the id is the wire string", () => expect(Semantic.Id.money)->toBe("money"))

    // Money is written down as people say it, and counted in minor units inside.
    testSync(
      "reads an amount as people say it, in the currency's minor units",
      () =>
        expect((
          parsed(money(10.5, "EUR")),
          parsed(money(0.29, "EUR")),
          parsed(money(1000.0, "JPY")),
          parsed(money(-25.5, "EUR")),
        ))->toEqual((
          Some(m(1050.0, EUR)),
          Some(m(29.0, EUR)),
          Some(m(1000.0, JPY)),
          Some(m(-2550.0, EUR)),
        )),
    )

    // Half a cent is not an amount; a sender's amount is never rounded quietly.
    testSync(
      "refuses more decimals than the currency has, saying so",
      () =>
        expect((
          parses(money(0.455, "EUR")),
          parses(money(12.5, "JPY")),
          refusal(money(0.455, "EUR"))->String.includes("0.455 has more decimals than EUR's 2"),
        ))->toEqual((false, false, true)),
    )
    testSync(
      "rejects a non-finite count",
      () => expect(Money.validateMinorUnits(Float.Constants.nan)->Result.isOk)->toBe(false),
    )

    // Why `float` and not `int`: ReScript's `int` is int32, so an `int` count
    // stops at €21,474,836.47. A framework money type that cannot express a
    // €22M total is not one — the same correction `Bytes` already made.
    testSync(
      "reads an amount an int32 of minor units could not hold",
      () => expect(parsed(money(90_000_000.0, "EUR")))->toEqual(Some(m(9_000_000_000.0, EUR))),
    )

    testSync(
      "rejects an unknown currency code",
      () => expect(parses(money(10.0, "QQQ")))->toBe(false),
    )
    testSync(
      "rejects a currency the framework has not admitted",
      () => expect(parses(money(10.0, "AED")))->toBe(false),
    )
    testSync(
      "rejects a lower-case currency code",
      () => expect(parses(money(10.0, "eur")))->toBe(false),
    )

    // The wire form is the amount as people say it and the ISO code, not the
    // count inside nor the variant's ReScript spelling.
    testSync(
      "writes the amount as people say it, and the currency as its three-letter code",
      () =>
        expect((
          m(1050.0, EUR)->Util_Sury.toJson(Money.schema),
          m(1000.0, JPY)->Util_Sury.toJson(Money.schema),
        ))->toEqual((money(10.5, "EUR"), money(1000.0, "JPY"))),
    )

    // A stored amount reads back as itself: one division out, one multiplication
    // and a rounding in, from a cent to a hundred billion euros.
    testSync(
      "every count of minor units reads back as itself",
      () =>
        expect(
          [
            1.0,
            29.0,
            45.0,
            99.0,
            1050.0,
            123456789.0,
            10_000_000_000_000.0,
            9_999_999_999_999.0,
            -2550.0,
          ]->Array.every(
            minorUnits =>
              m(minorUnits, EUR)
              ->Util_Sury.toJson(Money.schema)
              ->JSON.stringify
              ->JSON.parseOrThrow
              ->parsed == Some(m(minorUnits, EUR)),
          ),
        )->toBe(true),
    )
  })
})
