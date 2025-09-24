# NutriFi - Nutrition Token Rewards System 🥗

A blockchain-based nutrition rewards platform that incentivizes healthy food purchases through token rewards built on Stacks using Clarity smart contracts.

## Overview

NutriFi is a decentralized system that rewards users with nutrition tokens for purchasing healthy food items. Users earn points based on the nutritional value of their purchases and can redeem these tokens for rewards or discounts on future healthy food purchases.

## Features

- **Nutrition Token Rewards**: Earn tokens for buying healthy foods
- **Food Category Scoring**: Different point values for various healthy food categories
- **Reward Redemption**: Use accumulated tokens for discounts and rewards
- **Vendor Registration**: Food vendors can join the network to offer rewards
- **Purchase Verification**: Secure purchase validation system
- **Token Management**: Transfer and manage nutrition tokens

## Smart Contracts

### 1. Nutrition Tokens Contract
- Token minting and management for healthy food purchases
- Purchase verification and reward calculation
- Token transfer and balance tracking
- Vendor reward pool management

### 2. Food Categories Contract
- Food category registration and scoring system
- Nutritional value assessment for purchases
- Category-based reward multipliers
- Purchase history tracking

## Getting Started

### Prerequisites
- Clarinet CLI
- Node.js and npm
- Git

### Installation
```bash
git clone <repository-url>
cd nutrifi
npm install
```

### Testing
```bash
clarinet test
npm test
```

### Deployment
```bash
clarinet deploy
```

## Food Categories & Rewards

- **Fruits & Vegetables**: High nutritional value, maximum token rewards
- **Whole Grains**: Moderate rewards for healthy carbohydrate sources
- **Lean Proteins**: Rewards for healthy protein purchases
- **Dairy & Alternatives**: Points for calcium-rich foods
- **Nuts & Seeds**: Rewards for healthy fat sources

## Project Structure
```
nutrifi/
├── contracts/
│   ├── nutrition-tokens.clar
│   └── food-categories.clar
├── tests/
├── settings/
├── package.json
└── Clarinet.toml
```

## Contributing
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests
5. Submit a pull request

## License
MIT License
