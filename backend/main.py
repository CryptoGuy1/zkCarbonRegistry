"""
ZK Carbon Registry - Backend API

Data pipeline that:
1. Receives IoT sensor data (methane, CO2, etc.)
2. Validates and preprocesses emissions data
3. Requests proof generation from Rust prover
4. Submits verified transactions to blockchain

This extends the TRACC and ADAM frameworks with zk-proof capabilities.
"""

from fastapi import FastAPI, HTTPException, BackgroundTasks
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from typing import Optional, List
import httpx
import asyncio
from datetime import datetime, timedelta
import hashlib
import secrets
import logging

# Initialize FastAPI
app = FastAPI(
    title="ZK Carbon Backend",
    description="Data pipeline for zero-knowledge carbon credit registry",
    version="0.1.0"
)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Restrict in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Configuration
PROVER_URL = "http://localhost:8002"
BLOCKCHAIN_RPC = "https://rpc.public.zkevm-test.net"

logger = logging.getLogger(__name__)

# Models
class SensorData(BaseModel):
    """IoT sensor reading"""
    sensor_id: str
    emissions_value: float  # tons CO2e
    timestamp: datetime
    gas_type: str = "CO2"  # CO2, CH4, N2O
    location: Optional[str] = None

class EmissionReport(BaseModel):
    """Aggregated emissions report"""
    company_id: str
    period_start: datetime
    period_end: datetime
    total_emissions: float
    baseline_emissions: float
    sensor_readings: List[SensorData]

class ProofRequest(BaseModel):
    """Request to generate proof"""
    emissions: int
    baseline: int
    reduction_percentage: int = Field(ge=0, le=100)

# In-memory storage (use database in production)
sensor_readings = {}
company_baselines = {}

@app.get("/")
async def root():
    return {
        "service": "ZK Carbon Backend",
        "version": "0.1.0",
        "status": "operational"
    }

@app.post("/api/sensor/reading")
async def receive_sensor_data(data: SensorData):
    """
    Receive data from IoT sensors
    
    Supports integration with various sensors:
    - MQ-4 (methane)
    - MQ-135 (CO2)
    - DHT sensors (temperature/humidity for calculations)
    """
    logger.info(f"Received reading from sensor {data.sensor_id}: {data.emissions_value} tons CO2e")
    
    # Store reading
    if data.sensor_id not in sensor_readings:
        sensor_readings[data.sensor_id] = []
    
    sensor_readings[data.sensor_id].append(data)
    
    # Keep only last 1000 readings per sensor
    if len(sensor_readings[data.sensor_id]) > 1000:
        sensor_readings[data.sensor_id] = sensor_readings[data.sensor_id][-1000:]
    
    return {
        "status": "received",
        "sensor_id": data.sensor_id,
        "timestamp": data.timestamp
    }

@app.post("/api/emissions/report")
async def submit_emission_report(report: EmissionReport):
    """
    Submit aggregated emissions report for verification
    
    This triggers the zkSNARK proof generation workflow
    """
    logger.info(f"Processing emission report for {report.company_id}")
    
    # Validate report
    if report.total_emissions <= 0:
        raise HTTPException(status_code=400, detail="Invalid emissions value")
    
    if report.baseline_emissions <= 0:
        raise HTTPException(status_code=400, detail="Invalid baseline value")
    
    # Calculate reduction percentage
    reduction = ((report.baseline_emissions - report.total_emissions) / report.baseline_emissions) * 100
    
    if reduction < 0:
        raise HTTPException(
            status_code=400,
            detail=f"Emissions increased by {abs(reduction):.1f}% - no credits can be issued"
        )
    
    # Generate random salt for commitment
    salt = secrets.token_hex(32)
    
    # Request proof from Rust prover
    try:
        async with httpx.AsyncClient() as client:
            proof_response = await client.post(
                f"{PROVER_URL}/prove",
                json={
                    "emissions": int(report.total_emissions),
                    "baseline": int(report.baseline_emissions),
                    "reduction_percentage": int(reduction),
                    "salt": salt
                },
                timeout=30.0
            )
            
            if proof_response.status_code != 200:
                raise HTTPException(
                    status_code=500,
                    detail=f"Proof generation failed: {proof_response.text}"
                )
            
            proof_data = proof_response.json()
    
    except httpx.RequestError as e:
        raise HTTPException(
            status_code=503,
            detail=f"Prover service unavailable: {str(e)}"
        )
    
    # In production, would submit to blockchain here
    # For now, return proof data for frontend to submit
    
    return {
        "status": "proof_generated",
        "company_id": report.company_id,
        "reduction_percentage": reduction,
        "credits_eligible": int((report.baseline_emissions - report.total_emissions) * 0.9),  # 90% efficiency factor
        "proof": proof_data["proof"],
        "public_signals": proof_data["public_signals"],
        "generation_time_ms": proof_data["generation_time_ms"]
    }

