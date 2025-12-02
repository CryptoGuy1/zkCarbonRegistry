# 🌱 zkCarbon Complete Setup Guide

## Complete Installation & Deployment Guide

---

## 📦 Prerequisites

### Required Tools

```bash
# Node.js (v18+)
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# Circom (zkSNARK circuit compiler)
git clone https://github.com/iden3/circom.git
cd circom
cargo build --release
sudo cp target/release/circom /usr/local/bin/

# snarkjs (proof generation)
npm install -g snarkjs

# Foundry (Solidity toolkit)
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Rust (v1.70+)
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

# Python (v3.11+)
sudo apt-get install python3.11 python3.11-venv python3-pip
```

---

## 🏗️ Component Installation

### 1. ZK Circuits Setup

```bash
cd zk-carbon-registry/circuits

# Install dependencies
npm install

# Compile circuits
npm run compile
# Compiles all .circom files to R1CS + WASM

# Expected output:
# ✓ emissions_verification.circom compiled
# ✓ baseline_comparison.circom compiled
# ✓ range_proof.circom compiled
# ✓ credit_calculation.circom compiled
```

**Trusted Setup:**

```bash
# Generate proving and verification keys
npm run setup

# This will:
# 1. Download/generate Powers of Tau
# 2. Generate zkey files for each circuit
# 3. Export verification keys (JSON)
# 4. Generate Solidity verifier contracts
```

**Output Files:**
```
build/
├── emissions_verification.r1cs
├── emissions_verification_js/
├── emissions_verification.zkey
├── emissions_verification.vkey.json
└── ... (same for other circuits)

../contracts/src/verifiers/
├── emissions_verification_verifier.sol
├── baseline_comparison_verifier.sol
└── ...
```

**Testing Circuits:**

```bash
# Create test directory
mkdir -p tests

# Test with sample inputs
node tests/test_baseline.js
```

Example test:
```javascript
const { wasm } = require("circom_tester");

it("should prove 20% reduction", async () => {
    const circuit = await wasm("baseline_comparison.circom");
    
    const input = {
        baseline: 1000,
        emissions: 800,
        reductionPercentage: 20,
        baselineSalt: "salt1",
        emissionsSalt: "salt2"
    };
    
    const witness = await circuit.calculateWitness(input);
    await circuit.checkConstraints(witness);
});
```

---

### 2. Smart Contracts Setup

```bash
cd ../contracts

# Install dependencies (OpenZeppelin, etc.)
forge install OpenZeppelin/openzeppelin-contracts

# Build contracts
forge build

# Expected output:
# [⠒] Compiling...
# [⠢] Compiling 6 files with 0.8.20
# [⠆] Solc 0.8.20 finished in 3.21s
# Compiler run successful!
```

**Running Tests:**

```bash
# Run all tests
forge test -vvv

# Expected output:
# Running 12 tests for test/CarbonCreditToken.t.sol
# [PASS] testIssueCredits() (gas: 124523)
# [PASS] testRetireCredits() (gas: 98234)
# [PASS] testTransferCredits() (gas: 156789)
# ...

# Run specific test
forge test --match-test testIssueCredits -vvv

# Generate coverage report
forge coverage
```

**Deploying to Testnet:**

```bash
# Set environment variables
export PRIVATE_KEY="your_private_key_here"
export POLYGON_ZKEVM_RPC="https://rpc.public.zkevm-test.net"

# Deploy all contracts
forge script script/Deploy.s.sol \
  --rpc-url $POLYGON_ZKEVM_RPC \
  --broadcast \
  --verify

# Expected output:
# == Logs ==
#   Deploying contracts with account: 0x...
#   CarbonCreditToken deployed at: 0x...
#   CarbonCreditRegistry deployed at: 0x...
#   CreditMarketplace deployed at: 0x...
```

**Save Contract Addresses:**
```bash
# Create config file
cat > deployed_addresses.json << EOF
{
  "network": "polygon-zkevm-testnet",
  "CarbonCreditToken": "0x...",
  "CarbonCreditRegistry": "0x...",
  "CreditMarketplace": "0x...",
  "deployedAt": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
```

---

### 3. Rust Prover Service

```bash
cd ../prover

# Build in release mode
cargo build --release

# Expected output:
# Compiling zk-carbon-prover v0.1.0
# Finished release [optimized] target(s) in 45.23s

# Run tests
cargo test

# Expected output:
# running 8 tests
# test proof_generator::tests::test_proof_generation ... ok
# test proof_generator::tests::test_invalid_proof ... ok
# test circuit::tests::test_valid_reduction ... ok
# ...

# Run the service
cargo run --release

# Expected output:
# [INFO] Starting ZK Carbon Prover Service
# [INFO] Prover initialized, starting HTTP server on 0.0.0.0:8002
# [INFO] Server started successfully
```

