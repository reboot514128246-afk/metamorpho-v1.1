[HIGH] Overvaluation of shares and theft of funds via recovery of lost assets

Vulnerable Code

file:src/MetaMorphoV1_1.sol:765 — _accruedFeeAndAssets()

Root Cause

The MetaMorpho vault tracks "lost assets" (e.g., from bad debt in underlying Morpho markets) using the `lostAssets` variable. When calculating `totalAssets()`, the vault sums the current real assets on Morpho and the `lostAssets`.

However, the logic in `_accruedFeeAndAssets()` only allows `lostAssets` to increase. It never decreases even if the underlying market recovers (e.g., via a donation or interest accrual that offsets previous losses).

```solidity
        // If the vault lost some assets (realTotalAssets decreased), lostAssets is increased.
        if (realTotalAssets < lastTotalAssets - lostAssets) newLostAssets = lastTotalAssets - realTotalAssets;
        // If it did not, lostAssets stays the same.
        else newLostAssets = lostAssets;

        newTotalAssets = realTotalAssets + newLostAssets;
```

When a recovery happens, `realTotalAssets` increases. Since `newLostAssets` remains at its previous high value, `newTotalAssets` becomes greater than the actual principal plus earned interest. This inflates the share price. Early withdrawers can then redeem their shares for more than their fair share of the vault's actual assets, effectively stealing from the remaining depositors who will eventually face a "NotEnoughLiquidity" revert when trying to withdraw their own principal.

Attack Path

1.  Multiple users (e.g., Alice and Bob) deposit assets into the MetaMorpho vault.
2.  A loss occurs in one of the underlying Morpho markets (e.g., bad debt), which is recognized by the vault, increasing `lostAssets`.
3.  The vault's `totalAssets()` remains stable because `realTotalAssets` decreased and `lostAssets` increased by the same amount.
4.  The underlying market partially or fully recovers (e.g., through a donation to the market or interest accrual).
5.  `realTotalAssets` increases, but `lostAssets` is NOT decreased.
6.  The vault's `totalAssets()` is now overvalued (it double-counts the recovered assets: once in `realTotalAssets` and once in `lostAssets`).
7.  Alice (the attacker or just an early withdrawer) redeems her shares. Because of the overvaluation, she receives more assets than she is entitled to.
8.  The vault now has fewer real assets than it should have to satisfy remaining depositors.
9.  Bob tries to withdraw his funds but fails due to `NotEnoughLiquidity`, as Alice has already taken part of his share.

PoC

./run_poc.sh
# Expected output:
# Alice redeems all her 100 shares. They are now worth 125 assets!
# Alice received: 124.999999999999999999 assets
# Remaining real assets in vault: 25.000000000000000001
# Bob tries to redeem his 100 shares (worth 125). He expects 125 but only 25 left!
# [REVERT] NotEnoughLiquidity()

Impact

Users can steal funds from other depositors whenever a market that previously suffered a loss experiences a recovery. This leads to a loss of principal for the remaining honest depositors.

Fix

The `lostAssets` should be decreased when `realTotalAssets` increases beyond the previously expected value (excluding new deposits). A potential fix is to ensure that `realTotalAssets + lostAssets` does not exceed the total assets that would have existed without any loss, adjusted for interest.

Status

CONFIRMED
