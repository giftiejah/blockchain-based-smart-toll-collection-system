# Blockchain-Based Smart Toll Collection System

An automated toll payment system using blockchain to ensure transparency, prevent fraud, and reduce delays at toll gates, built on the Stacks blockchain using Clarity smart contracts.

## Overview

This system revolutionizes toll collection by leveraging blockchain technology to provide automated, transparent, and fraud-resistant toll payments. Vehicles equipped with unique blockchain tags can pass through toll checkpoints seamlessly, with payments processed automatically and recorded immutably on the blockchain.

## Features

### Vehicle Tag Registry
- Register vehicles with unique blockchain-based tags
- Link vehicles to owner accounts for automated payments
- Track vehicle registration status and validity
- Manage tag lifecycle (activation, deactivation, renewal)

### Automated Toll Payments
- Process toll payments automatically as vehicles pass checkpoints
- Support for variable toll rates based on vehicle type and location
- Real-time balance verification and payment processing
- Comprehensive payment history and audit trails

## Smart Contracts

### vehicle-tag-registry.clar
Manages vehicle registration and blockchain tag assignment:
- Vehicle tag creation and registration
- Owner-tag association and verification
- Tag status management (active/inactive/expired)
- Vehicle classification for toll rate determination
- Tag transfer and renewal operations

### toll-payment-contract.clar
Handles automated toll payment processing:
- Checkpoint registration and management
- Real-time toll calculation based on vehicle type
- Automatic payment deduction and recording
- Payment history and analytics
- Balance management and top-up functionality

## Technology Stack

- **Blockchain**: Stacks (Bitcoin-secured)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite with Vitest

## Benefits

### For Commuters
- **Zero Wait Time**: Drive through without stopping for payment
- **Transparent Charges**: All toll rates and payments recorded on blockchain
- **Payment History**: Complete audit trail of all transactions
- **Multiple Payment Options**: Pre-paid balance or automatic deduction

### For Operators
- **Fraud Prevention**: Immutable blockchain records prevent tampering
- **Cost Reduction**: Automated processing reduces operational costs
- **Real-Time Monitoring**: Instant visibility into toll collection
- **Data Analytics**: Comprehensive traffic and revenue insights

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/giftiejah/blockchain-based-smart-toll-collection-system.git

# Navigate to project directory
cd blockchain-based-smart-toll-collection-system

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development console
clarinet console
```

## Usage

### Registering a Vehicle

```clarity
(contract-call? .vehicle-tag-registry register-vehicle
  "ABC123XYZ"
  "sedan"
  "John Doe"
)
```

### Processing Toll Payment

```clarity
(contract-call? .toll-payment-contract process-toll-payment
  "ABC123XYZ"
  u1
  u50
)
```

## Project Structure

```
blockchain-based-smart-toll-collection-system/
├── contracts/
│   ├── vehicle-tag-registry.clar
│   └── toll-payment-contract.clar
├── tests/
│   ├── vehicle-tag-registry.test.ts
│   └── toll-payment-contract.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Testing

The project includes comprehensive test suites for all contracts:

```bash
npm test
```

## Deployment

Deploy to different networks using Clarinet:

```bash
# Deploy to devnet
clarinet deployments generate --devnet

# Deploy to testnet
clarinet deployments generate --testnet
```

## Security Considerations

- Vehicle tags are cryptographically secured and unique
- Only authorized toll operators can register checkpoints
- Payment records are immutable once created
- Balance verification prevents insufficient fund transactions
- Owner authentication required for sensitive operations

## Use Cases

1. **Highway Toll Collection**: Automated payment on expressways
2. **Bridge and Tunnel Tolls**: Seamless transit through infrastructure
3. **Congestion Pricing**: Dynamic pricing in urban areas
4. **Parking Facilities**: Automated entry and exit payments
5. **Multi-Modal Transportation**: Integration with public transit systems

## Roadmap

- [ ] Mobile app for balance management
- [ ] Integration with existing payment systems
- [ ] Multi-currency support
- [ ] Dynamic pricing based on traffic conditions
- [ ] Analytics dashboard for operators
- [ ] Vehicle classification using AI/ML

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## License

MIT License

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and Clarinet by Hiro Systems
Powered by Stacks blockchain and secured by Bitcoin
