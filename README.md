# Zero-Knowledge Carbon Credit Registry 🌱

A privacy-preserving carbon credit system using zkSNARKs where companies can prove emissions reductions without revealing proprietary operational data.

## Overview

This system allows companies to:
- Prove emissions are below baseline without disclosing exact values
- Generate verifiable carbon credits automatically
- Trade credits on-chain while maintaining privacy
- Comply with audits without revealing sensitive data

## Architecture

```
┌─────────────────┐
│  IoT Sensors    │  (Emissions monitoring)
└────────┬────────┘
         │
┌────────▼────────┐
│ Data Pipeline   │  (Python backend)
│ (preprocessing) │
└────────┬────────┘
         │
┌────────▼────────┐
│ Prover Service  │  (Rust - generates zkProofs)
│ (ZK proof gen)  │
└────────┬────────┘
         │
┌────────▼────────┐
│ Smart Contracts │  (Solidity - verifies & issues credits)
│ (on-chain logic)│
└────────┬────────┘
         │
┌────────▼────────┐
│  Frontend       │  (React - company dashboard)
│  (verification) │
└─────────────────┘
```

## Components

### 1. ZK Circuits (`/circuits`)
Circom circuits for privacy-preserving verification:
- **emissions_verification.circom**: Prove emissions below threshold
- **baseline_comparison.circom**: Compare against historical baseline
- **range_proof.circom**: Prove value in acceptable range
- **credit_calculation.circom**: Calculate eligible credits

### 2. Smart Contracts (`/contracts`)
Solidity contracts on Polygon zkEVM:
- **Verifier.sol**: Verifies zkSNARK proofs (auto-generated)
- **CarbonCreditRegistry.sol**: Main registry logic
- **CarbonCreditToken.sol**: ERC-1155 fractional credits
- **CreditMarketplace.sol**: On-chain trading
- **ComplianceOracle.sol**: External data integration

### 3. Prover Service (`/prover`)
Rust service for efficient proof generation:
- High-performance proof generation
- Batch processing for multiple facilities
- API for proof requests

### 4. Backend (`/backend`)
Python data pipeline:
- IoT sensor data ingestion
- Data validation and preprocessing
- Integration with prover service

### 5. Frontend (`/frontend`)
React dashboard:
- Company portal for proof generation
- Public verification interface
- Credit marketplace UI
- Analytics and monitoring

## Technical Stack

- **ZK Framework**: Circom + snarkjs
- **Smart Contracts**: Solidity 0.8.20, Foundry
- **Prover**: Rust with arkworks
- **Backend**: Python 3.11+, FastAPI
- **Frontend**: React 18, TypeScript, ethers.js
- **Blockchain**: Polygon zkEVM

## Key Features

### Privacy-Preserving Verification
Companies prove compliance without revealing:
- Exact emission values
- Production volumes
- Operational details
- Trade secrets

### Automated Credit Issuance
- Real-time monitoring via IoT sensors
- Automatic proof generation
- Smart contract verification
- Instant credit minting

### Auditable Compliance
- Third-party verification without data access
- Tamper-proof on-chain records
- Support for multiple carbon standards (ISO 14064, GHG Protocol)

### Efficient Trading
- Fractional credit trading (ERC-1155)
- On-chain marketplace
- Transparent pricing
- Retirement tracking

## Getting Started

### Prerequisites
- Node.js 18+
- Rust 1.70+
- Python 3.11+
- Foundry
- Circom 2.1+

### Installation

```bash
# Clone repository
git clone https://github.com/yourusername/zk-carbon-registry
cd zk-carbon-registry

# Install circuit dependencies
cd circuits
npm install

# Compile circuits
npm run compile

# Generate verification keys
npm run setup

# Install contract dependencies
cd ../contracts
forge install

# Deploy contracts (testnet)
forge script script/Deploy.s.sol --rpc-url $POLYGON_ZKEVM_RPC --broadcast

# Build prover service
cd ../prover
cargo build --release

# Install backend
cd ../backend
pip install -r requirements.txt

# Install frontend
cd ../frontend
npm install
```

### Running the System

```bash
# Terminal 1: Prover service
cd prover
cargo run --release

# Terminal 2: Backend API
cd backend
python main.py

# Terminal 3: Frontend
cd frontend
npm run dev
```

## How It Works

### 1. Emissions Monitoring
- IoT sensors (e.g., MQ-4 methane sensors) continuously monitor emissions
- Data sent to backend via secure API
- Preprocessing validates and aggregates data

### 2. Proof Generation
Company wants to claim credits for emissions reduction:
- Backend sends emission data + baseline to prover
- Prover generates zkSNARK proof:
  - Proves: `current_emissions < baseline * reduction_threshold`
  - Without revealing: exact emission values
- Proof sent to smart contract

### 3. On-Chain Verification
- Smart contract receives proof
- Verifier contract validates proof
- If valid → credits minted to company
- All verifiable on-chain, data stays private

### 4. Credit Trading
- Companies list credits on marketplace
- Buyers purchase for offsetting
- Credits can be retired (burned) for compliance

## Example Use Case

**Scenario**: Manufacturing company reduces methane emissions

**Without ZK:**
- Must reveal exact emission data (trade secret)
- Manual audits required
- Slow credit issuance

**With zkCarbon:**
- Proves 20% reduction without revealing actual values
- Automated verification in seconds
- Instant credit issuance
- Maintains competitive advantage

## Security Considerations

- **Trusted Setup**: Using Groth16 with Powers of Tau ceremony
- **Circuit Security**: Formal verification of critical circuits
- **Smart Contract Audits**: OpenZeppelin standards
- **Data Integrity**: Chainlink oracles for baseline data
- **Access Control**: Role-based permissions

## Performance

- **Proof Generation**: ~5-10 seconds per proof
- **Verification**: <200k gas (~$0.01 on Polygon)
- **Throughput**: 100+ verifications per minute
- **Storage**: Merkle tree for efficient registry

## Research & Papers

This project extends previous work:
- **TRACC Protocol**: Transparent Real-time Accountability for Carbon Compliance
- **ADAM Framework**: Agentic Decentralized Autonomous Machines

Potential publications:
- "Privacy-Preserving Carbon Markets Using Zero-Knowledge Proofs"
- "zkCarbon: Automated Credit Issuance with IoT and zkSNARKs"

## Contributing

This is a research project. Contributions welcome!

Areas for improvement:
- Additional circuit optimizations
- Support for more carbon standards
- Enhanced privacy features (recursive SNARKs)
- Cross-chain bridge integrations

## License

MIT License - See LICENSE file

## Contact

Built as part of PhD research in blockchain for environmental monitoring.

## Acknowledgments

- Circom & snarkjs teams
- Polygon zkEVM
- OpenZeppelin
- Hyperledger Foundation

---

**Status**: Active Development  
**Version**: 0.1.0-alpha  
**Last Updated**: December 2025
