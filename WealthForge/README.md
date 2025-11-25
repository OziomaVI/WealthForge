# WealthForge - Progressive Asset Building Engine

A Clarity smart contract for the Stacks blockchain that enables systematic financial growth through forge-based asset accumulation with objective-driven targets.

## Overview

WealthForge provides an innovative framework for wealth building by allowing users to create personalized asset forges with specific objectives, track their progress through batch-based contributions, and accumulate financial assets incrementally. The protocol promotes disciplined asset building while maintaining controlled liquidation capabilities.

## Features

### Core Functionality

- **Asset Forges**: Create customized forge mechanisms with specific objective levels
- **Flexible Batching**: Forge assets in batches of any amount according to your capacity
- **Real-time Progress Monitoring**: Track progress level and remaining gap to objectives
- **Asset Liquidation System**: Access accumulated assets with a minimal liquidation charge (default 1%)
- **Complete Journal History**: Full record of all forging activities, liquidations, and bonuses

### Advanced Features

- **Dynamic Objective Updates**: Adjust financial objectives as targets evolve
- **Forge Status Control**: Activate or deactivate forges by toggling status
- **Bonus Distribution**: Forge master can award bonus tokens to incentivize consistency
- **Comprehensive Statistics**: Track total forged, liquidated, and bonus tokens earned
- **Auto-forge Mode**: Enable automatic forging of bonuses (configuration only)

## Contract Architecture

### Data Maps

1. **asset-forges**: Stores forge configuration and current state for each builder
2. **builder-stats**: Tracks cumulative forging, liquidation, and bonus data
3. **forge-journal**: Complete record of all forge operations
4. **builder-journal-count**: Counter for journal entry IDs per builder

### Key Functions

#### Public Functions

- `create-forge`: Initialize a new asset forge with custom parameters
- `forge-batch`: Add assets to your forge pool
- `liquidate-assets`: Withdraw assets (subject to liquidation charge)
- `update-objective`: Modify your forge objective level
- `toggle-forge-status`: Activate or deactivate your forge
- `award-bonus`: (Master only) Grant bonus tokens to builders

#### Read-Only Functions

- `get-forge-info`: Retrieve complete forge information
- `get-builder-stats`: View cumulative statistics
- `calculate-forge-progress`: Get progress level and remaining gap
- `get-journal-entry`: Look up specific journal details
- `get-liquidation-charge`: Check current liquidation charge rate

## Usage Examples

### Creating a Forge

```clarity
(contract-call? .wealthforge create-forge 
  "Wealth Builder Pro" 
  u20000000000  ;; Objective: 20000 STX
  u500000000    ;; Suggested batch: 500 STX
  u4320         ;; Batch frequency: ~30 days
  true          ;; Auto-forge enabled
)
```

### Forging a Batch

```clarity
(contract-call? .wealthforge forge-batch u750000000) ;; Forge 750 STX
```

### Checking Forge Progress

```clarity
(contract-call? .wealthforge calculate-forge-progress tx-sender)
;; Returns: { progress-level: u6250, remaining-gap: u7500000000 }
;; (62.5% complete, 7500 STX remaining)
```

### Liquidating Assets

```clarity
(contract-call? .wealthforge liquidate-assets u2000000000) ;; Liquidate 2000 STX
;; Returns net amount after 1% charge: u1980000000 (1980 STX)
```

## Fee Structure

- **Liquidation Charge**: 1% (100 basis points) by default
- **Maximum Charge**: Capped at 10% (1000 basis points)
- **Charge Adjustment**: Only forge master can modify

The liquidation charge encourages long-term asset accumulation while still permitting access during financial needs.

## Security Features

- **Master-only Functions**: Administrative operations restricted to forge deployer
- **Input Validation**: All parameters validated for correctness and safety
- **Asset Verification**: Prevents over-liquidation beyond accumulated assets
- **Status Control**: Builders can deactivate their forges independently at any time

## Error Codes

- `u100`: Master-only function called by unauthorized party
- `u101`: Forge not found for specified builder
- `u102`: Forge already exists for builder
- `u103`: Insufficient assets for liquidation request
- `u104`: Invalid amount parameter provided
- `u105`: Forge is currently inactive/deactivated
- `u106`: Unauthorized call attempted

## Use Cases

- **Long-term Wealth Accumulation**: Build substantial assets through consistent forging
- **Investment Portfolio Building**: Systematic investment in crypto assets
- **Emergency Reserve Creation**: Forge a financial safety net over time
- **Business Capital Formation**: Accumulate startup or expansion capital
- **Retirement Asset Building**: Long-term financial security planning
- **Goal-based Savings**: Forge assets for specific major purchases or milestones

## Architecture Benefits

- **Gas Efficient**: Optimized for minimal transaction costs
- **Scalable Design**: Ready for high-volume usage
- **Modular Structure**: Easy to extend with additional features
- **Clear Separation**: Clean distinction between forge operations and admin functions
