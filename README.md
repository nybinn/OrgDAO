# OrgDAO

Institutional governance protocol for organizational policy adoption and strategic planning decisions via stakeholder voting and execution timelocks.

## Overview

OrgDAO is a Clarity smart contract built for the Stacks blockchain that enables decentralized governance for organizations. The protocol allows stakeholders to propose, vote on, and execute organizational decisions through a transparent and secure on-chain governance process with built-in execution timelocks for added security.

## Features

- **Stakeholder Management**: Register and manage stakeholders with weighted voting power
- **Proposal System**: Create and manage organizational proposals with detailed descriptions
- **Weighted Voting**: Vote on proposals with voting power proportional to stake
- **Quorum Requirements**: Ensure minimum participation (50% of total voting power)
- **Approval Threshold**: Require supermajority (66%) for proposal passage
- **Execution Timelock**: Built-in 3-day delay between proposal approval and execution
- **Vote Tracking**: Transparent tracking of all votes and voting patterns
- **Emergency Controls**: Owner-only cancel functionality for critical situations
- **Status Queries**: Comprehensive read-only functions for proposal and vote status

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 1440 blocks (~10 days) | Duration for voting on proposals |
| Timelock Period | 432 blocks (~3 days) | Delay between approval and execution |
| Quorum Threshold | 50% | Minimum participation required |
| Approval Threshold | 66% | Percentage of votes needed to pass |

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Proposal or entity not found |
| u102 | err-already-voted | Voter has already cast their vote |
| u103 | err-proposal-expired | Voting period has ended |
| u104 | err-proposal-not-passed | Proposal did not meet requirements |
| u105 | err-timelock-active | Timelock period still in effect |
| u106 | err-unauthorized | Caller not authorized for action |
| u107 | err-already-executed | Proposal has already been executed |
| u108 | err-invalid-parameters | Invalid input parameters |
| u109 | err-not-stakeholder | Caller is not a registered stakeholder |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd OrgDAO
```

2. Install dependencies:
```bash
cd OrgDAO_contract
npm install
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

```clarity
;; Initialize contract with owner as first stakeholder
(contract-call? .OrgDAO initialize)
```

### Register Stakeholders

```clarity
;; Register a stakeholder with voting power of 100
(contract-call? .OrgDAO register-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)

;; Register multiple stakeholders with different voting powers
(contract-call? .OrgDAO register-stakeholder 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u200)
(contract-call? .OrgDAO register-stakeholder 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC u150)
```

### Create a Proposal

```clarity
;; Create a new governance proposal
(contract-call? .OrgDAO create-proposal
    "Strategic Partnership Initiative"
    u"Proposal to establish a strategic partnership with XYZ organization for mutual benefit"
    "partnership")
```

### Vote on a Proposal

```clarity
;; Vote in favor of proposal #1
(contract-call? .OrgDAO vote u1 true)

;; Vote against proposal #1
(contract-call? .OrgDAO vote u1 false)
```

### Finalize and Execute a Proposal

```clarity
;; After voting period ends, finalize the proposal
(contract-call? .OrgDAO finalize-proposal u1)

;; After timelock period, execute the proposal
(contract-call? .OrgDAO execute-proposal u1)
```

### Query Proposal Status

