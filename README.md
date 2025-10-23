# DAOKit

A comprehensive autonomous organization framework built on the Stacks blockchain featuring treasury management, proposal-based governance, member management, and democratic voting mechanisms.

## Overview

DAOKit is a production-ready smart contract that enables decentralized autonomous organizations (DAOs) to manage collective decision-making and treasury operations on-chain. The framework provides a complete governance system where members can create proposals, vote on organizational decisions, and execute approved actions transparently.

## Features

- **Member Management**: Add and remove members through democratic voting processes
- **Treasury Operations**: Secure treasury management with deposit and withdrawal capabilities
- **Proposal System**: Create and vote on various proposal types including transfers, membership changes, and governance updates
- **Democratic Voting**: Configurable voting thresholds with transparent vote tracking
- **Multiple Proposal Types**: Support for fund transfers, member addition/removal, and threshold adjustments
- **Time-Based Voting**: Proposals have defined voting periods (default 1440 blocks, approximately 10 days)
- **Execution Control**: Proposals can only be executed after voting period ends and if they meet the threshold
- **Security Features**: Built-in checks for member authorization, proposal validation, and treasury protection

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Default Voting Period**: 1440 blocks (~10 days with 10-minute blocks)
- **Minimum Voting Threshold**: 51% (configurable)
- **Maximum Description Length**: 256 ASCII characters

### Proposal Types

The contract supports the following proposal types:

1. **Transfer Proposal** (type: 1) - Transfer STX from treasury to a target address
2. **Add Member Proposal** (type: 2) - Add a new member to the DAO
3. **Remove Member Proposal** (type: 3) - Remove an existing member from the DAO
4. **Change Threshold Proposal** (type: 4) - Modify the voting threshold percentage

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for development tools)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DAOKit
```

2. Navigate to the contract directory:
```bash
cd DAOKit_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check the contract:
```bash
clarinet check
```

## Usage Examples

### Initializing the DAO

The contract deployer must initialize the DAO and become the first member:

```clarity
(contract-call? .DAOKit initialize)
```

### Depositing to Treasury

Any user can deposit STX to the DAO treasury:

```clarity
(contract-call? .DAOKit deposit u1000000) ;; Deposit 1 STX (in microSTX)
```

### Creating a Proposal

Members can create proposals for various actions:

```clarity
;; Create a transfer proposal to send 0.5 STX to a recipient
(contract-call? .DAOKit create-proposal
  u1  ;; proposal-type: transfer
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; target address
  u500000  ;; amount in microSTX
  "Fund community project"  ;; description
)
```

### Voting on a Proposal

Members vote on active proposals:

```clarity
;; Vote in favor of proposal #1
(contract-call? .DAOKit vote-on-proposal u1 true)

;; Vote against proposal #1
(contract-call? .DAOKit vote-on-proposal u1 false)
```

### Executing a Proposal

After the voting period ends, members can execute passed proposals:

```clarity
(contract-call? .DAOKit execute-proposal u1)
```

### Checking Treasury Balance

Anyone can query the current treasury balance:

```clarity
(contract-call? .DAOKit get-treasury-balance)
```

### Checking Member Status

Verify if an address is a DAO member:

```clarity
(contract-call? .DAOKit check-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
Initializes the DAO and adds the contract deployer as the first member.
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`
- **Errors**: `err-owner-only` (u100), `err-already-member` (u102)

#### `add-member (new-member principal)`
Adds a new member to the DAO.
- **Access**: Members only
- **Parameters**:
  - `new-member`: Principal address to add
- **Returns**: `(response bool uint)`
- **Errors**: `err-not-member` (u101), `err-already-member` (u102)

#### `remove-member (member principal)`
Removes an existing member from the DAO.
- **Access**: Members only
- **Parameters**:
  - `member`: Principal address to remove
- **Returns**: `(response bool uint)`
- **Errors**: `err-not-member` (u101)

#### `deposit (amount uint)`
Deposits STX to the DAO treasury.
- **Access**: Public
- **Parameters**:
  - `amount`: Amount in microSTX to deposit
- **Returns**: `(response bool uint)`
- **Errors**: `err-invalid-amount` (u108)

#### `create-proposal (proposal-type uint) (target principal) (amount uint) (description (string-ascii 256))`
Creates a new proposal for DAO voting.
- **Access**: Members only
- **Parameters**:
  - `proposal-type`: Type of proposal (1-4)
  - `target`: Target address for the proposal action
  - `amount`: Amount involved (in microSTX or voting threshold percentage)
  - `description`: Human-readable description (max 256 characters)
- **Returns**: `(response uint uint)` - Returns the new proposal ID
- **Errors**: `err-not-member` (u101), `err-invalid-amount` (u108)

#### `vote-on-proposal (proposal-id uint) (vote-for bool)`
Casts a vote on an active proposal.
- **Access**: Members only
- **Parameters**:
  - `proposal-id`: ID of the proposal to vote on
  - `vote-for`: `true` for yes, `false` for no
- **Returns**: `(response bool uint)`
- **Errors**: `err-not-member` (u101), `err-proposal-not-found` (u103), `err-proposal-expired` (u104), `err-already-voted` (u106)

