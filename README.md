# Electra

> **Decentralized Election & Governance Infrastructure powered by Ethereum**

Electra is a modular smart-contract voting system designed to provide transparent, verifiable, and permission-controlled elections on Ethereum-compatible networks.

The protocol supports two primary voting models:

* **Candidate Elections** — elections organized around positions and candidates.
* **Proposal Polls** — governance-style polls where voters choose between proposals.

Electra combines **Merkle-tree voter authorization**, **delegated voting**, configurable voting periods, on-chain result finalization, runoff elections, and protocol-level fee management.

---

## ✨ Features

### 🗳️ Candidate Elections

Candidate Elections allow organizations to create elections containing multiple positions and candidates.

Examples include:

* President
* Vice President
* Secretary
* Treasurer
* Class Representative

Each position can contain multiple candidates, and voters can claim their voting rights, delegate their voting weight, and cast votes on-chain.

### 📋 Proposal Polls

Proposal Polls provide a governance-oriented voting model where voters choose between proposals.

This model can be used for:

* DAO governance
* Community decisions
* Student governance
* Organizational voting
* Club decisions
* Institutional proposals

---

## 🌳 Merkle-Based Voter Authorization

Electra uses **Merkle proofs** to verify voter eligibility without storing the complete voter list on-chain.

The voter leaf is generated from the voter's identifier and wallet address:

```solidity
keccak256(abi.encodePacked(_voterID, msg.sender))
```

The election stores the Merkle root, while the voter provides a Merkle proof when claiming voting rights.

The general flow is:

```text
Voter Dataset
      │
      ▼
Generate Merkle Tree
      │
      ▼
Store Merkle Root
      │
      ▼
Voter receives Merkle Proof
      │
      ▼
claimPositionRightToVote()
      │
      ▼
Merkle Proof Verification
      │
      ▼
Voting Rights Granted
      │
      ▼
Vote / Delegate
```

This allows voter eligibility to remain cryptographically verifiable while reducing the need to store a complete voter registry on-chain.

---

## 🤝 Delegated Voting

Electra supports delegation of voting rights.

After obtaining voting rights, an eligible voter can delegate their voting weight to another voter before voting begins.

The implementation protects against:

* Self-delegation
* Delegation loops
* Delegation without voting rights
* Delegation after voting has started
* Voting after delegation

Delegation chains are followed and checked to prevent circular delegation.

Both candidate elections and proposal polls implement delegation functionality.

---

## ⏱️ Voting Lifecycle

Each position or poll follows a defined voting lifecycle:

```text
Created
   │
   ▼
Preparation Period
   │
   ▼
Voting Starts
   │
   ▼
Voting Active
   │
   ▼
Voting Ends
   │
   ▼
Finalization
   │
   ▼
Winner / Tie
```

Voting periods are represented by:

```solidity
votingStart
votingEnd
```

The chairperson can extend the voting period while the relevant position or poll has not received votes.

Once voting activity has occurred, extending the voting period is restricted.

---

## 🏆 Result Finalization

After voting ends, Electra evaluates the vote counts.

### Unique Winner

If one candidate or proposal has the highest non-zero vote count, that candidate or proposal becomes the winner.

### Tie

If multiple candidates or proposals share the highest vote count, the result is marked as a tie.

Tied results can be queried and used to create a **runoff election**.

Candidate elections use:

```solidity
endVoting()
```

Proposal polls use:

```solidity
endPollVoting()
```

---

## 🔄 Runoff Elections

Electra supports runoff elections for tied results.

Candidate elections can create a runoff through:

```solidity
createRunoffElection()
```

Proposal elections can create a runoff through:

```solidity
createRunoffProposalElection()
```

This allows a tied election to proceed into another voting round rather than leaving the result unresolved.

---

## 💰 Protocol Fees

Electra supports paid election creation through a configurable protocol fee.

The current implementation initializes the protocol fee to:

```text
0.001 ETH
```

The contract funds limit is initialized to:

```text
50 ETH
```

