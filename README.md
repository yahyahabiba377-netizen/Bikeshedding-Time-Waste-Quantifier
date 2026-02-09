# Bikeshedding Time Waste Quantifier

## Overview

The Bikeshedding Time Waste Quantifier is a blockchain-based system designed to track and quantify the most common productivity killers in software development: endless debates about trivial matters and analysis paralysis over naming conventions.

This project implements two smart contracts on the Stacks blockchain using Clarity, providing transparent and immutable tracking of time wasted on non-critical development activities.

## The Problem

Software development teams often fall victim to:
- **Bikeshedding**: Spending disproportionate time on trivial decisions (tabs vs spaces, formatting debates)
- **Naming Paralysis**: Overthinking function and variable names while critical bugs remain unfixed

This system quantifies these wasteful patterns, bringing awareness and accountability to development workflows.

## Smart Contracts

### 1. Tabs vs Spaces Holy War Duration

Measures and records time spent on formatting debates that modern tools like Prettier solve instantly.

**Key Features:**
- Track debate sessions with participant count and duration
- Calculate total time wasted across all debates
- Record debate topics and resolutions
- Generate productivity loss metrics

### 2. Function Naming Paralysis Detector

Monitors how long developers contemplate naming decisions before taking action.

**Key Features:**
- Log naming contemplation sessions
- Track original vs final names chosen
- Measure decision latency
- Identify patterns of overthinking

## Architecture

This system uses two independent Clarity smart contracts deployed on the Stacks blockchain:
- No cross-contract calls or trait dependencies
- Simple, self-contained logic for each contract
- Public functions for logging events
- Read-only functions for querying metrics

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Setup

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Bikeshedding-Time-Waste-Quantifier

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage

### Testing Contracts Locally

```bash
# Check all contracts
clarinet check

# Run contract tests
clarinet test

# Open Clarinet console
clarinet console
```

### Contract Interactions

#### Tabs vs Spaces Holy War Duration

```clarity
;; Log a formatting debate
(contract-call? .tabs-vs-spaces-holy-war-duration log-debate 
  "tabs-vs-spaces" 
  u180 
  u5 
  "prettier")

;; Get total time wasted
(contract-call? .tabs-vs-spaces-holy-war-duration get-total-time-wasted)
```

#### Function Naming Paralysis Detector

```clarity
;; Record a naming session
(contract-call? .function-naming-paralysis-detector log-naming-session
  "handleClickOnButtonForUserProfileUpdate"
  "updateProfile"
  u45)

;; Get session details
(contract-call? .function-naming-paralysis-detector get-session u1)
```

## Data Models

### Debate Record
- Topic: string-ascii (max 100 chars)
- Duration: uint (minutes)
- Participants: uint
- Resolution: string-ascii (max 100 chars)
- Timestamp: uint (block height)

### Naming Session
- Original Name: string-ascii (max 200 chars)
- Final Name: string-ascii (max 200 chars)
- Duration: uint (minutes)
- Developer: principal
- Timestamp: uint (block height)

## Metrics Tracked

### Bikeshedding Metrics
- Total debates logged
- Total time wasted
- Average debate duration
- Most common debate topics

### Naming Paralysis Metrics
- Total naming sessions
- Average contemplation time
- Name length correlation
- Pattern identification

## Development

### Project Structure

```
Bikeshedding-Time-Waste-Quantifier/
├── contracts/
│   ├── tabs-vs-spaces-holy-war-duration.clar
│   └── function-naming-paralysis-detector.clar
├── tests/
│   ├── tabs-vs-spaces-holy-war-duration.test.ts
│   └── function-naming-paralysis-detector.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Commit your changes (`git commit -m 'Add improvement'`)
4. Push to the branch (`git push origin feature/improvement`)
5. Open a Pull Request

## Contract Safety

These contracts implement several safety measures:
- Input validation on all public functions
- Overflow protection using Clarity's built-in uint safety
- Access control for sensitive operations
- Event logging for auditability

## Testing

Run the test suite:

```bash
npm test
```

Tests cover:
- Contract deployment
- Function calls with valid inputs
- Error handling
- Edge cases
- Data integrity

## Deployment

### Testnet Deployment

```bash
# Configure testnet settings
clarinet integrate

# Deploy contracts
clarinet deployments apply -p testnet
```

### Mainnet Deployment

```bash
# Review mainnet configuration
clarinet deployments generate --mainnet

# Deploy to mainnet
clarinet deployments apply -p mainnet
```

## License

MIT License - See LICENSE file for details

## Acknowledgments

- Inspired by real-world development team inefficiencies
- Built with Clarinet by Hiro Systems
- Powered by the Stacks blockchain

## Contact

For questions, issues, or contributions, please open an issue on GitHub.

---

**Remember:** The best way to reduce bikeshedding is to measure it. This project brings accountability to development workflows through blockchain transparency.
