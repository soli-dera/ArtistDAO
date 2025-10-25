# ArtistDAO

A decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain for community-driven curation of artists. ArtistDAO enables members to propose, vote on, and collectively manage artist membership through a transparent governance system.

## Overview

ArtistDAO provides a framework for creative communities to coordinate artist curation through democratic processes. Members can create proposals to add new artists, vote on these proposals using their voting power, and manage a shared treasury. The contract implements time-bound voting periods, quorum requirements, and transparent execution of passed proposals.

## Features

- **Membership Management**: Open membership system where anyone can join the DAO
- **Proposal System**: Members can create proposals to curate and add artists to the DAO
- **Democratic Voting**: One-member-one-vote system with support for weighted voting power
- **Time-Bound Proposals**: Proposals have a fixed voting period (approximately 1 week)
- **Quorum Requirements**: Minimum vote threshold ensures meaningful participation
- **Treasury Management**: Community treasury for funding artist initiatives
- **Transparent Execution**: Automatic artist onboarding when proposals pass
- **Vote Tracking**: Complete audit trail of all votes and proposals

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Name**: ArtistDAO
- **Version**: 1.0.0

### Key Parameters

- **Proposal Duration**: 1,008 blocks (~1 week at 10 minutes per block)
- **Minimum Votes Required**: 3 votes to execute a proposal
- **Initial Voting Power**: 1 vote per member
- **Proposal Title Limit**: 100 ASCII characters
- **Proposal Description Limit**: 500 ASCII characters

### Data Structure

**Members Map**
```clarity
{
  voting-power: uint,
  joined-at: uint,
  proposals-created: uint
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  artist-address: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  votes-for: uint,
  votes-against: uint,
  created-at: uint,
  executed: bool
}
```

**Votes Map**
```clarity
{
  proposal-id: uint,
  voter: principal
} -> {vote: bool}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/build-apps/references/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ArtistDAO
```

2. Navigate to the contract directory:
```bash
cd ArtistDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the setup:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Joining the DAO

Any user can join the DAO as a member with initial voting power of 1:

```clarity
(contract-call? .ArtistDAO join-dao)
```

### Creating a Proposal

Members can propose new artists for curation:

```clarity
(contract-call? .ArtistDAO create-proposal
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; artist address
  "Add Jane Doe to ArtistDAO"                     ;; title
  "Jane Doe is a talented digital artist with 5+ years experience in NFT art. Her work focuses on environmental themes."  ;; description
)
```

### Voting on a Proposal

Members cast votes during the active voting period:

```clarity
;; Vote in favor
(contract-call? .ArtistDAO vote-on-proposal u1 true)

