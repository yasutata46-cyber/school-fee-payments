
A blockchain-based platform enabling transparent fee payments between parents and educational institutions, with full visibility into fund allocation and usage.

## Overview

This smart contract creates a decentralized system where parents can pay school fees directly on-chain, track payment status, and view detailed breakdowns of how their contributions are allocated. Schools gain simplified fund management with built-in transparency and automated record-keeping.

## Core Features

### For Parents
- Submit fee payments with student identification
- Track payment history and status
- View fund allocation by category (tuition, activities, infrastructure, etc.)
- Access withdrawal records showing how schools spend collected fees
- Monitor outstanding balances in real-time

### For Schools
- Register as authorized educational institutions
- Set fee structures with customizable categories
- Accept and process incoming payments
- Withdraw funds with category-specific justifications
- Maintain transparent expense records
- Update fee schedules as needed

### For Administrators
- Authorize new school registrations
- Monitor system-wide activity
- Handle dispute resolution
- Pause/resume school operations if needed

## Technical Architecture

The contract maintains:
- School profiles with registration details
- Student payment records linked to parent addresses
- Fee category definitions and allocations
- Withdrawal history with timestamps and purposes
- Payment status tracking (pending, completed, refunded)

## Payment Flow

1. School registers and defines fee structure
2. Parent initiates payment with student ID
3. Funds are recorded with category breakdown
4. School withdraws allocated amounts
5. Withdrawal details become publicly visible
6. Parents can audit complete transaction history

## Security Features

- Role-based access control (admin, school, parent)
- Payment validation and duplicate prevention
- Withdrawal limits tied to collected amounts
- Immutable audit trail
- Emergency pause functionality

## Data Transparency

All participants can query:
- Total fees collected by school
- Individual payment histories
- Withdrawal records with justifications
- Current balances per fee category
- Historical fund usage patterns

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Setup
```bash
clarinet check
clarinet test
```

### Deployment
Configure network settings in `settings/` directory and deploy using Clarinet.

## Contract Functions

**Administrative:** School registration, authorization management
**Payment Processing:** Fee submission, refunds, balance queries
**Fund Management:** Withdrawals, allocation updates
**Reporting:** Payment history, usage statistics, audit trails

## License

MIT