@app.get("/api/company/{company_id}/baseline")
async def get_company_baseline(company_id: str):
    """Get company's baseline emissions"""
    if company_id not in company_baselines:
        raise HTTPException(status_code=404, detail="Baseline not found")
    
    return company_baselines[company_id]

@app.post("/api/company/{company_id}/baseline")
async def set_company_baseline(company_id: str, baseline: float):
    """Set company's baseline emissions"""
    if baseline <= 0:
        raise HTTPException(status_code=400, detail="Baseline must be positive")
    
    # Generate commitment
    salt = secrets.token_hex(32)
    commitment = hashlib.sha256(
        f"{int(baseline)}{salt}".encode()
    ).hexdigest()
    
    company_baselines[company_id] = {
        "baseline": baseline,
        "commitment": commitment,
        "salt": salt,
        "set_at": datetime.utcnow().isoformat()
    }
    
    return {
        "status": "baseline_set",
        "company_id": company_id,
        "commitment": commitment
    }

@app.get("/api/sensor/{sensor_id}/readings")
async def get_sensor_readings(
    sensor_id: str,
    limit: int = 100
):
    """Get recent readings from sensor"""
    if sensor_id not in sensor_readings:
        return {"readings": []}
    
    readings = sensor_readings[sensor_id][-limit:]
    return {
        "sensor_id": sensor_id,
        "count": len(readings),
        "readings": [r.dict() for r in readings]
    }

@app.get("/api/stats")
async def get_statistics():
    """Get system statistics"""
    total_sensors = len(sensor_readings)
    total_readings = sum(len(readings) for readings in sensor_readings.values())
    total_companies = len(company_baselines)
    
    return {
        "total_sensors": total_sensors,
        "total_readings": total_readings,
        "total_companies": total_companies,
        "timestamp": datetime.utcnow().isoformat()
    }

# Background task: Aggregate sensor data periodically
async def aggregate_sensor_data():
    """
    Background task that aggregates sensor readings
    and triggers proof generation for eligible companies
    """
    while True:
        logger.info("Running sensor data aggregation...")
        
        # In production:
        # 1. Query database for readings in time window
        # 2. Aggregate by company/facility
        # 3. Compare against baseline
        # 4. Trigger proof generation if reduction achieved
        
        await asyncio.sleep(3600)  # Run every hour

@app.on_event("startup")
async def startup_event():
    """Initialize on startup"""
    logger.info("=== ZK Carbon Backend Starting ===")
    logger.info(f"Prover URL: {PROVER_URL}")
    logger.info(f"Blockchain RPC: {BLOCKCHAIN_RPC}")
    
    # Start background task
    # asyncio.create_task(aggregate_sensor_data())

if __name__ == "__main__":
    import uvicorn
    
    uvicorn.run(
        app,
        host="0.0.0.0",
        port=8001,
        log_level="info"
    )
