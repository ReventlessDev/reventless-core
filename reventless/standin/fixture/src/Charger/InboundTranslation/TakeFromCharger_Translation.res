@@reventless.translation

let translate = async (input: externalInput, ~capabilities as _, ~caller as _) =>
  switch input {
  | Joined({chargerId, name, maxPowerKw}) =>
    Ok([(ChargerId.toString(chargerId), RegisterCharger({chargerId, name, maxPowerKw}))])
  | Reading({readingId, chargerId, sessionId, energyWh, powerW, at}) =>
    Ok([(readingId, RecordReading({readingId, chargerId, sessionId, energyWh, powerW, at}))])
  }
