
## Overview

DonorNet revolutionizes charitable giving by providing:
- **Real-time donation tracking** - Monitor your contributions from donation to impact
- **Transparent usage verification** - See exactly how funds are allocated and spent
- **Organization accountability** - Certified organizations with verified impact reporting
- **Donor confidence** - Immutable records of all transactions and outcomes

## Features

### For Donors
- **Make Donations**: Contribute STX tokens to registered charitable organizations
- **Track Usage**: Monitor how your donations are being allocated and used
- **Verify Impact**: Access transparent reports showing the real-world impact of your contributions
- **Organization Discovery**: Browse verified charitable organizations and their initiatives

### For Organizations
- **Registration**: Register as a verified charitable organization
- **Fund Management**: Allocate received donations to specific projects and initiatives
- **Impact Reporting**: Submit verifiable reports showing how funds were used
- **Transparency Dashboard**: Maintain public accountability through transparent financial records

### For the Ecosystem
- **Immutable Records**: All donations, allocations, and reports stored permanently on-chain
- **Public Verification**: Anyone can verify the authenticity of donations and their usage
- **Trust Building**: Cryptographic proof of charitable impact builds donor confidence

## Smart Contract Architecture

### Core Contract: `donation-tracker.clar`

The main contract implements:

#### Data Structures
- **Organizations**: Registry of verified charitable organizations
- **Donations**: Record of all donor contributions
- **Allocations**: How organizations distribute received funds
- **Impact Reports**: Verified reports of fund usage and outcomes

#### Key Functions
- `register-organization`: Add new charitable organizations to the platform
- `make-donation`: Process donor contributions to organizations
- `allocate-funds`: Organizations assign funds to specific projects
- `submit-impact-report`: Organizations report on fund usage and outcomes
- `verify-donation-usage`: Donors and public can verify fund allocation

#### Security Features
- Organization verification system
- Minimum donation amounts
- Fund allocation tracking
- Impact report validation

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- [Node.js](https://nodejs.org/) (v16 or higher)
- STX wallet for testing

### Installation

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd donor-net
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Run contract checks:
   ```bash
   clarinet check
   ```

4. Run tests:
   ```bash
   clarinet test
   ```

### Development

The contract is located in `contracts/donation-tracker.clar`. Key development commands:

```bash
# Check contract syntax
clarinet check

# Run all tests
clarinet test

# Start local blockchain
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Register an Organization
```clarity
(contract-call? .donation-tracker register-organization "Red Cross" "Humanitarian aid organization")
```

### Make a Donation
```clarity
(contract-call? .donation-tracker make-donation 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000000 "Emergency relief")
```

### Allocate Funds
```clarity
(contract-call? .donation-tracker allocate-funds u1 "Water filtration systems" u500000)
```

### Submit Impact Report
```clarity
(contract-call? .donation-tracker submit-impact-report u1 "Provided clean water to 1000 families")
```

## Contract Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: STX (microSTX)
- **Minimum Donation**: 100,000 microSTX (0.1 STX)
- **Gas Optimization**: Efficient data structures and minimal external calls

## Security Considerations

- All funds are held in contract until allocated
- Organizations must be registered before receiving donations
- Impact reports are timestamped and immutable
- Public verification of all transactions
- No cross-contract calls to minimize attack surface

## Roadmap

- [ ] Multi-token support (BTC, other SIP-10 tokens)
- [ ] Advanced impact metrics and KPIs
- [ ] Integration with external verification services
- [ ] Mobile application for donors and organizations
- [ ] DAO governance for platform parameters

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support:
- Create an issue in this repository
- Join our Discord community
- Email: support@donornet.org

---

**Building trust in charitable giving through blockchain transparency** 🤝