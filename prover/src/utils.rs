/*
 * Utility functions for the prover service
 */

use sha2::{Sha256, Digest};
use anyhow::Result;

/// Generate a cryptographic commitment to a value
/// commitment = SHA256(value || salt)
pub fn generate_commitment(value: u64, salt: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(value.to_le_bytes());
    hasher.update(salt.as_bytes());
    let result = hasher.finalize();
    hex::encode(result)
}

/// Verify a commitment
pub fn verify_commitment(value: u64, salt: &str, expected: &str) -> bool {
    let computed = generate_commitment(value, salt);
    computed == expected
}

/// Convert field element to hex string
pub fn field_to_hex(value: &[u8]) -> String {
    hex::encode(value)
}

/// Convert hex string to field element
pub fn hex_to_field(hex_str: &str) -> Result<Vec<u8>> {
    hex::decode(hex_str).map_err(|e| anyhow::anyhow!("Invalid hex: {}", e))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_commitment_generation() {
        let commitment = generate_commitment(1000, "test_salt");
        assert_eq!(commitment.len(), 64); // SHA256 produces 32 bytes = 64 hex chars
    }

    #[test]
    fn test_commitment_verification() {
        let value = 1000;
        let salt = "test_salt_123";
        let commitment = generate_commitment(value, salt);
        
        assert!(verify_commitment(value, salt, &commitment));
        assert!(!verify_commitment(value + 1, salt, &commitment));
        assert!(!verify_commitment(value, "wrong_salt", &commitment));
    }

    #[test]
    fn test_hex_conversion() {
        let data = vec![0x01, 0x02, 0x03, 0xff];
        let hex = field_to_hex(&data);
        assert_eq!(hex, "010203ff");
        
        let decoded = hex_to_field(&hex).unwrap();
        assert_eq!(decoded, data);
    }
}