#### `execute-proposal (proposal-id uint)`
Executes a proposal that has passed voting.
- **Access**: Members only
- **Parameters**:
  - `proposal-id`: ID of the proposal to execute
- **Returns**: `(response bool uint)`
- **Errors**: `err-not-member` (u101), `err-proposal-not-found` (u103), `err-proposal-executed` (u105), `err-insufficient-funds` (u107), `err-proposal-not-passed` (u109), `err-proposal-still-active` (u110)

#### `set-voting-threshold (new-threshold uint)`
Updates the voting threshold percentage required for proposals to pass.
- **Access**: Members only
- **Parameters**:
  - `new-threshold`: New threshold percentage (1-100)
- **Returns**: `(response bool uint)`
- **Errors**: `err-not-member` (u101), `err-invalid-amount` (u108)

#### `emergency-withdraw (amount uint) (recipient principal)`
Emergency withdrawal function for initial setup phase.
- **Access**: Contract owner only
- **Parameters**:
  - `amount`: Amount to withdraw in microSTX
  - `recipient`: Address to receive funds
- **Returns**: `(response bool uint)`
- **Errors**: `err-owner-only` (u100), `err-insufficient-funds` (u107)
- **Warning**: Should be disabled or removed before production use

### Read-Only Functions

#### `get-treasury-balance`
Returns the current treasury balance.
- **Returns**: `(response uint uint)`

#### `get-member-count`
Returns the total number of DAO members.
- **Returns**: `(response uint uint)`

#### `get-proposal-count`
Returns the total number of proposals created.
- **Returns**: `(response uint uint)`

#### `get-voting-threshold`
Returns the current voting threshold percentage.
- **Returns**: `(response uint uint)`

#### `check-member (account principal)`
Checks if an address is a DAO member.
- **Parameters**:
  - `account`: Principal address to check
- **Returns**: `(response bool uint)`

#### `get-proposal (proposal-id uint)`
Retrieves detailed information about a specific proposal.
- **Parameters**:
  - `proposal-id`: ID of the proposal
- **Returns**: `(response (optional {proposal-data}) uint)`

#### `get-vote (proposal-id uint) (voter principal)`
Retrieves a specific vote record.
- **Parameters**:
  - `proposal-id`: ID of the proposal
  - `voter`: Address of the voter
- **Returns**: `(response (optional {vote: bool}) uint)`

#### `has-proposal-passed (proposal-id uint)`
Checks if a proposal has met the voting threshold.
- **Parameters**:
  - `proposal-id`: ID of the proposal
- **Returns**: `(response bool uint)`

## Deployment Guide

### Local Deployment (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy and initialize the contract:
```clarity
(contract-call? .DAOKit initialize)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract using Stacks CLI or web wallet:
```bash
stx call_contract_func <contract-address> DAOKit initialize
```

### Mainnet Deployment

1. Thoroughly test the contract on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize the DAO:
```bash
stx call_contract_func <contract-address> DAOKit initialize
```

5. Consider disabling or removing the `emergency-withdraw` function before mainnet deployment

## Security Notes

### Best Practices

1. **Initialization**: Always call `initialize` immediately after deployment to secure the first member position

2. **Emergency Withdraw**: The `emergency-withdraw` function should be disabled or removed before production use as it provides the contract owner with unilateral treasury access

3. **Voting Threshold**: Carefully consider the voting threshold setting. Lower thresholds make proposals easier to pass but may compromise security

4. **Proposal Validation**: Always verify proposal details before voting, especially transfer amounts and target addresses

5. **Member Management**: Implement additional governance layers for critical member additions/removals

### Known Limitations

1. **One Vote Per Member**: Each member gets one vote regardless of their stake or contribution

2. **No Vote Delegation**: Members must vote directly; there is no delegation mechanism

3. **Fixed Voting Period**: Voting period is set at proposal creation and cannot be modified

4. **No Proposal Cancellation**: Once created, proposals cannot be cancelled, even by the proposer

5. **Sequential Execution**: Proposals must be executed individually after their voting period ends

### Audit Recommendations

Before mainnet deployment, consider:

1. Professional smart contract audit by a reputable firm
2. Extended testnet testing with multiple participants
3. Formal verification of critical functions
4. Community review and feedback period
5. Implementation of additional safety mechanisms (timelock, multi-sig for critical operations)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-member | Caller is not a DAO member |
| u102 | err-already-member | Address is already a member |
| u103 | err-proposal-not-found | Proposal ID does not exist |
| u104 | err-proposal-expired | Voting period has ended |
| u105 | err-proposal-executed | Proposal has already been executed |
| u106 | err-already-voted | Member has already voted on this proposal |
| u107 | err-insufficient-funds | Treasury has insufficient funds |
| u108 | err-invalid-amount | Amount is invalid (zero or out of range) |
| u109 | err-proposal-not-passed | Proposal did not meet voting threshold |
| u110 | err-proposal-still-active | Proposal voting period is still active |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and development purposes. Please review and audit thoroughly before any production use.

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the maintainers.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for decentralized governance.