Protocol administration includes the ability to:

* Update the protocol fee
* Update the contract funds limit
* Update the maximum number of positions
* Update the maximum number of polls
* Inspect contract funds
* Withdraw protocol fees

Administrative functionality is protected through OpenZeppelin's `Ownable`.

---

## 🆓 Free Trial Elections

Electra provides free-trial creation flows so users can experiment with the protocol without paying the standard creation fee.

The implementation tracks whether an address has already used its free trial.

Free-trial flows are limited in size and automatically create the initial voting structure.

Both candidate elections and proposal polls have free-trial functionality.

---

# 🏗️ Architecture

Electra uses a modular contract architecture.

```text
                         ┌─────────────────────┐
                         │      Elections      │
                         │   Shared Data Model │
                         └──────────┬──────────┘
                                    │
                    ┌───────────────┴───────────────┐
                    │                               │
          ┌─────────▼──────────┐          ┌─────────▼──────────┐
          │ CandidateElections │          │   ProposalBallot   │
          │                    │          │                    │
          │ Positions          │          │ Polls              │
          │ Candidates         │          │ Proposals          │
          │ Candidate Voting   │          │ Proposal Voting    │
          │ Runoffs            │          │ Runoffs            │
          └────────────────────┘          └────────────────────┘
```

### `Elections.sol`

Provides the shared election data structures and internal utilities used by the voting system.

The shared model contains:

* Voters
* Candidates
* Positions
* Polls
* Proposals
* Election metadata
* Merkle roots
* Voting state
* Delegation state

### `CandidateElections.sol`

Handles candidate-based elections.

Key functionality includes:

* Creating candidate elections
* Adding positions
* Adding candidates
* Claiming voting rights
* Delegating voting rights
* Casting votes
* Extending voting periods
* Ending voting
* Detecting ties
* Creating runoff elections
* Retrieving results
* Managing protocol fees

### `ProposalBallot.sol`

Handles proposal-based governance polls.

Key functionality includes:

* Creating proposal elections
* Creating polls
* Adding proposals
* Claiming poll voting rights
* Delegating voting rights
* Voting for proposals
* Extending poll periods
* Ending polls
* Detecting ties
* Creating runoff proposal elections
* Retrieving results
* Managing protocol fees

---

# 📡 Events

Electra emits events for important protocol actions, making the contracts suitable for integration with frontend applications and off-chain indexing systems.

### Candidate Elections

Examples include:

```text
CandidateElectionCreated
PositionAdded
CandidateVoteCast
WinnerCandidateDeclared
ClaimedPositionVotingRight
DelegatedPositionVotingRights
ProtocolFeeUpdated
ContractLimitUpdated
MaximumNumPositionsUpdated
RunOffElectionCreated
```

### Proposal Polls

Examples include:

```text
ProposalElectionCreated
PollCreated
VotedForProposal
PollWinningProposalDeclared
ClaimedPollVotingRight
DelegatedPollVotingRights
ProtocolFeeUpdated
ContractLimitUpdated
MaximumNumOfPollsUpdated
RunOffProposalElectionCreated
```

---

# 🧪 Testing

Electra currently has:

```text
Test Suites: 6
Tests Passed: 128
Tests Failed: 0
Tests Skipped: 0
```

**128 tests passed successfully.**

### Latest Coverage

| Metric     |      Total |
| ---------- | ---------: |
| Lines      | **67.07%** |
| Statements | **63.49%** |
| Branches   | **46.68%** |
| Functions  | **52.71%** |

### CandidateElections

| Metric     |   Coverage |
| ---------- | ---------: |
| Lines      | **88.92%** |
| Statements | **86.09%** |
| Branches   | **51.87%** |
| Functions  | **83.87%** |

### ProposalBallot

| Metric     |   Coverage |
| ---------- | ---------: |
| Lines      | **87.46%** |
| Statements | **84.90%** |
| Branches   | **47.22%** |
| Functions  | **81.25%** |