;; Vote against
(contract-call? .ArtistDAO vote-on-proposal u1 false)
```

### Executing a Proposal

After the voting period ends, anyone can execute a passed proposal:

```clarity
(contract-call? .ArtistDAO execute-proposal u1)
```

### Contributing to Treasury

Any user can contribute STX to the DAO treasury:

```clarity
(contract-call? .ArtistDAO contribute-to-treasury u1000000)  ;; 1 STX in microSTX
```

### Reading DAO State

Query member information:
```clarity
(contract-call? .ArtistDAO get-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Query proposal details:
```clarity
(contract-call? .ArtistDAO get-proposal u1)
```

Check voting status:
```clarity
(contract-call? .ArtistDAO has-voted u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Get DAO statistics:
```clarity
(contract-call? .ArtistDAO get-member-count)
(contract-call? .ArtistDAO get-proposal-count)
(contract-call? .ArtistDAO get-treasury-balance)
```

## Contract Functions Documentation

### Public Functions

#### `join-dao`
Allows any user to join the DAO as a member.

- **Parameters**: None
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-already-member (u102)`: User is already a member

#### `create-proposal`
Creates a new artist curation proposal.

- **Parameters**:
  - `artist-address` (principal): The address of the artist being proposed
  - `title` (string-ascii 100): Proposal title
  - `description` (string-ascii 500): Detailed proposal description
- **Returns**: `(response uint uint)` - Returns the new proposal ID
- **Errors**:
  - `err-not-member (u101)`: Caller is not a DAO member

#### `vote-on-proposal`
Casts a vote on an active proposal.

- **Parameters**:
  - `proposal-id` (uint): ID of the proposal to vote on
  - `vote-for` (bool): true for support, false for opposition
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-not-member (u101)`: Voter is not a member
  - `err-proposal-not-found (u103)`: Invalid proposal ID
  - `err-already-voted (u104)`: User already voted on this proposal
  - `err-proposal-expired (u105)`: Voting period has ended

#### `execute-proposal`
Executes a passed proposal after voting period ends.

- **Parameters**:
  - `proposal-id` (uint): ID of the proposal to execute
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-proposal-not-found (u103)`: Invalid proposal ID
  - `err-proposal-still-active (u106)`: Voting period not yet ended
  - `err-insufficient-votes (u107)`: Minimum votes not met or proposal failed

#### `contribute-to-treasury`
Contributes STX to the DAO treasury.

- **Parameters**:
  - `amount` (uint): Amount of microSTX to contribute
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-invalid-amount (u108)`: Amount must be greater than 0

#### `increase-voting-power`
Increases a member's voting power (owner-only function).

- **Parameters**:
  - `member` (principal): Address of the member
  - `additional-power` (uint): Amount of voting power to add
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only (u100)`: Only contract owner can call
  - `err-not-member (u101)`: Target is not a member

### Read-Only Functions

#### `get-member`
Returns member information for a given address.

- **Parameters**: `account` (principal)
- **Returns**: `(optional {voting-power: uint, joined-at: uint, proposals-created: uint})`

#### `get-proposal`
Returns full proposal details.

- **Parameters**: `proposal-id` (uint)
- **Returns**: `(optional {proposer: principal, artist-address: principal, title: string-ascii, description: string-ascii, votes-for: uint, votes-against: uint, created-at: uint, executed: bool})`

#### `has-voted`
Checks if a user has voted on a specific proposal.

- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: `bool`

#### `get-proposal-count`
Returns the total number of proposals created.

- **Returns**: `(response uint uint)`

#### `get-member-count`
Returns the total number of DAO members.

- **Returns**: `(response uint uint)`

#### `get-treasury-balance`
Returns the current treasury balance in microSTX.

- **Returns**: `(response uint uint)`

#### `check-proposal-active`
Checks if a proposal is still in its voting period.

- **Parameters**: `proposal-id` (uint)
- **Returns**: `(response bool uint)`

#### `get-vote`
Returns vote details for a specific voter on a proposal.

- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: `(optional {vote: bool})`

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract (automatically deployed in console):
```clarity
::get_contracts
```

3. Interact with the contract using the console.

### Testnet Deployment

1. Configure your testnet account in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment on [Stacks Explorer Testnet](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure your mainnet account in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deployments apply --network mainnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Verify contract source code on explorer
2. Initialize first members by calling `join-dao`
3. Document the contract address for frontend integration
4. Set up monitoring for contract events
5. Communicate deployment details to community members

## Security Notes

### Access Control

- **join-dao**: Open to all users (potential spam concern)
- **create-proposal**: Restricted to DAO members
- **vote-on-proposal**: Restricted to DAO members
- **execute-proposal**: Open to all (requires proposal to meet quorum and pass)
- **increase-voting-power**: Restricted to contract owner only

### Security Considerations

1. **Double Voting Prevention**: The contract prevents users from voting multiple times on the same proposal through the votes map.

2. **Proposal Execution Safeguards**:
   - Proposals can only be executed after the voting period ends
   - Minimum vote threshold (3 votes) prevents execution without participation
   - Proposals require more votes-for than votes-against to pass
   - Executed flag prevents double execution

3. **Membership Controls**: Members cannot join twice due to the `err-already-member` check.

4. **Time-Based Constraints**: All proposals have a fixed duration (1,008 blocks), preventing indefinite voting periods.

5. **Treasury Protection**: The treasury uses `stx-transfer?` which ensures atomic transfers and proper error handling.

### Known Limitations

1. **No Membership Removal**: Once added, members cannot be removed from the DAO.

2. **Fixed Proposal Duration**: All proposals have the same voting period; no flexibility for urgent or extended proposals.

3. **Centralized Voting Power Management**: Only the contract owner can increase voting power, creating a centralization risk.

4. **No Proposal Cancellation**: Proposals cannot be cancelled once created, even by the proposer.

5. **Open Join**: Anyone can join the DAO, which may lead to spam or Sybil attacks without additional verification mechanisms.

6. **No Quorum Adjustment**: The minimum votes required is fixed at 3, which may not scale with DAO growth.

### Recommendations for Production Use

1. Implement reputation-based voting power increases
2. Add proposal cancellation mechanism for proposers
3. Consider implementing membership verification or staking requirements
4. Add ability to update quorum requirements based on total membership
5. Implement proposal categories with different voting durations
6. Add emergency pause functionality for security incidents
7. Consider multi-signature requirements for critical operations
8. Implement delegation functionality for voting power

### Audit Status

This contract has not undergone a professional security audit. It is recommended to:
- Conduct thorough testing with edge cases
- Perform a formal security audit before mainnet deployment
- Start with limited treasury amounts
- Monitor contract activity closely after deployment

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

[Specify your license here]

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Join the community discussion
- Review the Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity on the Stacks blockchain, enabling Bitcoin-secured smart contracts for creative communities.
