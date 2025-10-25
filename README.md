# InheritanceTrust

A Clarity smart contract for managing estate funds on the Stacks blockchain with multi-party approval mechanisms. This contract enables estate owners to deposit funds that require approval from multiple executors before distribution to authorized beneficiaries.

## Overview

InheritanceTrust provides a secure and transparent way to manage estate funds with built-in governance through multi-signature approvals. The contract ensures that fund distributions require consensus from designated executors, protecting assets and ensuring they are distributed according to the estate owner's intentions.

## Features

- **Multi-Signature Governance**: Configurable approval threshold requiring multiple executors to authorize withdrawals
- **Role-Based Access Control**: Distinct roles for estate owners, executors, and beneficiaries
- **Flexible Estate Management**: Support for multiple estates with independent configurations
- **Transparent Withdrawal Process**: Request-approval-execution workflow for all fund distributions
- **Owner Controls**: Estate owners can add executors, add beneficiaries, and deactivate estates
- **Secure Fund Custody**: STX tokens held securely in the contract until proper authorization
- **Audit Trail**: All approvals and withdrawals tracked on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Version**: 1.0.0
- **Maximum Executors per Estate**: 10
- **Maximum Beneficiaries per Estate**: 10

## Architecture

### Data Structures

**Estates Map**
- `estate-id`: Unique identifier
- `owner`: Principal who created the estate
- `balance`: Current STX balance in micro-STX
- `required-approvals`: Number of executor approvals needed
- `active`: Estate status flag

**Executors Map**
- Tracks authorized executors per estate
- Executors can approve withdrawal requests

**Beneficiaries Map**
- Tracks authorized beneficiaries per estate
- Beneficiaries can request withdrawals

**Withdrawal Requests Map**
- `withdrawal-id`: Unique identifier
- `estate-id`: Associated estate
- `beneficiary`: Recipient principal
- `amount`: Requested amount in micro-STX
- `approvals`: Current approval count
- `executed`: Execution status

**Withdrawal Approvals Map**
- Tracks which executors have approved each withdrawal

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v16 or higher
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InheritanceTrust
```

2. Navigate to the contract directory:
```bash
cd InheritanceTrust_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Creating an Estate

Create a new estate with executors and beneficiaries:

```clarity
(contract-call? .InheritanceTrust create-estate
  (list 'ST1EXECUTOR1 'ST2EXECUTOR2 'ST3EXECUTOR3)  ;; executors
  (list 'ST1BENEFICIARY1 'ST2BENEFICIARY2)           ;; beneficiaries
  u2)                                                 ;; required approvals
```

This creates an estate requiring 2 out of 3 executor approvals for withdrawals.

### Depositing Funds

Deposit STX into an estate:

```clarity
(contract-call? .InheritanceTrust deposit-funds
  u0        ;; estate-id
  u1000000) ;; amount in micro-STX (1 STX)
```

### Requesting a Withdrawal

Beneficiaries can request withdrawals:

```clarity
(contract-call? .InheritanceTrust request-withdrawal
  u0       ;; estate-id
  u500000) ;; amount in micro-STX (0.5 STX)
```

Returns a `withdrawal-id` for tracking.

### Approving a Withdrawal

Executors approve pending withdrawal requests:

```clarity
(contract-call? .InheritanceTrust approve-withdrawal
  u0) ;; withdrawal-id
```

### Executing a Withdrawal

Once sufficient approvals are obtained, anyone can execute:

```clarity
(contract-call? .InheritanceTrust execute-withdrawal
  u0) ;; withdrawal-id
```

The contract automatically transfers funds to the beneficiary if all conditions are met.

### Adding Executors or Beneficiaries

Estate owners can add additional parties:

```clarity
;; Add executor
(contract-call? .InheritanceTrust add-executor
  u0              ;; estate-id
  'ST1NEWEXECUTOR)

;; Add beneficiary
(contract-call? .InheritanceTrust add-beneficiary
  u0                 ;; estate-id
  'ST1NEWBENEFICIARY)
```

