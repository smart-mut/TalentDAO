# TalentDAO Smart Contract

## Overview
A Clarity smart contract for artist community governance on the Stacks blockchain. This platform enables creative talent selection and performance opportunity allocation through reputation-weighted voting mechanics.

## Key Features

### 1. Artist Registration & Reputation System
- Artists register with `register-artist()` and start with 50 reputation points
- Reputation increases through:
  - Successful proposal execution (+25 points)
  - High-rated performances (rating ≥7: +10 points)
  - Admin awards for community contributions
- Reputation decreases for poor performance (rating <5: -5 points)

### 2. Proposal System
- **Create Proposals**: Artists with ≥100 reputation can propose performance opportunities
- **Voting**: Reputation-weighted voting (each vote carries weight equal to voter's reputation)
- **Execution**: After voting period ends, proposals execute automatically
  - Winning proposals increase candidate artist reputation

### 3. Performance Tracking
- Record performance outcomes with ratings (1-10 scale)
- Track completion status and opportunity details
- Automatic reputation adjustment based on performance ratings

### 4. Governance Functions
- `register-artist()` - Join the DAO
- `create-proposal(title, description, artist-candidate, voting-duration)` - Propose opportunities
- `vote-on-proposal(proposal-id, vote-for)` - Cast reputation-weighted votes
- `execute-proposal(proposal-id)` - Finalize voting results
- `record-performance(artist, opportunity-title, completion-status, rating)` - Log outcomes
- `award-reputation(artist, amount)` - Admin function for rewarding contributions

### 5. Read-Only Functions
- `get-artist(principal)` - View artist profile
- `get-proposal(uint)` - View proposal details
- `get-vote(proposal-id, voter)` - Check individual votes
- `get-performance(artist, performance-id)` - View performance records
- `is-proposal-active(proposal-id)` - Check if voting is open
- `has-voted(proposal-id, voter)` - Verify if address has voted

## Usage Flow

1. **Artists register**: Call `register-artist()` to join the community
2. **Build reputation**: Participate in voting, deliver quality performances
3. **Create proposals**: Once reputation reaches 100, propose opportunities for artists
4. **Community votes**: Members cast reputation-weighted votes
5. **Execute outcomes**: Proposals finalize after voting period
6. **Track performance**: Record and rate completed opportunities

## Security Features
- Minimum reputation requirement for proposals (prevents spam)
- One vote per address per proposal (prevents double voting)
- Time-locked voting periods (prevents manipulation)
- Owner-only functions for admin operations

## Compilation Status
✅ Contract compiles successfully with Clarinet
✅ Using Clarity version 3
✅ All syntax validated

## Next Steps
- Run `npm install` to install dependencies
- Run `npm test` to execute unit tests
- Deploy to Stacks testnet/mainnet when ready
