## Summary

This PR introduces the core smart contract infrastructure for the Rental Property Manager system, implementing blockchain-based tenant management and property operations functionality.

## Changes

### New Contracts

**tenant-coordinator.clar** (324 lines)
- Application screening system with automated scoring algorithm
- Lease lifecycle management (creation, termination)
- Communication logging between tenants and managers
- Document storage with cryptographic references
- Role-based access control for property managers

**property-operations.clar** (391 lines)
- Rent payment tracking with automated late fee calculation
- Maintenance request system with priority levels
- Expense recording and categorization
- Tax report generation
- Payment history tracking per tenant

### Key Features

#### Tenant Coordination
- **Application Processing**: Submit and review tenant applications with credit score, income, and reference verification
- **Screening Algorithm**: Weighted scoring system (40% credit, 35% income, 25% references)
- **Lease Management**: Create, view, and terminate lease agreements
- **Communication**: Log all tenant-manager interactions with message hashing
- **Documents**: Store document references with cryptographic hashes

#### Property Operations
- **Payment Management**: Create payment records, track status, calculate late fees (0.5% per day)
- **Maintenance Workflow**: Submit requests with priority levels, assign to vendors, track completion
- **Expense Tracking**: Record expenses by category with tax-deductible flags
- **Financial Reporting**: Generate tax reports with income/expense summaries
- **History**: Maintain payment history including missed payments

### Technical Details

**Data Structures:**
- 5 data maps in tenant-coordinator
- 5 data maps in property-operations
- Comprehensive error handling with descriptive error codes
- Read-only functions for safe data retrieval

**Security:**
- Authorization checks on all manager-only functions
- Input validation for all public functions
- Immutable audit trails
- Proper use of optional types for nullable fields

**Contract Architecture:**
- No cross-contract dependencies
- Clean separation of concerns
- Simple, maintainable code structure
- 150+ lines per contract as specified

### Testing

All contracts pass `clarinet check` validation with only standard warnings for unchecked data (expected behavior for public function parameters).

## Contract Functions

### tenant-coordinator
- `authorize-manager`: Grant property manager permissions
- `submit-application`: Tenants submit rental applications
- `review-application`: Managers approve/reject applications
- `create-lease`: Managers create new lease agreements
- `terminate-lease`: End lease with reason logging
- `log-communication`: Record tenant-manager communications
- `store-document`: Save document references

### property-operations
- `authorize-manager`: Grant property manager permissions
- `create-payment-record`: Set up scheduled rent payments
- `record-payment`: Log completed payments with late fees
- `create-maintenance-request`: Submit maintenance needs
- `update-maintenance-request`: Managers update request status
- `record-expense`: Log property expenses
- `generate-tax-report`: Create financial summaries

## Impact

This implementation provides a solid foundation for decentralized property management with:
- Transparent record-keeping
- Automated payment tracking
- Efficient maintenance coordination
- Comprehensive financial reporting
- Immutable audit trails

## Next Steps

- Unit test implementation
- Integration with frontend interface
- Multi-property support
- Payment processor integration
