// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC1155/IERC1155.sol";
import "@openzeppelin/contracts/token/ERC1155/utils/ERC1155Holder.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/**
 * @title CreditMarketplace
 * @dev Simple marketplace for trading carbon credits
 * 
 * Features:
 * - List credits for sale at fixed price
 * - Buy credits directly
 * - Cancel listings
 * - Platform fee (goes to registry maintenance)
 */

contract CreditMarketplace is ERC1155Holder, ReentrancyGuard {
    
    IERC1155 public creditToken;
    address public feeRecipient;
    uint256 public platformFee = 250; // 2.5% (basis points)
    
    struct Listing {
        address seller;
        uint256 tokenId;
        uint256 amount;
        uint256 pricePerCredit; // in wei
        bool active;
    }
    
    mapping(bytes32 => Listing) public listings;
    
    event Listed(bytes32 indexed listingId, address indexed seller, uint256 tokenId, uint256 amount, uint256 price);
    event Purchased(bytes32 indexed listingId, address indexed buyer, uint256 amount, uint256 totalPrice);
    event Cancelled(bytes32 indexed listingId);
    
    constructor(address _creditToken, address _feeRecipient) {
        creditToken = IERC1155(_creditToken);
        feeRecipient = _feeRecipient;
    }
    
    /**
     * @dev List credits for sale
     */
    function listCredits(
        uint256 tokenId,
        uint256 amount,
        uint256 pricePerCredit
    ) external returns (bytes32) {
        require(amount > 0, "Amount must be positive");
        require(pricePerCredit > 0, "Price must be positive");
        
        // Transfer credits to marketplace (escrow)
        creditToken.safeTransferFrom(msg.sender, address(this), tokenId, amount, "");
        
        // Create listing
        bytes32 listingId = keccak256(abi.encodePacked(msg.sender, tokenId, block.timestamp));
        
        listings[listingId] = Listing({
            seller: msg.sender,
            tokenId: tokenId,
            amount: amount,
            pricePerCredit: pricePerCredit,
            active: true
        });
        
        emit Listed(listingId, msg.sender, tokenId, amount, pricePerCredit);
        
        return listingId;
    }
    
    /**
     * @dev Buy credits from listing
     */
    function buyCredits(bytes32 listingId, uint256 amount) external payable nonReentrant {
        Listing storage listing = listings[listingId];
        require(listing.active, "Listing not active");
        require(amount <= listing.amount, "Insufficient amount available");
        
        uint256 totalPrice = amount * listing.pricePerCredit;
        require(msg.value >= totalPrice, "Insufficient payment");
        
        // Calculate fee
        uint256 fee = (totalPrice * platformFee) / 10000;
        uint256 sellerAmount = totalPrice - fee;
        
        // Transfer credits to buyer
        creditToken.safeTransferFrom(address(this), msg.sender, listing.tokenId, amount, "");
        
        // Pay seller
        (bool success, ) = listing.seller.call{value: sellerAmount}("");
        require(success, "Payment to seller failed");
        
        // Pay platform fee
        (bool feeSuccess, ) = feeRecipient.call{value: fee}("");
        require(feeSuccess, "Fee payment failed");
        
        // Update listing
        listing.amount -= amount;
        if (listing.amount == 0) {
            listing.active = false;
        }
        
        // Refund excess
        if (msg.value > totalPrice) {
            (bool refundSuccess, ) = msg.sender.call{value: msg.value - totalPrice}("");
            require(refundSuccess, "Refund failed");
        }
        
        emit Purchased(listingId, msg.sender, amount, totalPrice);
    }
    
    /**
     * @dev Cancel listing and return credits
     */
    function cancelListing(bytes32 listingId) external {
        Listing storage listing = listings[listingId];
        require(listing.active, "Listing not active");
        require(listing.seller == msg.sender, "Not seller");
        
        // Return credits to seller
        creditToken.safeTransferFrom(address(this), msg.sender, listing.tokenId, listing.amount, "");
        
        listing.active = false;
        
        emit Cancelled(listingId);
    }
}