**Testing the Prover API:**

```bash
# Health check
curl http://localhost:8002/health

# Response:
# {"status":"healthy","service":"zk-carbon-prover","version":"0.1.0"}

# Generate a proof
curl -X POST http://localhost:8002/prove \
  -H "Content-Type: application/json" \
  -d '{
    "emissions": 800,
    "baseline": 1000,
    "reduction_percentage": 20,
    "salt": "test_salt_123"
  }'

# Response:
# {
#   "proof": ["0x...", "0x...", ...],
#   "public_signals": ["0x...", ...],
#   "commitment": "0x...",
#   "generation_time_ms": 8432
# }
```

---

### 4. Python Backend

```bash
cd ../backend

# Create virtual environment
python3.11 -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Expected output:
# Successfully installed fastapi-0.108.0 uvicorn-0.25.0 ...

# Run the backend
python main.py

# Expected output:
# INFO:     Started server process [12345]
# INFO:     Waiting for application startup.
# INFO:     Application startup complete.
# INFO:     Uvicorn running on http://0.0.0.0:8001
```

**Testing Backend API:**

```bash
# Set baseline for a company
curl -X POST http://localhost:8001/api/company/acme-corp/baseline \
  -H "Content-Type: application/json" \
  -d '1000'

# Response:
# {
#   "status": "baseline_set",
#   "company_id": "acme-corp",
#   "commitment": "0x..."
# }

# Submit emission report
curl -X POST http://localhost:8001/api/emissions/report \
  -H "Content-Type: application/json" \
  -d '{
    "company_id": "acme-corp",
    "period_start": "2025-01-01T00:00:00Z",
    "period_end": "2025-01-31T23:59:59Z",
    "total_emissions": 800,
    "baseline_emissions": 1000,
    "sensor_readings": []
  }'

# Response includes generated proof
```

---

### 5. React Frontend

```bash
cd ../frontend

# Install dependencies
npm install

# Expected output:
# added 324 packages in 23s

# Start development server
npm run dev

# Expected output:
# VITE v5.0.8  ready in 342 ms
# ➜  Local:   http://localhost:3000/
# ➜  Network: use --host to expose
```

**Build for Production:**

```bash
npm run build

# Expected output:
# vite v5.0.8 building for production...
# ✓ 234 modules transformed.
# dist/index.html                   1.2 kB
# dist/assets/index-a1b2c3d4.css   12.4 kB
# dist/assets/index-e5f6g7h8.js    156.3 kB
```

---

## 🔄 End-to-End Testing

### Test Flow

```bash
# Terminal 1: Start Prover
cd prover
cargo run --release

# Terminal 2: Start Backend
cd backend
source venv/bin/activate
python main.py

# Terminal 3: Start Frontend
cd frontend
npm run dev

# Terminal 4: Run integration test
./scripts/test_e2e.sh
```

**Integration Test Script:**

```bash
#!/bin/bash
# test_e2e.sh

echo "=== zkCarbon End-to-End Test ==="

# 1. Set baseline
echo "Step 1: Setting baseline..."
curl -X POST http://localhost:8001/api/company/test-co/baseline \
  -H "Content-Type: application/json" \
  -d '1000'
echo ""

# 2. Submit emission report
echo "Step 2: Submitting emission report..."
RESPONSE=$(curl -X POST http://localhost:8001/api/emissions/report \
  -H "Content-Type: application/json" \
  -d '{
    "company_id": "test-co",
    "period_start": "2025-01-01T00:00:00Z",
    "period_end": "2025-01-31T23:59:59Z",
    "total_emissions": 800,
    "baseline_emissions": 1000,
    "sensor_readings": []
  }')

echo $RESPONSE | jq .
echo ""

# 3. Verify proof was generated
if echo $RESPONSE | jq -e '.proof' > /dev/null; then
  echo "✓ Proof generated successfully!"
else
  echo "✗ Proof generation failed"
  exit 1
fi

# 4. Check proof timing
TIME=$(echo $RESPONSE | jq -r '.generation_time_ms')
echo "Proof generation time: ${TIME}ms"

if [ $TIME -lt 15000 ]; then
  echo "✓ Performance target met (<15s)"
else
  echo "⚠ Performance slower than target"
fi

echo ""
echo "=== Test Complete ==="
```

---

## 🚀 Deployment

### Testnet Deployment (Polygon zkEVM)

**1. Get Testnet Tokens:**

```bash
# Visit faucet
https://faucet.polygon.technology/

# Add Polygon zkEVM Testnet to MetaMask
Network: Polygon zkEVM Testnet
RPC: https://rpc.public.zkevm-test.net
Chain ID: 1442
Currency: ETH
```

