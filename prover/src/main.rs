/*
 * ZK Carbon Prover Service
 * 
 * High-performance Rust service for generating zkSNARK proofs.
 * 
 * This service:
 * 1. Receives emission data from backend
 * 2. Generates Groth16 proofs using circuit constraints
 * 3. Returns proof for on-chain verification
 * 
 * Performance targets:
 * - <10 seconds per proof
 * - Support batch proof generation
 * - Concurrent request handling
 */

use actix_web::{web, App, HttpResponse, HttpServer, Responder};
use actix_cors::Cors;
use serde::{Deserialize, Serialize};
use std::sync::Arc;
use tokio::sync::Mutex;
use log::{info, error};

mod proof_generator;
mod circuit;
mod utils;

use proof_generator::ProofGenerator;

// Request/Response types
#[derive(Debug, Deserialize)]
struct ProofRequest {
    emissions: u64,
    baseline: u64,
    reduction_percentage: u8,
    salt: String,  // Random salt for commitment
}

#[derive(Debug, Serialize)]
struct ProofResponse {
    proof: Vec<String>,  // Groth16 proof components
    public_signals: Vec<String>,
    commitment: String,
    generation_time_ms: u128,
}

#[derive(Debug, Serialize)]
struct ErrorResponse {
    error: String,
}

// Application state
struct AppState {
    generator: Arc<Mutex<ProofGenerator>>,
    stats: Arc<Mutex<Stats>>,
}

#[derive(Default)]
struct Stats {
    total_proofs: u64,
    successful_proofs: u64,
    failed_proofs: u64,
    avg_generation_time: u128,
}

// API endpoints

/// Health check endpoint
async fn health() -> impl Responder {
    HttpResponse::Ok().json(serde_json::json!({
        "status": "healthy",
        "service": "zk-carbon-prover",
        "version": "0.1.0"
    }))
}

/// Generate proof for emissions verification
async fn generate_proof(
    data: web::Json<ProofRequest>,
    state: web::Data<AppState>,
) -> impl Responder {
    let start = std::time::Instant::now();
    
    info!("Generating proof for emissions: {}, baseline: {}", 
        data.emissions, data.baseline);
    
    // Validate inputs
    if data.emissions == 0 || data.baseline == 0 {
        return HttpResponse::BadRequest().json(ErrorResponse {
            error: "Emissions and baseline must be non-zero".to_string(),
        });
    }
    
    if data.reduction_percentage > 100 {
        return HttpResponse::BadRequest().json(ErrorResponse {
            error: "Reduction percentage must be <= 100".to_string(),
        });
    }
    
    // Check if emissions actually meet reduction requirement
    let target = (data.baseline as f64) * (1.0 - (data.reduction_percentage as f64) / 100.0);
    if (data.emissions as f64) > target {
        return HttpResponse::BadRequest().json(ErrorResponse {
            error: format!(
                "Emissions {} exceed target {}. Cannot generate valid proof.",
                data.emissions, target
            ),
        });
    }
    
    // Generate proof
    let generator = state.generator.lock().await;
    match generator.generate_baseline_proof(
        data.emissions,
        data.baseline,
        data.reduction_percentage,
        &data.salt,
    ).await {
        Ok(proof_data) => {
            let duration = start.elapsed().as_millis();
            
            // Update stats
            let mut stats = state.stats.lock().await;
            stats.total_proofs += 1;
            stats.successful_proofs += 1;
            stats.avg_generation_time = 
                (stats.avg_generation_time * (stats.total_proofs - 1) + duration) / stats.total_proofs;
            
            info!("Proof generated successfully in {}ms", duration);
            
            HttpResponse::Ok().json(ProofResponse {
                proof: proof_data.proof,
                public_signals: proof_data.public_signals,
                commitment: proof_data.commitment,
                generation_time_ms: duration,
            })
        },
        Err(e) => {
            let mut stats = state.stats.lock().await;
            stats.total_proofs += 1;
            stats.failed_proofs += 1;
            
            error!("Proof generation failed: {}", e);
            
            HttpResponse::InternalServerError().json(ErrorResponse {
                error: format!("Proof generation failed: {}", e),
            })
        }
    }
}

/// Get service statistics
async fn stats(state: web::Data<AppState>) -> impl Responder {
    let stats = state.stats.lock().await;
    
    HttpResponse::Ok().json(serde_json::json!({
        "total_proofs": stats.total_proofs,
        "successful_proofs": stats.successful_proofs,
        "failed_proofs": stats.failed_proofs,
        "success_rate": if stats.total_proofs > 0 {
            (stats.successful_proofs as f64 / stats.total_proofs as f64) * 100.0
        } else {
            0.0
        },
        "avg_generation_time_ms": stats.avg_generation_time,
    }))
}

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    // Initialize logger
    env_logger::init_from_env(env_logger::Env::default().default_filter_or("info"));
    
    info!("Starting ZK Carbon Prover Service");
    
    // Initialize proof generator
    // In production, this would load proving keys from disk
    let generator = ProofGenerator::new().expect("Failed to initialize generator");
    
    // Create app state
    let app_state = web::Data::new(AppState {
        generator: Arc::new(Mutex::new(generator)),
        stats: Arc::new(Mutex::new(Stats::default())),
    });
    
    info!("Prover initialized, starting HTTP server on 0.0.0.0:8002");
    
    // Start HTTP server
    HttpServer::new(move || {
        let cors = Cors::permissive(); // TODO: Restrict in production
        
        App::new()
            .wrap(cors)
            .app_data(app_state.clone())
            .route("/health", web::get().to(health))
            .route("/prove", web::post().to(generate_proof))
            .route("/stats", web::get().to(stats))
    })
    .bind(("0.0.0.0", 8002))?
    .run()
    .await
}