### Deactivating an Estate

Estate owners can deactivate estates to prevent new deposits and withdrawals:

```clarity
(contract-call? .InheritanceTrust deactivate-estate
  u0) ;; estate-id
```

## Contract Functions

### Public Functions

#### create-estate
Creates a new estate with specified executors and beneficiaries.

**Parameters:**
- `executors-list` (list 10 principal): List of executor principals
- `beneficiaries-list` (list 10 principal): List of beneficiary principals
- `required-approvals` (uint): Number of approvals needed for withdrawals

**Returns:** `(response uint uint)` - Estate ID on success

**Errors:**
- `ERR-INVALID-THRESHOLD (u108)`: Invalid approval threshold

#### deposit-funds
Deposits STX into an estate.

**Parameters:**
- `estate-id` (uint): Target estate identifier
- `amount` (uint): Amount in micro-STX

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-ESTATE-NOT-FOUND (u101)`: Estate doesn't exist
- `ERR-NOT-AUTHORIZED (u100)`: Estate is inactive

#### request-withdrawal
Creates a withdrawal request (beneficiaries only).

**Parameters:**
- `estate-id` (uint): Estate identifier
- `amount` (uint): Requested amount in micro-STX

**Returns:** `(response uint uint)` - Withdrawal ID on success

**Errors:**
- `ERR-ESTATE-NOT-FOUND (u101)`: Estate doesn't exist
- `ERR-NOT-BENEFICIARY (u104)`: Caller is not an authorized beneficiary
- `ERR-NOT-AUTHORIZED (u100)`: Estate is inactive
- `ERR-INSUFFICIENT-FUNDS (u109)`: Insufficient estate balance

#### approve-withdrawal
Approves a withdrawal request (executors only).

**Parameters:**
- `withdrawal-id` (uint): Withdrawal request identifier

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-WITHDRAWAL-NOT-FOUND (u110)`: Withdrawal doesn't exist
- `ERR-NOT-EXECUTOR (u103)`: Caller is not an authorized executor
- `ERR-ALREADY-APPROVED (u102)`: Executor already approved this withdrawal
- `ERR-ALREADY-EXECUTED (u106)`: Withdrawal already executed

#### execute-withdrawal
Executes a withdrawal with sufficient approvals.

**Parameters:**
- `withdrawal-id` (uint): Withdrawal request identifier

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-WITHDRAWAL-NOT-FOUND (u110)`: Withdrawal doesn't exist
- `ERR-ALREADY-EXECUTED (u106)`: Withdrawal already executed
- `ERR-INSUFFICIENT-APPROVALS (u105)`: Not enough approvals
- `ERR-INSUFFICIENT-FUNDS (u109)`: Insufficient estate balance

#### add-executor
Adds an executor to an estate (owner only).

**Parameters:**
- `estate-id` (uint): Estate identifier
- `executor` (principal): Executor principal to add

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-ESTATE-NOT-FOUND (u101)`: Estate doesn't exist
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not the estate owner

#### add-beneficiary
Adds a beneficiary to an estate (owner only).

