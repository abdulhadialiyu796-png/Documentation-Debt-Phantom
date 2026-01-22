# Documentation-Debt-Phantom

A smart contract system that tracks technical debt by managing obfuscation strategies and deadline negotiations in a decentralized manner.

## Overview

Documentation-Debt-Phantom provides a blockchain-based solution for tracking and managing technical debt through two core mechanisms:

1. **Obfuscation Poet**: Manages documentation clarity levels and tracks rewrite operations
2. **Deadline Negotiator**: Handles deadline management and converts rigid deadlines into flexible philosophical frameworks

## Problem Statement

Technical debt often gets buried in forgotten communication channels, making it difficult to track, prioritize, and address systematically. This project creates an immutable, transparent ledger for technical debt tracking and management.

## Architecture

The system consists of two independent smart contracts:

### Obfuscation Poet Contract
- Tracks documentation entries with clarity levels
- Records rewrite operations with timestamps
- Maintains incomprehensibility metrics
- Provides query capabilities for documentation status

### Deadline Negotiator Contract
- Manages project deadlines with flexible states
- Converts rigid deadlines into philosophical questions
- Tracks negotiation history
- Monitors deadline status and extensions

## Features

### Core Functionality

**Obfuscation Poet:**
- Create documentation entries with clarity scoring (0-100)
- Perform rewrite operations that increase incomprehensibility
- Track documentation history and metrics
- Query documentation status and statistics

**Deadline Negotiator:**
- Create and manage project deadlines
- Convert deadlines to philosophical frameworks
- Request and approve deadline extensions
- Track negotiation attempts and outcomes
- Monitor deadline status (active/converted/extended)

### Data Management
- Immutable record keeping on blockchain
- Owner-controlled modifications
- Public read access for transparency
- Efficient data structures for querying

## Technical Stack

- **Language**: Clarity
- **Framework**: Clarinet
- **Blockchain**: Stacks

## Smart Contract Details

### Data Types
- Maps for efficient key-value storage
- Data variables for global state
- Tuples for complex data structures
- Principal-based access control

### Security Features
- Owner-only write operations
- Input validation on all public functions
- Safe arithmetic operations
- Clear error handling with descriptive codes

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd Documentation-Debt-Phantom
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Usage Examples

### Creating Documentation Entry
```clarity
(contract-call? .obfuscation-poet create-documentation
    "API Documentation"
    "Initial API reference docs"
    u75)
```

### Creating Deadline
```clarity
(contract-call? .deadline-negotiator create-deadline
    "Q1 Documentation Sprint"
    u1234567890
    "Complete all API docs by end of Q1")
```

## Contract Functions

### Obfuscation Poet
- `create-documentation`: Add new documentation entry
- `rewrite-documentation`: Increase incomprehensibility
- `get-documentation`: Retrieve documentation details
- `get-clarity-score`: Check current clarity level

### Deadline Negotiator
- `create-deadline`: Set new project deadline
- `convert-to-question`: Transform deadline to philosophical format
- `request-extension`: Request deadline extension
- `get-deadline-status`: Check deadline state

## Error Codes

- `u100`: Unauthorized access
- `u101`: Not found
- `u102`: Invalid input
- `u103`: Already exists
- `u104`: Invalid state transition

## Development Roadmap

- [x] Core contract implementation
- [x] Basic functionality
- [ ] Enhanced querying capabilities
- [ ] Integration with external oracles
- [ ] Advanced analytics features

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.

---

**Co-Authored-By: Warp <agent@warp.dev>**
