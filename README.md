# Coffee-Driven-Architecture

Brews microservices according to your caffeine intake.

## Overview

Coffee-Driven-Architecture is a blockchain-based system built on Stacks that leverages smart contracts to manage service scaling and observability based on coffee consumption patterns. This innovative approach combines the predictable patterns of caffeine intake with automated infrastructure management.

## Architecture

The system consists of two core smart contracts:

### 1. Espresso Scale Manager
The `espresso-scale-manager` contract handles horizontal scaling of services based on coffee consumption. Each double shot of espresso triggers scaling events, allowing the system to automatically adjust resources based on developer caffeine levels.

**Key Features:**
- Dynamic service scaling based on espresso consumption
- Shot tracking and analytics
- Resource allocation optimization
- Consumption-based service provisioning

### 2. Latte Art Observability
The `latte-art-observability` contract provides system health monitoring by analyzing milk foam patterns. This unique approach to observability maps the artistic complexity of latte art to system health metrics.

**Key Features:**
- Visual pattern recognition for system health
- Milk foam complexity analysis
- Health trend tracking
- Anomaly detection through pattern deviation

## Smart Contract Details

Both contracts are written in Clarity, the smart contract language for Stacks blockchain. The contracts are designed to be:

- **Independent**: No cross-contract calls or trait dependencies
- **Efficient**: Optimized for minimal transaction costs
- **Secure**: Following Clarity best practices for safe execution
- **Scalable**: Designed to handle high transaction volumes

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Project Structure

```
Coffee-Driven-Architecture/
├── contracts/           # Smart contract source files
├── tests/              # Contract test files
├── settings/           # Network configuration
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml       # Project configuration
└── package.json        # Node dependencies
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Coffee-Driven-Architecture
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development

Create new contracts:
```bash
clarinet contract new <contract-name>
```

Run tests:
```bash
npm test
```

### Deployment

Deploy to devnet:
```bash
clarinet integrate
```

Deploy to testnet or mainnet using Clarinet's deployment plans.

## Contract API

### Espresso Scale Manager

**Public Functions:**
- `add-espresso-shot`: Register a new espresso consumption event
- `scale-service`: Trigger service scaling based on accumulated shots
- `get-current-scale`: Query current scaling level
- `reset-counter`: Reset the shot counter (admin only)

**Read-Only Functions:**
- `get-total-shots`: Get total espresso shots consumed
- `get-service-status`: Check current service configuration
- `calculate-required-scale`: Calculate scaling needs

### Latte Art Observability

**Public Functions:**
- `record-latte-pattern`: Log a new latte art pattern observation
- `update-health-status`: Update system health based on patterns
- `trigger-alert`: Create health alerts for pattern anomalies
- `clear-alert`: Resolve active health alerts

**Read-Only Functions:**
- `get-health-score`: Retrieve current system health score
- `get-pattern-history`: Query historical pattern data
- `analyze-trend`: Analyze health trends over time

## Use Cases

1. **Development Environment Scaling**: Automatically scale development resources based on team caffeine consumption patterns
2. **System Health Monitoring**: Use creative visual indicators for system health tracking
3. **Resource Optimization**: Correlate developer productivity patterns with infrastructure needs
4. **Fun DevOps**: Gamify infrastructure management through coffee culture

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure contracts pass `clarinet check`
5. Submit a pull request

## Testing

All contracts include comprehensive test coverage. Run the test suite:

```bash
npm test
```

Or test individual contracts:
```bash
clarinet test
```

## Security

Smart contracts handle sensitive operations. Key security considerations:

- All functions validate caller permissions
- Input parameters are strictly validated
- State changes are atomic and safe
- No external dependencies or cross-contract calls

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarinet documentation: https://docs.hiro.so/clarinet

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem. Inspired by the intersection of coffee culture and software development.

---

**Note**: This is an experimental project exploring novel approaches to infrastructure management. Use in production environments at your own discretion.
