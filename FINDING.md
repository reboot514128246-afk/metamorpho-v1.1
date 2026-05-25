# [CRITICAL] Share Price Inflation via Market Removal/Re-addition

## Vulnerable Code
`MetaMorphoV1_1.sol:335` — `_setCap()`

## Root Cause
The vulnerability stems from an inconsistency in how `lastTotalAssets` and `lostAssets` are handled when a market is removed and then re-added to the vault.

1. When a market is removed from the `withdrawQueue` in `updateWithdrawQueue`, its supply assets are effectively removed from the vault's "real" assets. However, if the market still has supply on it (which is allowed if a removal was previously submitted and the timelock elapsed), these assets are added to `lostAssets` during the next interest accrual (in `_accruedFeeAndAssets`).
2. `totalAssets()` is calculated as `realTotalAssets + lostAssets`.
3. When the market is later re-added (by setting a non-zero cap in `_setCap`), the following code is executed:
```solidity
// Take into account assets of the new market without applying a fee.
_updateLastTotalAssets(lastTotalAssets + MORPHO.expectedSupplyAssets(marketParams, address(this)));
```
This increases `lastTotalAssets` (and thus `totalAssets()`) by the assets currently in the market. However, the `lostAssets` value, which already accounts for these assets as "lost", is **not** decreased.

Consequently, the assets in that market are double-counted in `totalAssets()`: once in `realTotalAssets` (because the market is back in the `withdrawQueue`) and once in `lostAssets`.

## Attack Path
1. Attacker and other victims deposit assets into the vault.
2. Curator/Owner sets a market's cap to 0 and submits it for removal.
3. Once the timelock elapses, the Allocator calls `updateWithdrawQueue` to remove the market from the vault. Crucially, they do **not** withdraw the funds from Morpho Blue before doing so.
4. The next vault interaction (e.g., a small deposit) triggers `_accrueInterest()`, which calls `_accruedFeeAndAssets()`. Since `realTotalAssets` has decreased but `lastTotalAssets` hasn't, `lostAssets` increases by the amount of funds left in the removed market. `totalAssets()` remains roughly the same.
5. The Curator/Owner re-enables the market by calling `submitCap` with a non-zero value.
6. `_setCap` is called, which increases `lastTotalAssets` by the amount of funds in the market.
7. Now, `totalAssets()` (which is `realTotalAssets + lostAssets`) has increased by the amount of funds in that market, because `realTotalAssets` now includes that market again, but `lostAssets` still contains the "loss" recorded in step 4.
8. The share price is now inflated. The attacker (who can be the same as the Curator/Allocator or just a user) can redeem their shares for a much larger amount of assets than they deposited.

## PoC
```bash
./run_poc.sh
# Expected output:
# Vault totalAssets: 200000000000000000000
# ...
# Vault totalAssets after removal: 200000000000000000000
# ...
# Vault totalAssets after re-enabling: 400000000000000000000
# VULNERABILITY CONFIRMED: totalAssets inflated!
# Attacker assets value: 199999999999999999999
# Profit for attacker: 99999999999999999999
```

## Impact
Critical. This vulnerability allows for the total drain of the vault's assets. A malicious or compromised Curator/Allocator can arbitrarily inflate the share price and steal all funds from other depositors.

## Fix
In `_setCap`, when re-enabling a market, the `lostAssets` should be decreased by the amount of assets being added back to the "real" assets, up to the current value of `lostAssets`.

```solidity
if (!marketConfig.enabled) {
    // ...
    uint256 assets = MORPHO.expectedSupplyAssets(marketParams, address(this));
    _updateLastTotalAssets(lastTotalAssets + assets);
    lostAssets = lostAssets.zeroFloorSub(assets); // Decrease lostAssets
    // ...
}
```

## Status
CONFIRMED
