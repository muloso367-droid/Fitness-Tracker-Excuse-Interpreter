# Fitness Tracker Excuse Interpreter

A Clarity smart contract system that translates "rest day" from a vibe into a data type. This blockchain-based fitness tracking system helps interpret workout excuses through intelligent sensor fusion and weather classification.

## Overview

The Fitness Tracker Excuse Interpreter consists of two interconnected smart contracts that work together to analyze and categorize workout avoidance behaviors:

1. **Shoe Proximity Sensor Fusion** - Infers workout intent from the distance between you and your sneakers
2. **Weather or Wither Classifier** - Distinguishes 'too windy' from 'too whiny'

## System Architecture

### Shoe Proximity Sensor Fusion Contract

This contract tracks the physical proximity between users and their workout shoes, using this data to infer genuine workout intent versus avoidance behavior.

**Key Features:**
- Distance-based intent tracking
- Historical proximity logging
- Accountability scoring system
- Configurable distance thresholds
- User-specific shoe tracking

### Weather or Wither Classifier Contract

This contract analyzes weather-related workout excuses, determining whether environmental conditions genuinely prevent exercise or if the user is simply unmotivated.

**Key Features:**
- Multi-factor weather analysis
- Excuse pattern recognition
- Historical excuse tracking
- Weather severity thresholds
- User accountability metrics

## Smart Contract Capabilities

### Data Structures
- User profiles with fitness tracking
- Proximity event logging
- Weather condition records
- Excuse classification history
- Statistical analysis data

### Core Functions
- Track shoe proximity events
- Record weather conditions
- Classify excuse legitimacy
- Generate accountability reports
- Update user profiles
- Query historical data

## Use Cases

1. **Personal Accountability** - Self-monitoring workout commitment
2. **Fitness Challenges** - Competitive excuse tracking between friends
3. **Trainer Tools** - Coaches tracking client commitment levels
4. **Insurance Incentives** - Verifiable fitness engagement data
5. **Research** - Behavioral pattern analysis

## Technical Stack

- **Blockchain**: Stacks blockchain
- **Language**: Clarity smart contracts
- **Framework**: Clarinet development environment
- **Testing**: Clarinet test suite

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Fitness-Tracker-Excuse-Interpreter

# Install dependencies
npm install

# Run syntax check
clarinet check

# Run tests
clarinet test
```

### Contract Deployment

```bash
# Check contract syntax
clarinet check

# Run local development console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Contract Interaction

### Shoe Proximity Sensor Fusion

```clarity
;; Register a shoe proximity event
(contract-call? .shoe-proximity-sensor-fusion record-proximity u50 tx-sender)

;; Check user's current intent score
(contract-call? .shoe-proximity-sensor-fusion get-intent-score tx-sender)
```

### Weather or Wither Classifier

```clarity
;; Submit a weather-based excuse
(contract-call? .weather-or-wither-classifier submit-excuse "too windy" u45 tx-sender)

;; Get excuse legitimacy classification
(contract-call? .weather-or-wither-classifier classify-excuse u1)
```

## Data Privacy

All user data is stored on-chain with the following considerations:
- Users control their own data
- Pseudonymous principal addresses
- Transparent historical records
- No off-chain data dependencies

## Security Considerations

- All functions include proper authorization checks
- Input validation on all parameters
- Protection against overflow/underflow
- Access control for administrative functions
- Immutable contract logic after deployment

## Testing

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/shoe-proximity-sensor-fusion_test.ts

# Run with coverage
clarinet test --coverage
```

## Contributing

Contributions are welcome! Please ensure:
- All tests pass
- Code follows Clarity best practices
- Documentation is updated
- Commit messages are descriptive

## Project Structure

```
Fitness-Tracker-Excuse-Interpreter/
├── contracts/
│   ├── shoe-proximity-sensor-fusion.clar
│   └── weather-or-wither-classifier.clar
├── tests/
│   ├── shoe-proximity-sensor-fusion_test.ts
│   └── weather-or-wither-classifier_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Roadmap

- [ ] Mobile app integration
- [ ] IoT sensor connectivity
- [ ] Machine learning excuse prediction
- [ ] Social features and leaderboards
- [ ] Gamification elements
- [ ] Integration with popular fitness apps

## License

MIT License

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain.

---

**Note**: This is a blockchain-based accountability system. While humorous in concept, it demonstrates real smart contract capabilities for tracking, classification, and data analysis on-chain.
