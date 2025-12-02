#!/bin/bash

# zkCarbon Quick Start Script
# Starts all components in correct order

set -e

echo "🌱 Starting zkCarbon System..."
echo "================================"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if running in project root
if [ ! -d "circuits" ] || [ ! -d "contracts" ] || [ ! -d "prover" ] || [ ! -d "backend" ] || [ ! -d "frontend" ]; then
    echo "Error: Must run from project root directory"
    exit 1
fi

# Function to check if port is in use
check_port() {
    if lsof -Pi :$1 -sTCP:LISTEN -t >/dev/null ; then
        echo "Warning: Port $1 is already in use"
        return 1
    fi
    return 0
}

# Check required ports
echo -e "${BLUE}Checking ports...${NC}"
check_port 8002 || echo "  Prover port 8002 in use"
check_port 8001 || echo "  Backend port 8001 in use"
check_port 3000 || echo "  Frontend port 3000 in use"
echo ""

# Start Prover Service
echo -e "${GREEN}1. Starting Rust Prover Service (port 8002)...${NC}"
cd prover
if [ ! -f "target/release/zk-carbon-prover" ]; then
    echo "  Building prover (this may take a minute)..."
    cargo build --release
fi
cargo run --release > ../logs/prover.log 2>&1 &
PROVER_PID=$!
echo "  Prover started (PID: $PROVER_PID)"
echo ""

# Wait for prover to be ready
sleep 3

# Start Backend
echo -e "${GREEN}2. Starting Python Backend (port 8001)...${NC}"
cd ../backend
if [ ! -d "venv" ]; then
    echo "  Creating virtual environment..."
    python3 -m venv venv
    source venv/bin/activate
    pip install -r requirements.txt
else
    source venv/bin/activate
fi
python main.py > ../logs/backend.log 2>&1 &
BACKEND_PID=$!
echo "  Backend started (PID: $BACKEND_PID)"
echo ""

# Wait for backend to be ready
sleep 3

# Start Frontend
echo -e "${GREEN}3. Starting React Frontend (port 3000)...${NC}"
cd ../frontend
if [ ! -d "node_modules" ]; then
    echo "  Installing dependencies..."
    npm install
fi
npm run dev > ../logs/frontend.log 2>&1 &
FRONTEND_PID=$!
echo "  Frontend started (PID: $FRONTEND_PID)"
echo ""

# Save PIDs to file
cd ..
echo "$PROVER_PID" > .pids
echo "$BACKEND_PID" >> .pids
echo "$FRONTEND_PID" >> .pids

# Wait a bit and check services
sleep 5

echo "================================"
echo -e "${GREEN}✓ All services started!${NC}"
echo ""
echo "Services:"
echo "  Prover:   http://localhost:8002 (PID: $PROVER_PID)"
echo "  Backend:  http://localhost:8001 (PID: $BACKEND_PID)"
echo "  Frontend: http://localhost:3000 (PID: $FRONTEND_PID)"
echo ""
echo "Logs:"
echo "  Prover:   tail -f logs/prover.log"
echo "  Backend:  tail -f logs/backend.log"
echo "  Frontend: tail -f logs/frontend.log"
echo ""
echo "To stop all services: ./scripts/stop.sh"
echo ""
echo "🚀 Open http://localhost:3000 to get started!"
