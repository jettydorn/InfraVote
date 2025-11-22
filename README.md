# InfraVote

On-chain voting system for municipal budget allocation and infrastructure investments with ranked-choice voting and escrow-based project fund releases.

## Overview

InfraVote is a decentralized governance solution built on the Stacks blockchain that enables transparent and democratic allocation of municipal budgets for infrastructure projects. The system implements ranked-choice voting to ensure fair representation of voter preferences and includes built-in escrow mechanisms to secure approved project funds until release.

## Features

### Ranked-Choice Voting
- Voters can rank up to 10 proposals in order of preference
- Weighted point system (Rank 1 = 5 points, Rank 2 = 4 points, etc.)
- Tracks both first-choice votes and total weighted points for comprehensive analysis
- Supports variable voting power for different voter classes

### Proposal Management
- Create infrastructure project proposals with title, description, and funding requests
- Track proposal lifecycle: pending, approved, rejected, or completed
- Timestamp proposals at creation with block height
- Associate proposals with specific voting rounds

### Voting Rounds
- Time-bound voting periods defined by block heights
- Budget allocation per round
- Support for multiple concurrent or sequential rounds
- Round lifecycle management: active, closed, and finalized states

### Voter Authorization
- Permission-based voting system with authorized voters only
- Configurable voting power per voter
- Owner-controlled voter authorization and revocation
- Prevents duplicate voting within rounds

### Escrow System
- Automatic escrow setup for approved proposals
- Secure fund holding in contract until authorized release
- Tracked fund release with block height recording
- Protection against double-spending with release status flags

### Transparency and Auditability
- All votes, proposals, and fund movements recorded on-chain
- Public read-only functions for complete transparency
- Immutable voting records
- Clear audit trail from proposal creation through fund release

## Technical Specifications

**Blockchain:** Stacks
**Language:** Clarity
**Clarity Version:** 3
**Contract Version:** 1.0.0

### Data Structures

#### Proposals
- `proposal-id`: Unique identifier
- `title`: Up to 100 ASCII characters
- `description`: Up to 500 ASCII characters
- `proposer`: Principal address
- `requested-amount`: Funding amount in microSTX
- `created-at`: Block height at creation
- `status`: Current state (pending/approved/rejected/completed)

#### Voting Rounds
- `round-id`: Unique identifier
- `title`: Round name (100 ASCII characters)
- `start-block`: Voting start block height
- `end-block`: Voting end block height
- `total-budget`: Available funds in microSTX
- `is-active`: Active status flag
- `is-finalized`: Finalization status flag

#### Vote Tallies
- `first-choice-votes`: Count of rank-1 votes
- `total-points`: Weighted score across all ranks
- `eliminated`: Elimination status for instant-runoff

#### Escrow Records
- `amount`: Escrowed funds in microSTX
- `released`: Release status flag
- `release-block`: Block height of fund release

### Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Unauthorized voter
- `u104`: Invalid proposal parameters
- `u105`: Voting round closed
- `u106`: Voting round still active
- `u107`: Voter already voted in round
- `u108`: Invalid rank value
- `u109`: Insufficient funds
- `u110`: Project not approved
- `u111`: Funds already released
- `u112`: Project not completed
- `u113`: Invalid amount

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InfraVote
```

2. Navigate to the contract directory:
```bash
cd InfraVote_contract
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Run contract checks:
```bash
clarinet check
```

5. Start a local development console:
```bash
clarinet console
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create an infrastructure proposal requesting 100,000 STX
(contract-call? .InfraVote create-proposal
    "Downtown Bridge Repair"
    "Repair and reinforcement of the Main Street bridge, including structural assessment and modern safety features"
    u100000000000) ;; 100,000 STX in microSTX
```

### Authorizing Voters

```clarity
;; Authorize a voter with standard voting power (1)
(contract-call? .InfraVote authorize-voter 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Authorize a voter with increased voting power (3)
(contract-call? .InfraVote authorize-voter 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u3)
```

### Creating a Voting Round

```clarity
;; Create a voting round from block 1000 to 2000 with 500,000 STX budget
(contract-call? .InfraVote create-voting-round
    "Q1 2024 Infrastructure Budget"
    u1000    ;; start-block
    u2000    ;; end-block
    u500000000000) ;; 500,000 STX in microSTX
```

### Adding Proposals to a Round

```clarity
;; Add proposal #0 to voting round #0
(contract-call? .InfraVote add-proposal-to-round u0 u0)

;; Add proposal #1 to voting round #0
(contract-call? .InfraVote add-proposal-to-round u0 u1)
```

### Submitting Ranked Votes

```clarity
;; Submit ranked votes for round #0
;; Ranking: Proposal 2 (1st choice), Proposal 0 (2nd choice), Proposal 1 (3rd choice)
(contract-call? .InfraVote submit-ranked-votes u0
    (list
        { proposal-id: u2, rank: u1 }
        { proposal-id: u0, rank: u2 }
        { proposal-id: u1, rank: u3 }
    ))
```