**Parameters:**
- `estate-id` (uint): Estate identifier
- `beneficiary` (principal): Beneficiary principal to add

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-ESTATE-NOT-FOUND (u101)`: Estate doesn't exist
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not the estate owner

#### deactivate-estate
Deactivates an estate (owner only).

**Parameters:**
- `estate-id` (uint): Estate identifier

**Returns:** `(response bool uint)`

**Errors:**
- `ERR-ESTATE-NOT-FOUND (u101)`: Estate doesn't exist
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not the estate owner

### Read-Only Functions

#### get-estate
Retrieves estate details.

**Parameters:**
- `estate-id` (uint): Estate identifier

**Returns:** `(optional {...})` - Estate data or none

#### is-executor
Checks if a principal is an authorized executor.

**Parameters:**
- `estate-id` (uint): Estate identifier
- `executor` (principal): Principal to check

**Returns:** `bool`

#### is-beneficiary
Checks if a principal is an authorized beneficiary.

**Parameters:**
- `estate-id` (uint): Estate identifier
- `beneficiary` (principal): Principal to check

**Returns:** `bool`

#### get-withdrawal
Retrieves withdrawal request details.

**Parameters:**
- `withdrawal-id` (uint): Withdrawal identifier

**Returns:** `(optional {...})` - Withdrawal data or none

#### has-approved
Checks if an executor has approved a withdrawal.

**Parameters:**
- `withdrawal-id` (uint): Withdrawal identifier
- `executor` (principal): Executor principal

**Returns:** `bool`

#### get-estate-nonce
Returns the current estate nonce (next estate ID).

**Returns:** `uint`

#### get-withdrawal-nonce
Returns the current withdrawal nonce (next withdrawal ID).

**Returns:** `uint`

## Testing

The project uses Vitest with Clarinet SDK for testing.

### Run Tests

```bash
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

## Deployment Guide

### Local Deployment (Clarinet Console)

1. Start the Clarinet console:
```bash
clarinet console
```

2. The contract is automatically deployed in the console environment.

3. Test contract interactions:
```clarity
(contract-call? .InheritanceTrust get-estate-nonce)
```

### Testnet Deployment

1. Configure your deployment account in `Clarinet.toml`:
```toml
[accounts.deployer]
mnemonic = "your mnemonic here"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet.

2. Configure mainnet settings in `Clarinet.toml`.

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

**Warning**: Mainnet deployments are irreversible. Ensure all testing is complete.

## Security Considerations

### Access Control
- Estate owners have exclusive rights to add executors, beneficiaries, and deactivate estates
- Only authorized beneficiaries can request withdrawals
- Only authorized executors can approve withdrawals
- Anyone can execute a withdrawal once sufficient approvals are obtained

### Fund Security
- Funds are held in the contract using `as-contract` context
- Withdrawals require multi-signature approval based on configured threshold
- Balance checks prevent over-withdrawal
- Executed withdrawals cannot be re-executed

### Best Practices
1. **Choose executors carefully**: Select trusted individuals as executors
2. **Set appropriate thresholds**: Balance security with operational efficiency
3. **Regular audits**: Monitor estate balances and withdrawal requests
4. **Test before mainnet**: Thoroughly test on testnet before mainnet deployment
5. **Deactivate when needed**: Use estate deactivation to prevent unauthorized activity

### Known Limitations
- Maximum 10 executors and 10 beneficiaries per estate
- Approval threshold cannot exceed the number of executors
- Once a withdrawal is executed, it cannot be reversed
- Deactivated estates cannot be reactivated (permanent state)

### Audit Status
This contract has not undergone a formal security audit. Use at your own risk, especially on mainnet.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller not authorized for this action |
| u101 | ERR-ESTATE-NOT-FOUND | Estate ID does not exist |
| u102 | ERR-ALREADY-APPROVED | Executor already approved this withdrawal |
| u103 | ERR-NOT-EXECUTOR | Caller is not an authorized executor |
| u104 | ERR-NOT-BENEFICIARY | Caller is not an authorized beneficiary |
| u105 | ERR-INSUFFICIENT-APPROVALS | Not enough approvals to execute |
| u106 | ERR-ALREADY-EXECUTED | Withdrawal already executed |
| u107 | ERR-ESTATE-EXISTS | Estate already exists (unused) |
| u108 | ERR-INVALID-THRESHOLD | Invalid approval threshold |
| u109 | ERR-INSUFFICIENT-FUNDS | Insufficient funds in estate |
| u110 | ERR-WITHDRAWAL-NOT-FOUND | Withdrawal ID does not exist |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Stacks Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)

## Support

For questions, issues, or feature requests, please open an issue in the repository.