```clarity
;; Get proposal details
(contract-call? .OrgDAO get-proposal u1)

;; Check if proposal has reached quorum
(contract-call? .OrgDAO has-quorum u1)

;; Check if proposal passed
(contract-call? .OrgDAO is-proposal-passed u1)

;; Check if proposal is executable
(contract-call? .OrgDAO is-executable u1)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract and registers the contract owner as the first stakeholder with 100 voting power.

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `register-stakeholder(address principal, voting-power uint)`
Registers a new stakeholder or updates an existing stakeholder's voting power.

**Parameters**:
- `address`: Principal address of the stakeholder
- `voting-power`: Voting weight assigned to the stakeholder (must be > 0)

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `deactivate-stakeholder(address principal)`
Deactivates a stakeholder and removes their voting power from the total.

**Parameters**:
- `address`: Principal address of the stakeholder to deactivate

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `create-proposal(title (string-ascii 256), description (string-utf8 1024), action-type (string-ascii 64))`
Creates a new governance proposal.

**Parameters**:
- `title`: Proposal title (max 256 ASCII characters)
- `description`: Detailed proposal description (max 1024 UTF-8 characters)
- `action-type`: Category or type of action (max 64 ASCII characters)

**Access**: Active stakeholders only

**Returns**: `(response uint uint)` - Returns the new proposal ID on success

---

#### `vote(proposal-id uint, support bool)`
Casts a vote on an active proposal.

**Parameters**:
- `proposal-id`: ID of the proposal to vote on
- `support`: `true` for yes, `false` for no

**Access**: Active stakeholders only (one vote per stakeholder per proposal)

**Returns**: `(response bool uint)`

---

#### `finalize-proposal(proposal-id uint)`
Finalizes voting and queues the proposal for execution if it passed.

**Parameters**:
- `proposal-id`: ID of the proposal to finalize

**Access**: Anyone (after voting period ends)

**Returns**: `(response bool uint)` - Returns `true` if proposal passed and was queued

---

#### `execute-proposal(proposal-id uint)`
Executes a proposal after the timelock period has elapsed.

**Parameters**:
- `proposal-id`: ID of the proposal to execute

**Access**: Anyone (after timelock expires for passed proposals)

**Returns**: `(response bool uint)`

---

#### `cancel-proposal(proposal-id uint)`
Emergency function to cancel a proposal.

**Parameters**:
- `proposal-id`: ID of the proposal to cancel

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

### Read-Only Functions

#### `get-stakeholder(address principal)`
Returns stakeholder information including voting power and active status.

**Returns**: `(optional {voting-power: uint, is-active: bool, joined-at: uint})`

---

#### `get-proposal(proposal-id uint)`
Returns complete proposal details.

**Returns**: `(optional {proposer: principal, title: string-ascii, description: string-utf8, ...})`

---

#### `get-vote(proposal-id uint, voter principal)`
Returns vote information for a specific voter on a proposal.

**Returns**: `(optional {vote-power: uint, support: bool, voted-at: uint})`

---

#### `get-execution-status(proposal-id uint)`
Returns execution queue status for a proposal.

**Returns**: `(optional {executable-at: uint, queued: bool})`

---

#### `get-proposal-count()`
Returns the total number of proposals created.

**Returns**: `(response uint uint)`

---

#### `get-total-voting-power()`
Returns the total voting power across all active stakeholders.

**Returns**: `(response uint uint)`

---

#### `has-quorum(proposal-id uint)`
Checks if a proposal has reached the required quorum threshold.

**Returns**: `(response bool uint)`

---

#### `is-proposal-passed(proposal-id uint)`
Checks if a proposal has achieved the required approval threshold.

**Returns**: `(response bool uint)`

---

#### `is-voting-ended(proposal-id uint)`
Checks if the voting period for a proposal has ended.

**Returns**: `(response bool uint)`

---

#### `is-executable(proposal-id uint)`
Checks if a proposal is ready for execution (timelock expired).

**Returns**: `(response bool uint)`

---

## Deployment Guide

### Development Network (Devnet)

1. Start Clarinet console:
```bash
cd OrgDAO_contract
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .OrgDAO initialize)
```

### Testnet Deployment

1. Configure your deployment settings in `OrgDAO_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract:
```bash
stacks-cli call <contract-address> OrgDAO initialize
```

### Mainnet Deployment

1. Configure your deployment settings in `OrgDAO_contract/settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Initialize and configure stakeholders:
```bash
stacks-cli call <contract-address> OrgDAO initialize
stacks-cli call <contract-address> OrgDAO register-stakeholder <address> <voting-power>
```

## Security Notes

### Best Practices

1. **Access Control**: Only the contract owner can register/deactivate stakeholders and cancel proposals. Ensure the owner principal is secured with appropriate key management.

2. **Voting Power Distribution**: Carefully consider the distribution of voting power among stakeholders to prevent centralization.

3. **Proposal Review**: The timelock period (3 days) provides a window for stakeholders to review approved proposals before execution.

4. **Quorum Requirements**: The 50% quorum ensures adequate participation, while the 66% approval threshold requires strong consensus.

5. **One Vote Per Stakeholder**: The contract enforces one vote per stakeholder per proposal to prevent double-voting.

6. **Emergency Controls**: The cancel-proposal function should only be used in genuine emergencies, as it can be perceived as centralized control.

### Audit Recommendations

Before production deployment, consider:

- Independent security audit of the smart contract code
- Formal verification of critical contract properties
- Testing edge cases including:
  - Boundary conditions for voting power calculations
  - Concurrent proposal execution scenarios
  - Stakeholder activation/deactivation during active proposals
- Monitoring and alerting for unusual governance activity

### Known Limitations

1. **Execution Logic**: The contract marks proposals as executed but does not contain built-in execution logic. Actual execution of organizational decisions must be implemented separately or through integration with other contracts.

2. **Voting Power Changes**: Changes to stakeholder voting power do not retroactively affect ongoing proposals.

3. **No Vote Delegation**: Stakeholders must vote directly; delegation is not supported.

4. **Immutable Parameters**: Governance parameters (quorum, approval threshold, timelock period) are constants and cannot be changed after deployment.

## Contributing

Contributions are welcome. Please ensure all changes:
- Maintain backward compatibility where possible
- Include appropriate tests
- Follow Clarity best practices
- Are well-documented

## License

This project is provided as-is for organizational governance purposes. Review and modify according to your specific requirements and legal considerations.

## Support

For issues, questions, or contributions, please refer to the project repository or contact the development team.