### Closing and Finalizing a Round

```clarity
;; Close voting round #0 (after end-block reached)
(contract-call? .InfraVote close-voting-round u0)

;; Finalize round with winning proposals
(contract-call? .InfraVote finalize-round u0 (list u2 u0))
```

### Funding and Releasing Escrow

```clarity
;; Fund the contract escrow with 500,000 STX
(contract-call? .InfraVote fund-escrow u500000000000)

;; Release funds for approved proposal #2
(contract-call? .InfraVote release-project-funds u2)
```

### Querying Data

```clarity
;; Get proposal details
(contract-call? .InfraVote get-proposal u0)

;; Get voting round information
(contract-call? .InfraVote get-voting-round u0)

;; Check if voter has voted in a round
(contract-call? .InfraVote has-voter-voted u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get vote tally for a proposal in a round
(contract-call? .InfraVote get-vote-tally u0 u2)

;; Check escrow status
(contract-call? .InfraVote get-project-escrow u2)

;; Get current proposal count
(contract-call? .InfraVote get-proposal-nonce)
```

## Contract Functions Documentation

### Public Functions

#### Voter Management

**authorize-voter**
```clarity
(define-public (authorize-voter (voter principal) (voting-power uint)))
```
Authorizes a principal to vote with specified voting power. Owner-only.

**revoke-voter**
```clarity
(define-public (revoke-voter (voter principal)))
```
Revokes voting authorization from a principal. Owner-only.

#### Proposal Management

**create-proposal**
```clarity
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (requested-amount uint)))
```
Creates a new infrastructure proposal. Returns proposal ID.

**mark-proposal-completed**
```clarity
(define-public (mark-proposal-completed (proposal-id uint)))
```
Manually marks a proposal as completed. Owner-only.

#### Voting Round Management

**create-voting-round**
```clarity
(define-public (create-voting-round
    (title (string-ascii 100))
    (start-block uint)
    (end-block uint)
    (budget uint)))
```
Creates a new voting round with specified timeframe and budget. Owner-only. Returns round ID.

**add-proposal-to-round**
```clarity
(define-public (add-proposal-to-round (round-id uint) (proposal-id uint)))
```
Adds a proposal to an active voting round. Initializes vote tallies. Owner-only.

**close-voting-round**
```clarity
(define-public (close-voting-round (round-id uint)))
```
Closes a voting round after end-block is reached. Owner-only.

**finalize-round**
```clarity
(define-public (finalize-round (round-id uint) (winning-proposals (list 5 uint))))
```
Finalizes round results, approves winning proposals, and sets up escrow. Owner-only.

#### Voting

**submit-ranked-votes**
```clarity
(define-public (submit-ranked-votes
    (round-id uint)
    (rankings (list 10 { proposal-id: uint, rank: uint }))))
```
Submits ranked-choice votes for proposals in a round. Voters can rank up to 10 proposals. Authorized voters only, one vote per round.

#### Escrow Management

**fund-escrow**
```clarity
(define-public (fund-escrow (amount uint)))
```
Transfers STX to contract for escrow purposes. Owner-only.

**release-project-funds**
```clarity
(define-public (release-project-funds (proposal-id uint)))
```
Releases escrowed funds to approved project proposer. Marks proposal as completed. Owner-only.

### Read-Only Functions

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns proposal details by ID.

**get-voting-round**
```clarity
(define-read-only (get-voting-round (round-id uint)))
```
Returns voting round details by ID.

**is-proposal-in-round**
```clarity
(define-read-only (is-proposal-in-round (round-id uint) (proposal-id uint)))
```
Checks if a proposal is included in a specific round.

**get-voter-rank**
```clarity
(define-read-only (get-voter-rank (round-id uint) (voter principal) (proposal-id uint)))
```
Returns the rank a voter assigned to a proposal in a round.

**has-voter-voted**
```clarity
(define-read-only (has-voter-voted (round-id uint) (voter principal)))
```
Checks if a voter has already voted in a round.

**get-vote-tally**
```clarity
(define-read-only (get-vote-tally (round-id uint) (proposal-id uint)))
```
Returns vote tally for a proposal in a round (first-choice votes, total points, elimination status).

**get-project-escrow**
```clarity
(define-read-only (get-project-escrow (proposal-id uint)))
```
Returns escrow details for a proposal.

**is-authorized-voter**
```clarity
(define-read-only (is-authorized-voter (voter principal)))
```
Checks if a principal is authorized to vote.

**get-voting-power**
```clarity
(define-read-only (get-voting-power (voter principal)))
```
Returns the voting power of a voter.

**get-proposal-nonce**
```clarity
(define-read-only (get-proposal-nonce))
```
Returns the current proposal counter (next proposal ID).