> **Important:** Test coverage does not constitute a security audit. Additional adversarial testing, invariant testing, static analysis, and independent security review are recommended before production deployment.

---

# ⛽ Gas & Deployment

Latest gas-report results from the current implementation:

### CandidateElections

```text
Deployment Cost: 2,807,032 gas
Deployment Size: 12,681 bytes
```

### ProposalBallot

```text
Deployment Cost: 2,852,833 gas
Deployment Size: 12,893 bytes
```

Selected average gas usage:

| Function                   | Average Gas |
| -------------------------- | ----------: |
| `addCandidates`            |    ~192,996 |
| `addPosition`              |    ~101,486 |
| `claimPositionRightToVote` |     ~84,345 |
| `createCandidateElection`  |    ~117,364 |
| `delegate`                 |     ~83,862 |
| `vote`                     |     ~49,829 |
| `endVoting`                |    ~110,188 |
| `addProposals`             |    ~184,469 |
| `claimPollRightToVote`     |     ~85,773 |
| `createPoll`               |     ~98,092 |
| `createProposalElection`   |     ~94,730 |
| `delegatePoll`             |     ~84,584 |
| `votePoll`                 |     ~52,305 |
| `endPollVoting`            |    ~107,865 |

Gas measurements can change depending on contract state, transaction parameters, compiler configuration, and network conditions.

---

# 🛠️ Technology Stack

* **Solidity:** `^0.8.18`
* **Framework:** Foundry
* **Testing:** Forge
* **Cryptography:** Merkle Proofs
* **Access Control:** OpenZeppelin Ownable
* **Deployment:** Foundry Scripts
* **Automation:** Make
* **Target Networks:** Ethereum-compatible networks

---

# 📁 Project Structure

```text
electra/
│
├── src/
│   ├── Elections.sol
│   ├── CandidateElections.sol
│   └── ProposalBallot.sol
│
├── test/
│   ├── CandidateElections.t.sol
│   ├── ProposalBallot.t.sol
│   └── ...
│
├── script/
│   ├── DeployCandidateElections.s.sol
│   ├── DeployProposalBallot.s.sol
│   └── Interactions.s.sol
│
├── lib/
│   ├── forge-std/
│   ├── openzeppelin-contracts/
│   └── foundry-devops/
│
├── foundry.toml
├── Makefile
├── README.md
└── .gitignore
```

---

# 🚀 Getting Started

## Prerequisites

Install:

* Git
* Foundry
* Make

Verify Foundry:

```bash
forge --version
```

Clone the repository:

```bash
git clone <https://github.com/muyimbidinormal/Electra-A-Smart-Contract-Voting-System.git>
cd electra
```

Install dependencies:

```bash
make install
```

Or:

```bash
forge install
```

Build the contracts:

```bash
make build
```

---

## 🧪 Run Tests

Run the complete test suite:

```bash
make test
```

Or directly:

```bash
forge test
```

For verbose output:

```bash
forge test -vvvv
```

The current implementation has **128 passing tests**.

---

# 🖥️ Local Development

Electra includes Makefile commands for running a local Anvil blockchain and interacting with deployed contracts.

Start Anvil:

```bash
make anvil
```

The configured local chain uses Foundry's standard deterministic development accounts.

---

# 🚢 Local Deployment

Electra provides separate deployment scripts for the two primary contracts.

### Candidate Elections

```bash
make deployC
```

### Proposal Ballots

```bash
make deployP
```

The deployment scripts use Foundry and broadcast the transactions to the configured RPC endpoint.

---

# 🔗 Local Contract Interaction

After deployment, interaction scripts can be used to exercise the deployed contracts.

### Candidate Elections

```bash
make interactC
```

### Proposal Polls

```bash
make interactP
```

The interaction script supports operations such as:

```text
Create election
Add position / poll
Add candidates / proposals
Claim voting rights
Delegate voting rights
Vote
Extend voting time
End voting
Create runoff
Check balance
Retrieve leading candidate / proposal
Withdraw protocol fees
```

---

# 🔐 Environment Configuration

