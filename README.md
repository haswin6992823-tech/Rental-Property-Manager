# Rental Property Manager

A comprehensive blockchain-based property management system built on the Stacks blockchain using Clarity smart contracts. This decentralized application streamlines tenant management, rent collection, and maintenance request tracking for property managers and landlords.

## Overview

The Rental Property Manager system provides a transparent and automated solution for managing rental properties. It leverages blockchain technology to ensure immutability of records, automated rent collection, and efficient maintenance tracking.

## System Architecture

### Core Contracts

#### 1. Tenant Coordinator
Manages tenant lifecycle and communication:
- **Application Screening**: Process and evaluate tenant applications with scoring
- **Lease Management**: Create, update, and terminate lease agreements
- **Communication Logging**: Track all tenant-manager communications
- **Document Storage**: Store and retrieve tenant-related documents securely

#### 2. Property Operations
Handles financial and operational aspects:
- **Rent Tracking**: Monitor rent payments, due dates, and payment history
- **Maintenance Scheduling**: Schedule and track maintenance requests
- **Expense Recording**: Record and categorize property-related expenses
- **Tax Reporting**: Generate reports for tax purposes

## Features

### Tenant Management
- Digital tenant application submission
- Automated screening process
- Lease agreement creation and storage
- Tenant communication history

### Financial Operations
- Automated rent payment tracking
- Late payment notifications
- Payment history records
- Expense categorization
- Financial reporting

### Maintenance Management
- Maintenance request submission
- Priority-based scheduling
- Status tracking
- Cost recording
- Vendor management

### Reporting & Compliance
- Monthly financial statements
- Tax documentation
- Occupancy reports
- Maintenance logs

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Smart Contract Design

### Data Structures

**Tenant Coordinator:**
- Application records
- Lease agreements
- Communication logs
- Document references

**Property Operations:**
- Payment records
- Maintenance tickets
- Expense entries
- Report generation data

### Security Features

- Role-based access control
- Input validation
- Authorization checks
- Immutable audit trails

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js (v16 or higher)
- Git

### Installation

```bash
git clone https://github.com/haswin6992823-tech/Rental-Property-Manager.git
cd Rental-Property-Manager
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

### Deployment

```bash
clarinet deploy
```

## Usage Examples

### Creating a Lease Agreement
```clarity
(contract-call? .tenant-coordinator create-lease
  tenant-principal
  property-id
  monthly-rent
  lease-duration
  security-deposit)
```

### Recording Rent Payment
```clarity
(contract-call? .property-operations record-payment
  tenant-principal
  amount
  payment-date)
```

### Submitting Maintenance Request
```clarity
(contract-call? .property-operations create-maintenance-request
  property-id
  description
  priority)
```

## Contract Functions

### Tenant Coordinator
- `submit-application`: Submit tenant application
- `approve-application`: Approve/reject applications
- `create-lease`: Create new lease agreement
- `terminate-lease`: End lease agreement
- `log-communication`: Record tenant communication
- `store-document`: Store document reference

### Property Operations
- `record-payment`: Record rent payment
- `track-payment-status`: Check payment status
- `create-maintenance-request`: Submit maintenance request
- `update-maintenance-status`: Update request status
- `record-expense`: Log property expense
- `generate-report`: Create financial reports

## Data Privacy

All sensitive tenant information is stored on-chain with appropriate access controls. Personal data is hashed where appropriate, and only authorized parties can access specific records.

## Roadmap

- [ ] Multi-property support
- [ ] Automated payment reminders
- [ ] Integration with payment processors
- [ ] Mobile application interface
- [ ] Advanced analytics dashboard
- [ ] Multi-signature authorization
- [ ] Escrow functionality for security deposits

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting pull requests.

## License

MIT License - see LICENSE file for details

## Support

For support and questions, please open an issue on GitHub or contact the development team.

## Acknowledgments

Built with Clarity on Stacks blockchain, leveraging the security and transparency of Bitcoin.
