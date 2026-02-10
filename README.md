
CreditX is a decentralized credit union built on the Stacks blockchain using Clarity smart contracts. It enables members to participate in a trustless savings and lending ecosystem where users can:

- Register as credit union members
- Make deposits and earn interest
- Apply for and receive loans
- Manage their financial activities transparently on-chain

## Key Features

### Member Management
- **Registration**: Users can register as credit union members
- **Member Verification**: Track member status and join dates
- **Membership Requirements**: Minimum deposit requirements for active membership

### Savings & Deposits
- **Deposit Funds**: Members can deposit STX tokens into their accounts
- **Interest Accrual**: Deposits earn interest over time based on configured rates
- **Withdrawal**: Members can withdraw their deposits plus earned interest
- **Balance Tracking**: Real-time balance updates and transaction history

### Lending System
- **Loan Applications**: Members can apply for loans against their deposits
- **Collateral-Based**: Loans are secured by member deposits (overcollateralized)
- **Loan Terms**: Configurable interest rates and repayment periods
- **Repayment**: Structured loan repayment with interest calculations
- **Default Handling**: Automatic collateral liquidation for defaulted loans

### Interest & Financial Management
- **Dynamic Interest Rates**: Separate rates for deposits and loans
- **Compound Interest**: Interest calculations compound over time
- **Fee Structure**: Transaction fees to sustain the credit union operations
- **Treasury Management**: Contract treasury for operational funds

## Smart Contract Architecture

### Main Contract: `credit-union.clar`
The core contract implements all credit union functionality including:
- Member registration and management
- Deposit and withdrawal operations
- Loan origination and management
- Interest calculations and accrual
- Administrative functions

### Key Data Structures
- **Members Map**: Stores member information (balance, join date, status)
- **Loans Map**: Tracks active loans (amount, interest rate, due date)
- **Global Variables**: Interest rates, minimum deposits, treasury balance

### Security Features
- **Ownership Controls**: Administrative functions restricted to contract owner
- **Input Validation**: Comprehensive parameter checking
- **Overflow Protection**: Safe math operations throughout
- **Reentrancy Protection**: State changes before external calls

## Usage

### For Members
1. **Join**: Register as a member with initial deposit
2. **Save**: Make additional deposits to earn interest
3. **Borrow**: Apply for loans against your deposits
4. **Repay**: Make loan payments with calculated interest
5. **Withdraw**: Access your funds plus earned interest

### For Administrators
1. **Configure Rates**: Set deposit and loan interest rates
2. **Manage Treasury**: Handle operational funds
3. **Monitor System**: Track overall credit union health
4. **Emergency Controls**: Pause/unpause system operations

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token Standard**: STX (native Stacks tokens)
- **Minimum Deposit**: 1,000,000 microSTX (1 STX)
- **Default Loan Term**: 180 days (6 months)
- **Interest Calculation**: Annual percentage rate (APR)

## Installation & Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js for testing framework
- Stacks wallet for interaction

### Setup
```bash
git clone <repository-url>
cd CreditX
clarinet check
clarinet test
```

### Testing
```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Deploy to local testnet
clarinet integrate
```

## Contract Interface

### Read-Only Functions
- `get-member(principal)` - Get member information
- `get-loan(principal)` - Get loan details
- `get-deposit-rate()` - Current deposit interest rate
- `get-loan-rate()` - Current loan interest rate
- `get-treasury-balance()` - Treasury funds available

### Public Functions
- `register-member()` - Join the credit union
- `deposit(amount)` - Add funds to account
- `withdraw(amount)` - Remove funds from account
- `apply-for-loan(amount)` - Request a loan
- `repay-loan(amount)` - Make loan payment
- `calculate-interest(principal, rate, days)` - Interest helper

### Admin Functions
- `set-deposit-rate(rate)` - Update deposit APR
- `set-loan-rate(rate)` - Update loan APR
- `emergency-pause()` - Pause contract operations

## Risk Management

- **Overcollateralization**: Loans require 150% collateral ratio
- **Interest Rate Controls**: Rates capped to prevent exploitation
- **Member Limits**: Maximum loan amounts per member
- **Time Locks**: Minimum deposit periods for stability
- **Emergency Stops**: Admin controls for critical situations

## Future Enhancements

- Multi-token support beyond STX
- Governance token for member voting
- Advanced loan products (fixed/variable rates)
- Integration with external credit scoring
- Mobile application interface
- Cross-chain bridge capabilities

## License

This project is open source and available under the [MIT License](LICENSE).

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## Support

For questions, issues, or contributions:
- Create an issue on GitHub
- Join our Discord community
- Check the documentation wiki

---

*CreditX - Democratizing banking through blockchain technology* 🏦⛓️