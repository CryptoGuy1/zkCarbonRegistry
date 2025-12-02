// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

/**
 * @title CarbonCreditToken
 * @dev ERC-1155 token representing fractional carbon credits
 * 
 * Each token ID represents a unique batch of carbon credits with metadata:
 * - Issuer company
 * - Verification method (zkSNARK proof hash)
 * - Time period
 * - Carbon standard (ISO 14064, GHG Protocol, etc.)
 * - Vintage (year of emission reduction)
 * 
 * Credits can be:
 * - Traded (transferred between accounts)
 * - Retired (burned to claim offset, non-reversible)
 * - Fractionalized (1 credit = 1000 units for precise trading)
 */

contract CarbonCreditToken is ERC1155, AccessControl, Pausable {
    
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant REGISTRY_ROLE = keccak256("REGISTRY_ROLE");
    
    // Token metadata
    struct CreditBatch {
        address issuer;           // Company that reduced emissions
        bytes32 proofHash;        // zkSNARK proof hash for verification
        uint256 vintage;          // Year of emission reduction
        uint256 timestamp;        // When credits were issued
        string standard;          // "ISO_14064", "GHG_PROTOCOL", "VERRA", etc.
        string methodology;       // Specific methodology used
        bool retired;             // Whether batch has been retired
    }
    
    // Token ID => Credit metadata
    mapping(uint256 => CreditBatch) public credits;
    
    // Token ID => Amount retired
    mapping(uint256 => uint256) public retiredAmount;
    
    // Account => Token ID => Amount retired (for tracking individual retirements)
    mapping(address => mapping(uint256 => uint256)) public accountRetirements;
    
    // Total credits issued
    uint256 public totalIssued;
    
    // Total credits retired
    uint256 public totalRetired;
    
    // Counter for token IDs
    uint256 private _tokenIdCounter;
    
    // Events
    event CreditsIssued(
        uint256 indexed tokenId,
        address indexed issuer,
        uint256 amount,
        bytes32 proofHash,
        uint256 vintage
    );
    
    event CreditsRetired(
        uint256 indexed tokenId,
        address indexed retiree,
        uint256 amount
    );
    
    constructor() ERC1155("https://api.zkcarbon.io/metadata/{id}.json") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
    }
    
    /**
     * @dev Issue new carbon credits
     * Can only be called by registry contract after zkSNARK verification
     */
    function issueCredits(
        address issuer,
        uint256 amount,
        bytes32 proofHash,
        uint256 vintage,
        string memory standard,
        string memory methodology
    ) external onlyRole(REGISTRY_ROLE) returns (uint256) {
        require(amount > 0, "Amount must be positive");
        require(issuer != address(0), "Invalid issuer");
        
        uint256 tokenId = _tokenIdCounter++;
        
        // Store metadata
        credits[tokenId] = CreditBatch({
            issuer: issuer,
            proofHash: proofHash,
            vintage: vintage,
            timestamp: block.timestamp,
            standard: standard,
            methodology: methodology,
            retired: false
        });
        
        // Mint tokens
        _mint(issuer, tokenId, amount, "");
        
        totalIssued += amount;
        
        emit CreditsIssued(tokenId, issuer, amount, proofHash, vintage);
        
        return tokenId;
    }
    
    /**
     * @dev Retire carbon credits (burn to claim offset)
     * This is irreversible and represents using the credit for carbon offsetting
     */
    function retireCredits(uint256 tokenId, uint256 amount) external {
        require(amount > 0, "Amount must be positive");
        require(balanceOf(msg.sender, tokenId) >= amount, "Insufficient balance");
        require(!credits[tokenId].retired, "Batch already retired");
        
        // Burn the tokens
        _burn(msg.sender, tokenId, amount);
        
        // Update retirement tracking
        retiredAmount[tokenId] += amount;
        accountRetirements[msg.sender][tokenId] += amount;
        totalRetired += amount;
        
        emit CreditsRetired(tokenId, msg.sender, amount);
    }
    
    /**
     * @dev Get credit batch information
     */
    function getCreditInfo(uint256 tokenId) external view returns (
        address issuer,
        bytes32 proofHash,
        uint256 vintage,
        uint256 timestamp,
        string memory standard,
        string memory methodology,
        uint256 totalSupply,
        uint256 retired
    ) {
        CreditBatch memory credit = credits[tokenId];
        return (
            credit.issuer,
            credit.proofHash,
            credit.vintage,
            credit.timestamp,
            credit.standard,
            credit.methodology,
            totalSupply(tokenId),
            retiredAmount[tokenId]
        );
    }
    
    /**
     * @dev Get total supply of a token ID
     * Total supply = minted - burned
     */
    function totalSupply(uint256 tokenId) public view returns (uint256) {
        // In ERC1155, we track this separately since there's no native totalSupply
        // This is a simplification - in production, would use a proper supply tracking mechanism
        return 0; // TODO: Implement proper supply tracking
    }
    
    /**
     * @dev Override transfer to prevent trading of retired batches
     */
    function safeTransferFrom(
        address from,
        address to,
        uint256 id,
        uint256 amount,
        bytes memory data
    ) public override whenNotPaused {
        require(!credits[id].retired, "Cannot transfer retired credits");
        super.safeTransferFrom(from, to, id, amount, data);
    }
    
    /**
     * @dev Batch transfer override
     */
    function safeBatchTransferFrom(
        address from,
        address to,
        uint256[] memory ids,
        uint256[] memory amounts,
        bytes memory data
    ) public override whenNotPaused {
        for (uint256 i = 0; i < ids.length; i++) {
            require(!credits[ids[i]].retired, "Cannot transfer retired credits");
        }
        super.safeBatchTransferFrom(from, to, ids, amounts, data);
    }
    
    /**
     * @dev Pause contract (emergency use only)
     */
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }
    
    /**
     * @dev Unpause contract
     */
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }
    
    /**
     * @dev Update metadata URI
     */
    function setURI(string memory newuri) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _setURI(newuri);
    }
    
    // Required override
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC1155, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