**2. Deploy Contracts:**

```bash
cd contracts

# Ensure environment variables are set
export PRIVATE_KEY="your_private_key"
export POLYGON_ZKEVM_RPC="https://rpc.public.zkevm-test.net"

# Deploy
forge script script/Deploy.s.sol \
  --rpc-url $POLYGON_ZKEVM_RPC \
  --broadcast \
  --verify \
  --etherscan-api-key $POLYGONSCAN_API_KEY

# Save addresses
```

**3. Deploy Prover Service:**

```bash
# Using Railway (free tier)
cd prover

# Create railway.toml
cat > railway.toml << EOF
[build]
builder = "nixpacks"

[deploy]
startCommand = "cargo run --release"
healthcheckPath = "/health"
healthcheckTimeout = 100
EOF

# Deploy
railway up

# Get service URL
railway status
```

**4. Deploy Backend:**

```bash
# Using Render (free tier)
cd backend

# Create render.yaml
cat > render.yaml << EOF
services:
  - type: web
    name: zkcarbon-backend
    env: python
    buildCommand: "pip install -r requirements.txt"
    startCommand: "python main.py"
    envVars:
      - key: PROVER_URL
        value: "https://your-prover-url.railway.app"
EOF

# Deploy via Render dashboard
```

**5. Deploy Frontend:**

```bash
# Using Vercel (free tier)
cd frontend

# Update API URLs in code
# Update contract addresses

# Deploy
vercel --prod

# Your frontend will be live at:
# https://zkcarbon.vercel.app
```

---

## 🧪 Production Checklist

### Security

- [ ] Audit smart contracts (OpenZeppelin, Trail of Bits)
- [ ] Complete trusted setup ceremony (100+ participants)
- [ ] Enable contract verification on block explorer
- [ ] Implement rate limiting on APIs
- [ ] Add monitoring and alerting
- [ ] Encrypt private keys in production
- [ ] Enable CORS restrictions
- [ ] Add API authentication

### Performance

- [ ] Optimize circuit constraints
- [ ] Implement proof caching
- [ ] Add database for state management
- [ ] Enable CDN for frontend
- [ ] Configure load balancing
- [ ] Add Redis for session management

### Compliance

- [ ] Legal review of privacy claims
- [ ] Compliance with carbon standards
- [ ] Terms of service
- [ ] Privacy policy
- [ ] Data retention policy

---

## 📊 Monitoring

### Metrics to Track

```bash
# Prover Service
- Proof generation time (avg, p95, p99)
- Success/failure rate
- Concurrent requests
- Memory usage

# Backend
- API response time
- Request rate
- Error rate
- Database connections

# Smart Contracts
- Gas costs per transaction
- Transaction success rate
- Total credits issued
- Total credits retired

# Frontend
- Page load time
- API call latency
- User interactions
```

### Grafana Dashboard

```yaml
# Example Prometheus config
scrape_configs:
  - job_name: 'prover'
    static_configs:
      - targets: ['prover:8002']
  
  - job_name: 'backend'
    static_configs:
      - targets: ['backend:8001']
```

---

## 🐛 Troubleshooting

### Common Issues

**Circuit Compilation Fails:**
```bash
# Error: "command not found: circom"
# Fix: Install circom
git clone https://github.com/iden3/circom.git
cd circom && cargo build --release
sudo cp target/release/circom /usr/local/bin/
```

**Proof Generation Slow:**
```bash
# Issue: Taking >30 seconds
# Cause: Debug build
# Fix: Use release build
cargo build --release
cargo run --release
```

**Smart Contract Deployment Fails:**
```bash
# Error: "insufficient funds"
# Fix: Get testnet tokens from faucet

# Error: "nonce too low"
# Fix: Reset account in MetaMask or specify nonce
forge script Deploy.s.sol --nonce 123
```

**Frontend Can't Connect to Backend:**
```bash
# Issue: CORS error
# Fix: Check backend CORS settings in main.py
# Ensure frontend URL is in allowed origins
```

---

## 📚 Additional Resources

### Documentation
- Circom docs: https://docs.circom.io/
- Foundry book: https://book.getfoundry.sh/
- Polygon zkEVM: https://wiki.polygon.technology/

### Community
- Discord: discord.gg/zkcarbon
- GitHub Discussions: github.com/zkcarbon/discussions
- Twitter: @zkcarbon

---

## 🎓 Next Steps

1. **Test locally** - Get all components running
2. **Deploy to testnet** - Polygon zkEVM
3. **Get feedback** - Share with carbon market experts
4. **Write paper** - Submit to conferences
5. **Production deployment** - After audits
6. **Scale up** - Add more features

---

**Ready to change carbon markets!** 🌱🔐🚀