**get-voting-round-nonce**
```clarity
(define-read-only (get-voting-round-nonce))
```
Returns the current voting round counter (next round ID).

**get-total-budget**
```clarity
(define-read-only (get-total-budget))
```
Returns the total budget from the most recent voting round.

## Deployment Guide

### Local Deployment (Devnet)

1. Start the local Stacks devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments generate --devnet
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate a deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Review the generated plan in `deployments/default.testnet-plan.yaml`

4. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on devnet and testnet

3. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review and verify the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Steps

1. Verify contract deployment on explorer
2. Authorize initial voters using `authorize-voter`
3. Fund the contract escrow with `fund-escrow`
4. Test basic operations (create proposal, create round)
5. Document the deployed contract address
6. Set up monitoring for contract events

## Workflow

### Standard Voting Cycle

1. **Proposal Submission Phase**
   - Community members create proposals with `create-proposal`
   - Proposals include title, description, and requested funding amount
   - Proposals enter "pending" status

2. **Round Setup Phase** (Owner)
   - Owner creates voting round with `create-voting-round`
   - Define start block, end block, and total budget
   - Owner adds selected proposals to round with `add-proposal-to-round`

3. **Voter Authorization Phase** (Owner)
   - Owner authorizes eligible voters with `authorize-voter`
   - Assign appropriate voting power to each voter

4. **Voting Phase**
   - Authorized voters submit ranked preferences with `submit-ranked-votes`
   - Each voter can rank up to 10 proposals
   - Voting only allowed within start-block and end-block window

5. **Round Closure Phase** (Owner)
   - After end-block reached, owner closes round with `close-voting-round`
   - Tally results and determine winners

6. **Finalization Phase** (Owner)
   - Owner finalizes round with `finalize-round`, providing list of winning proposals
   - Winning proposals automatically approved and escrow established
   - Round marked as finalized

7. **Fund Release Phase** (Owner)
   - Owner ensures contract is funded via `fund-escrow`
   - Owner releases funds to approved projects with `release-project-funds`
   - Funds transferred to project proposers
   - Proposals marked as "completed"

## Security Notes

### Access Control

- **Owner-Only Functions**: Many critical functions are restricted to the contract owner (deployer). Ensure the owner key is properly secured using hardware wallets or multi-sig solutions.
- **Voter Authorization**: Only authorized voters can participate. Implement a robust off-chain process for voter verification.
- **No Ownership Transfer**: The contract uses `tx-sender` at deployment as the permanent owner. There is no ownership transfer mechanism.

### Voting Integrity

- **One Vote Per Round**: Each voter can only vote once per round, enforced by the `has-voted` map.
- **Immutable Votes**: Once submitted, votes cannot be changed or removed.
- **Time-Locked Voting**: Votes only accepted within the defined block height window.
- **Rank Validation**: The contract accepts ranks 1-5 for the point calculation system.

### Financial Security

- **Escrow Protection**: Funds held in contract until explicitly released by owner.
- **Double-Release Prevention**: `released` flag prevents funds from being released multiple times.
- **Budget Validation**: Ensures requested amounts are positive and fit within allocated budgets.
- **STX Transfer Safety**: Uses Clarity's built-in `stx-transfer?` for secure fund movements.

### Best Practices

1. **Testing**: Thoroughly test all functions on devnet and testnet before mainnet deployment.
2. **Auditing**: Consider professional smart contract audits before mainnet launch.
3. **Budget Management**: Ensure contract is adequately funded before releasing project funds.
4. **Voter Vetting**: Implement robust identity verification for voter authorization.
5. **Transparency**: Regularly publish voting results and fund releases for public accountability.
6. **Emergency Procedures**: Establish clear procedures for handling disputes or errors.
7. **Key Management**: Use multi-signature wallets for owner operations in production.

### Known Limitations

- No built-in dispute resolution mechanism
- Owner has significant centralized control
- No automatic vote tallying; requires manual finalization
- Rankings beyond rank 5 receive zero points in current implementation
- Maximum 10 proposals per vote submission
- Maximum 5 winning proposals per round finalization
- No mechanism to reclaim funds from incomplete projects

### Recommendations for Production Use

1. Implement off-chain monitoring for voting activity
2. Develop a governance framework for owner decision-making
3. Consider implementing time-locked admin operations
4. Add comprehensive event logging for better auditability
5. Establish community oversight mechanisms
6. Create detailed operational procedures documentation
7. Plan for contract upgrades or migration strategies

## License

This project is provided as-is for educational and municipal governance purposes. Please review and comply with applicable local regulations regarding digital voting systems and public fund management.

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Test thoroughly on devnet
4. Submit a pull request with detailed description
5. Ensure code follows Clarity best practices

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

---

Built with Clarity on Stacks blockchain for transparent, democratic municipal governance.