The interaction scripts retrieve voter private keys from environment variables:

```text
VOTER1_PRIVATE_KEY
VOTER2_PRIVATE_KEY
```

For example, configure them in your local environment:

```bash
export VOTER1_PRIVATE_KEY=<your_private_key>
export VOTER2_PRIVATE_KEY=<your_private_key>
```

**Never commit private keys or `.env` files containing real private keys to GitHub.**

For testnet development, use dedicated test wallets containing only testnet funds.

---

# 🌳 Merkle Tree Interaction

The example interaction script constructs voter leaves using:

```solidity
keccak256(abi.encodePacked(voterId, voterAddress))
```

For example:

```text
VT001 + voter1 address
VT002 + voter2 address
```

The resulting leaves are used to construct the Merkle root and generate the corresponding proofs.

The voter then submits their voter ID and Merkle proof when claiming voting rights.

---

# ⚙️ Makefile Commands

The project includes convenient Make targets:

| Command          | Purpose                                      |
| ---------------- | -------------------------------------------- |
| `make clean`     | Remove Foundry build artifacts               |
| `make install`   | Install dependencies                         |
| `make update`    | Update dependencies                          |
| `make build`     | Compile contracts                            |
| `make test`      | Run the test suite                           |
| `make anvil`     | Start a local Anvil node                     |
| `make deployC`   | Deploy `CandidateElections` locally          |
| `make deployP`   | Deploy `ProposalBallot` locally              |
| `make interactC` | Interact with `CandidateElections`           |
| `make interactP` | Interact with `ProposalBallot`               |
| `make zktest`    | Run tests using the zkSync Foundry toolchain |
| `make installZk` | Install Foundry zkSync tooling               |

The current Makefile contains the deployment and interaction commands used for local development.

---

# 🧪 zkSync Testing

The repository also contains tooling for testing with the zkSync Foundry environment.

Install the zkSync Foundry tooling:

```bash
make installZk
```

Run the zkSync test suite:

```bash
make zktest
```

---

# 🔒 Security Status

**Status: Development / Pre-production**

Electra is an experimental voting protocol and should not currently be considered production-ready or formally audited.

The automated test suite provides meaningful functional coverage, but testing alone cannot establish smart-contract security.

Areas that should receive further review include:

* Voting-period boundary conditions
* Delegation edge cases
* Result finalization
* Candidate/proposal identifier handling
* Election and position existence validation
* Runoff election behavior
* Merkle authorization edge cases
* Administrative permissions
* Protocol fee handling
* Contract balance limits
* Adversarial and invariant testing
* Gas optimization

An independent professional smart-contract audit is recommended before using Electra for high-value elections or production governance.

---

# ⚠️ Disclaimer

Electra is experimental software intended for development, research, and testing purposes.

Blockchain transactions are irreversible, and smart contracts may contain undiscovered vulnerabilities.

The current test suite and internal review **do not constitute a formal security audit**.

Do not use Electra for critical elections, high-value assets, or production governance until appropriate security reviews and an independent audit have been completed.

---

# 🗺️ Future Development

Potential areas for continued development include:

* Frontend application
* Production-grade voter management
* Improved Merkle-tree tooling
* Expanded invariant and fuzz testing
* Static analysis integration
* Further gas optimization
* Event indexing
* Additional governance mechanisms
* Testnet deployment and validation
* Independent smart-contract security audit

---

# 🎯 Vision

Electra aims to provide reusable infrastructure for transparent and verifiable decentralized elections.

By combining:

**Cryptographic voter authorization**

**Delegated voting**

**Configurable election structures**

**On-chain results**

**Runoff mechanisms**

Electra provides a foundation for building trust-minimized voting and governance applications on Ethereum-compatible networks.

---

# 📜 License

This project is licensed under the **MIT License**.

---

# 👨‍💻 Development

**Electra**

Developed by **Forin Tech Solutions**

**Creator:** Muyimbi Di Normal

---
# Electra-A-Smart-Contract-Voting-System
