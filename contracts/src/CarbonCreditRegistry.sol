// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./CarbonCreditToken.sol";
import "./interfaces/IVerifier.sol";

/**
 * @title CarbonCreditRegistry
 * @dev Main registry contract that coordinates zkSNARK verification and credit issuance
 * 
 * Flow:
 * 1. Company submits proof of emissions reduction (zkSNARK)
 * 2. Contract verifies proof using Verifier contract
 * 3. If valid, credits are issued via CarbonCreditToken
 * 4. Credits are tracked in registry
 * 
 * This contract acts as the bridge between zero-knowledge proofs
 * and on-chain carbon credit tokens.
 */

contract CarbonCreditRegistry {
    
    // Contracts
    CarbonCreditToken public creditToken;
    IVerifier public emissionsVerifier;
    IVerifier public baselineVerifier;
    IVerifier public creditCalculatorVerifier;
    
    // Owner
    address public owner;
    
    // Company registry
    struct Company {
        string name;
        bool registered;
        uint256 totalCreditsIssued;
        uint256 totalCreditsRetired;
        uint256 lastVerification;
    }
    
    mapping(address => Company) public companies;
    
    // Baseline commitments (company => commitment hash)
    // This binds companies to their baseline emissions
    mapping(address => bytes32) public baselineCommitments;
    
    // Verification records
    struct Verification {
        address company;
        bytes32 proofHash;
        uint256 timestamp;
        uint256 creditsIssued;
        bool verified;
    }
    
    mapping(bytes32 => Verification) public verifications;
    
    // Carbon standards
    mapping(string => bool) public supportedStandards;
    
    // Events
    event CompanyRegistered(address indexed company, string name);
    event BaselineSet(address indexed company, bytes32 commitment);
    event ProofVerified(address indexed company, bytes32 proofHash, uint256 credits);
    event VerificationFailed(address indexed company, bytes32 proofHash);
    
    // Modifiers
    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }
    
    modifier onlyRegistered() {
        require(companies[msg.sender].registered, "Company not registered");
        _;
    }
    
    constructor(address _creditToken) {
        owner = msg.sender;
        creditToken = CarbonCreditToken(_creditToken);
        
        // Add supported standards
        supportedStandards["ISO_14064"] = true;
        supportedStandards["GHG_PROTOCOL"] = true;
        supportedStandards["VERRA"] = true;
    }
    
    /**
     * @dev Register a company in the registry
     */
    function registerCompany(string memory name) external {
        require(!companies[msg.sender].registered, "Already registered");
        require(bytes(name).length > 0, "Name cannot be empty");
        
        companies[msg.sender] = Company({
            name: name,
            registered: true,
            totalCreditsIssued: 0,
            totalCreditsRetired: 0,
            lastVerification: 0
        });
        
        emit CompanyRegistered(msg.sender, name);
    }
    
    /**
     * @dev Set baseline emissions (commitment)
     * This must be done before claiming credits
     */
    function setBaseline(bytes32 commitment) external onlyRegistered {
        require(commitment != bytes32(0), "Invalid commitment");
        require(baselineCommitments[msg.sender] == bytes32(0), "Baseline already set");
        
        baselineCommitments[msg.sender] = commitment;
        
        emit BaselineSet(msg.sender, commitment);
    }
    
    /**
     * @dev Submit proof and claim carbon credits
     * 
     * This is the main function where the magic happens!
     * 
     * @param proof zkSNARK proof (Groth16 format: [pA, pB, pC])
     * @param publicSignals Public inputs to the circuit
     * @param amount Amount of credits to claim
     * @param vintage Year of emission reduction
     * @param standard Carbon standard used
     */
    function claimCredits(
        uint256[8] memory proof,  // Groth16 proof format
        uint256[4] memory publicSignals,
        uint256 amount,
        uint256 vintage,
        string memory standard,
        string memory methodology
    ) external onlyRegistered returns (uint256) {
        require(supportedStandards[standard], "Unsupported standard");
        require(vintage >= 2020 && vintage <= block.timestamp / 365 days + 1970, "Invalid vintage");
        require(baselineCommitments[msg.sender] != bytes32(0), "Baseline not set");
        
        // Verify the zkSNARK proof
        // The proof shows: emissions < baseline * (1 - reduction%)
        // Without revealing actual emissions!
        bool verified = verifyProof(proof, publicSignals);
        require(verified, "Proof verification failed");
        
        // Create proof hash for tracking
        bytes32 proofHash = keccak256(abi.encodePacked(proof, publicSignals));
        
        // Ensure this proof hasn't been used before (prevent replay)
        require(!verifications[proofHash].verified, "Proof already used");
        
        // Issue credits via token contract
        uint256 tokenId = creditToken.issueCredits(
            msg.sender,
            amount,
            proofHash,
            vintage,
            standard,
            methodology
        );
        
        // Record verification
        verifications[proofHash] = Verification({
            company: msg.sender,
            proofHash: proofHash,
            timestamp: block.timestamp,
            creditsIssued: amount,
            verified: true
        });
        
        // Update company stats
        companies[msg.sender].totalCreditsIssued += amount;
        companies[msg.sender].lastVerification = block.timestamp;
        
        emit ProofVerified(msg.sender, proofHash, amount);
        
        return tokenId;
    }
    
    /**
     * @dev Verify zkSNARK proof using verifier contract
     * 
     * In practice, this would call the auto-generated Solidity verifier
     * from the Circom circuit compilation
     */
    function verifyProof(
        uint256[8] memory proof,
        uint256[4] memory publicSignals
    ) internal view returns (bool) {
        // TODO: Implement actual verifier call
        // For now, return true for testing
        // In production:
        // return baselineVerifier.verifyProof(proof, publicSignals);
        
        // Placeholder verification logic
        // Check proof is not all zeros
        bool nonZero = false;
        for (uint i = 0; i < 8; i++) {
            if (proof[i] != 0) {
                nonZero = true;
                break;
            }
        }
        return nonZero;
    }
    
    /**
     * @dev Update verifier contracts (in case of upgrades)
     */
    function setVerifiers(
        address _emissionsVerifier,
        address _baselineVerifier,
        address _creditCalculator
    ) external onlyOwner {
        emissionsVerifier = IVerifier(_emissionsVerifier);
        baselineVerifier = IVerifier(_baselineVerifier);
        creditCalculatorVerifier = IVerifier(_creditCalculator);
    }
    
    /**
     * @dev Add supported carbon standard
     */
    function addStandard(string memory standard) external onlyOwner {
        supportedStandards[standard] = true;
    }
    
    /**
     * @dev Get company information
     */
    function getCompanyInfo(address company) external view returns (
        string memory name,
        bool registered,
        uint256 totalCreditsIssued,
        uint256 totalCreditsRetired,
        uint256 lastVerification,
        bytes32 baseline
    ) {
        Company memory c = companies[company];
        return (
            c.name,
            c.registered,
            c.totalCreditsIssued,
            c.totalCreditsRetired,
            c.lastVerification,
            baselineCommitments[company]
        );
    }
}
