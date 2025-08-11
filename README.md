# VaultStable Protocol

[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Clarity Version](https://img.shields.io/badge/Clarity-3.0-orange.svg)](https://docs.stacks.co/clarity)
[![Stacks](https://img.shields.io/badge/Built%20on-Stacks-purple.svg)](https://stacks.org)

## Overview

VaultStable represents a revolutionary approach to decentralized finance, offering users the ability to mint synthetic stablecoins backed by Bitcoin collateral through an innovative vault-based architecture. The protocol features dynamic risk management, real-time oracle integration, and community-driven governance mechanisms that ensure stability and security in volatile market conditions.

## Key Features

- **🏛️ Vault-Based Architecture**: Secure, isolated collateral management with unique vault IDs
- **⚡ Multi-Tiered Liquidation Engine**: Progressive risk assessment with autonomous liquidation
- **📊 Dynamic Risk Management**: Adaptive collateralization ratios based on market volatility
- **🔗 Decentralized Oracle Integration**: Real-time Bitcoin price feeds for accurate valuations
- **⚖️ Governance-Driven Parameters**: Community-controlled protocol optimization
- **⛽ Gas-Optimized Operations**: Efficient vault management system for cost-effective transactions
- **🛡️ Enhanced Security**: Comprehensive validation and authorization mechanisms

## Protocol Specifications

### Core Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| Collateralization Ratio | 150% | Minimum collateral required for minting |
| Liquidation Threshold | 125% | Trigger point for vault liquidation |
| Minting Fee | 0.5% (50 bps) | Fee charged on stablecoin minting |
| Redemption Fee | 0.5% (50 bps) | Fee charged on stablecoin redemption |
| Max Mint Limit | 1,000,000 vUSD | Anti-spam protection limit |

### Stablecoin Details

- **Name**: VaultStable USD
- **Symbol**: vUSD
- **Standard**: SIP-010 Compatible
- **Backing**: Bitcoin Collateral
- **Peg**: 1:1 USD

## Architecture

### Smart Contract Structure

```text
contracts/
├── vault-stable.clar          # Main protocol contract
└── traits/
    └── sip-010-token.clar     # Token standard implementation
```

### Key Components

1. **Vault Management System**
   - Unique vault creation and management
   - Collateral tracking and validation
   - Owner authorization controls

2. **Oracle Network**
   - Authorized price oracle registration
   - BTC price feed updates with validation
   - Price staleness and boundary checks

3. **Minting Engine**
   - Over-collateralized stablecoin creation
   - Real-time collateralization ratio checking
   - Fee calculation and collection

4. **Liquidation Engine**
   - Automated liquidation triggers
   - Collateral seizure mechanisms
   - Outstanding debt settlement

5. **Governance System**
   - Parameter adjustment capabilities
   - Oracle authorization management
   - Protocol upgrade mechanisms

## Installation & Setup

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) v2.0+
- [Node.js](https://nodejs.org/) v18+
- [Git](https://git-scm.com/)

### Local Development

1. **Clone the repository**

   ```bash
   git clone https://github.com/nathaniel-bassey/vault-stable.git
   cd vault-stable
   ```

2. **Install dependencies**

   ```bash
   npm install
   ```

3. **Run tests**

   ```bash
   npm test
   ```

4. **Check contracts**

   ```bash
   clarinet check
   ```

5. **Start local development**

   ```bash
   clarinet console
   ```

## Usage Guide

### Creating a Vault

```clarity
;; Create a new vault with BTC collateral
(contract-call? .vault-stable create-vault u10000000) ;; 0.1 BTC collateral
```

### Minting Stablecoins

```clarity
;; Mint vUSD against vault collateral
(contract-call? .vault-stable mint-stablecoin 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; vault owner
  u1                                            ;; vault ID  
  u5000                                         ;; mint 50 vUSD
)
```

### Redeeming Stablecoins

```clarity
;; Redeem vUSD to release collateral
(contract-call? .vault-stable redeem-stablecoin
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; vault owner
  u1                                            ;; vault ID
  u2500                                         ;; redeem 25 vUSD
)
```

### Oracle Price Updates

```clarity
;; Update BTC price (authorized oracles only)
(contract-call? .vault-stable update-btc-price
  u4500000000000  ;; $45,000 USD per BTC
  u1234567890     ;; timestamp
)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 1000 | ERR-NOT-AUTHORIZED | Insufficient permissions |
| 1001 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| 1002 | ERR-INVALID-COLLATERAL | Invalid collateral amount |
| 1003 | ERR-UNDERCOLLATERALIZED | Below minimum collateral ratio |
| 1004 | ERR-ORACLE-PRICE-UNAVAILABLE | Oracle price feed unavailable |
| 1005 | ERR-LIQUIDATION-FAILED | Liquidation conditions not met |
| 1006 | ERR-MINT-LIMIT-EXCEEDED | Exceeds maximum minting limit |
| 1007 | ERR-INVALID-PARAMETERS | Invalid function parameters |
| 1008 | ERR-UNAUTHORIZED-VAULT-ACTION | Unauthorized vault operation |

## Testing

The project includes comprehensive test suites covering:

- Vault creation and management
- Collateralization ratio calculations
- Liquidation scenarios
- Oracle price feed integration
- Governance parameter updates

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch

# Check contract syntax
clarinet check
```

### Test Structure

```text
tests/
├── vault-stable.test.ts       # Main protocol tests
├── oracle.test.ts             # Oracle functionality tests
├── liquidation.test.ts        # Liquidation engine tests
└── governance.test.ts         # Governance mechanism tests
```

## Security Considerations

### Implemented Security Measures

1. **Authorization Controls**
   - Owner-only administrative functions
   - Vault ownership validation
   - Oracle authorization requirements

2. **Input Validation**
   - Parameter boundary checking
   - Price staleness verification
   - Overflow protection

3. **Economic Security**
   - Over-collateralization requirements
   - Liquidation threshold enforcement
   - Anti-spam minting limits

4. **Oracle Security**
   - Multi-oracle support framework
   - Price feed validation
   - Timestamp verification

### Known Considerations

- Oracle price feed dependency
- Market volatility impact on liquidations
- Governance centralization during initial phase

## Deployment

### Testnet Deployment

```bash
# Deploy to Stacks testnet
clarinet deployments apply -p testnet
```

### Mainnet Deployment

```bash
# Deploy to Stacks mainnet (use with caution)
clarinet deployments apply -p mainnet
```

## API Reference

### Public Functions

#### Vault Management

- `create-vault(collateral-amount)` - Create new vault
- `mint-stablecoin(vault-owner, vault-id, mint-amount)` - Mint vUSD
- `redeem-stablecoin(vault-owner, vault-id, redeem-amount)` - Redeem vUSD

#### Oracle Management

- `add-btc-price-oracle(oracle)` - Add authorized oracle
- `update-btc-price(price, timestamp)` - Update BTC price

#### Liquidation

- `liquidate-vault(vault-owner, vault-id)` - Liquidate undercollateralized vault

#### Governance

- `update-collateralization-ratio(new-ratio)` - Update collateral requirements

### Read-Only Functions

- `get-latest-btc-price()` - Get current BTC price
- `get-vault-details(vault-owner, vault-id)` - Get vault information
- `get-total-supply()` - Get total vUSD supply

## Roadmap

### Phase 1: Core Protocol ✅

- Basic vault functionality
- Oracle integration
- Liquidation engine

### Phase 2: Enhanced Features (Current)

- Advanced liquidation mechanisms
- Governance token integration
- Fee optimization

### Phase 3: Ecosystem Expansion

- Multi-collateral support
- DeFi integrations
- Cross-chain bridging

### Phase 4: Advanced Features

- Algorithmic interest rates
- Insurance mechanisms
- Layer 2 scaling solutions

## Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details on:

- Code style and standards
- Pull request process
- Issue reporting
- Development workflow

### Development Workflow

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Run the full test suite
5. Submit a pull request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
