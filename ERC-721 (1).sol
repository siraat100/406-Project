// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract TicketNFT is ERC721URIStorage, Ownable {

    uint256 private _nextTokenId;
    address public minter;

    constructor() 
        ERC721("TicketNFTCollection", "ETIX") 
        Ownable(msg.sender)
    {
        _nextTokenId = 1;
    }

    modifier onlyAuthorized() {
        require(
            msg.sender == owner() || msg.sender == minter,
            "Not authorized"
        );
        _;
    }

    function setMinter(address _minter) external onlyOwner {
        minter = _minter;
    }

    function mintNFT(address recipient, string memory metadataURI)
        public
        onlyAuthorized
        returns (uint256)
    {
        uint256 tokenId = _nextTokenId;
        _nextTokenId++;

        _safeMint(recipient, tokenId);
        _setTokenURI(tokenId, metadataURI);

        return tokenId;
    }

    function burnNFT(uint256 tokenId) external onlyAuthorized {
        _burn(tokenId);
    }
}
