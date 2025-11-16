
A blockchain-based grant management system that enables transparent and milestone-driven funding for NGO projects. Funders can create grants with specific milestones, and funds are released only when project teams demonstrate progress toward their objectives.

## Overview

This smart contract provides a decentralized platform for managing NGO grants through milestone-based disbursements. Organizations submit projects, funders allocate resources, and milestone validators ensure accountability before each payment release.

## Core Features

- **Grant Creation**: Funders establish grants with defined budgets and milestone structures
- **Project Registration**: NGOs submit project proposals linked to available grants
- **Milestone Tracking**: Projects are divided into verifiable milestones with specific funding amounts
- **Validator System**: Designated validators verify milestone completion before fund release
- **Transparent Disbursement**: All transactions and milestone completions are recorded on-chain
- **Performance Monitoring**: Funders track real-time project progress through milestone achievements

## Key Functions

### For Funders
- Create new grants with total budget and milestone count
- Assign validators to verify project milestones
- Monitor project performance and completion rates
- Release funds upon milestone verification

### For NGOs
- Register projects under available grants
- Submit milestone completion claims
- Receive disbursements upon validation
- Track project funding status

### For Validators
- Review milestone completion submissions
- Approve or reject milestone claims
- Ensure project accountability and transparency

## Contract Architecture

The contract manages four primary data structures:
- **Grants**: Funding pools with total budget and milestone requirements
- **Projects**: NGO initiatives linked to specific grants
- **Milestones**: Individual project checkpoints with assigned funding
- **Disbursements**: Records of all fund releases

## Security Features

- Authorization checks for all critical operations
- Milestone sequence enforcement
- Duplicate validation prevention
- Balance verification before disbursements
- Immutable completion records

## Use Cases

- International development project funding
- Environmental conservation initiative grants
- Education program sponsorships
- Healthcare access project financing
- Community development fund management

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## Technical Requirements

- Clarinet CLI
- Clarity smart contract language
- Stacks blockchain environment

## License

MIT
