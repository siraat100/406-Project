// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract Vault {
    IERC20 public immutable token;
    IGovernanceNFT public immutable governanceNFT;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;

    address public admin;
    uint256 public feePercent = 2; // 2 percent fee
    string public membershipMetadataURI;

    uint256 private _membershipTokenId;

    mapping(uint256 => address) public ownerOfMembershipToken;
    mapping(address => uint256) public balanceOfMembershipToken;
    mapping(address => uint256) public membershipTokenOf;


    event MembershipMinted(address user, uint256 tokenId);
    event MembershipRevoked(address user);
    event Deposit(address indexed user, uint256 assets, uint256 sharesMinted);
    event Withdraw(
        address indexed user,
        uint256 sharesBurned,
        uint256 assetsReturned,
        uint256 feePaid
    );

    constructor(
        address _token,
        address _governanceNFT,
        string memory _membershipMetadataURI
    ) {
        token = IERC20(_token);
        governanceNFT = IGovernanceNFT(_governanceNFT);
        admin = msg.sender;
        membershipMetadataURI = _membershipMetadataURI;
    }

    function _mintMembership(address to) internal {
        // Only mint if user doesn't already have one
        if (membershipTokenOf[to] != 0) {
            return;
        }

        uint256 tokenId = governanceNFT.mintNFT(to, membershipMetadataURI);
        _membershipTokenId = tokenId;

        ownerOfMembershipToken[tokenId] = to;
        balanceOfMembershipToken[to] = 1;
        membershipTokenOf[to] = tokenId;

        emit MembershipMinted(to, tokenId);
    }

    function _revokeMembership(address user) internal {
        uint256 tokenId = membershipTokenOf[user];

        if (tokenId == 0) return;

        governanceNFT.burnNFT(tokenId);

        delete ownerOfMembershipToken[tokenId];
        delete membershipTokenOf[user];
        balanceOfMembershipToken[user] = 0;

        emit MembershipRevoked(user);
    }


    function _mint(address _to, uint256 _shares) private {
        totalSupply += _shares;
        balanceOf[_to] += _shares;

        // Mint governance NFT
        _mintMembership(_to);
    }

    function _burn(address _from, uint256 _shares) private {
        totalSupply -= _shares;
        balanceOf[_from] -= _shares;
    }


    function deposit(uint256 _amount) external {
        require(_amount > 0, "Deposit amount must be greater than zero");

        uint256 shares;

        if (totalSupply == 0) {
            shares = _amount;
        } else {
            uint256 vaultBalance = token.balanceOf(address(this));
            require(vaultBalance > 0, "Vault has no collateral");

            shares = (_amount * totalSupply) / vaultBalance;
        }

        require(shares > 0, "Deposit too small");

        _mint(msg.sender, shares);

        require(
            token.transferFrom(msg.sender, address(this), _amount),
            "Token transfer failed"
        );

        emit Deposit(msg.sender, _amount, shares);
    }


    function withdraw(uint256 _shares) external {
        require(_shares > 0, "Withdraw shares must be greater than zero");
        require(totalSupply > 0, "Vault has no shares");
        require(balanceOf[msg.sender] >= _shares, "Not enough vault shares");

        uint256 vaultBalance = token.balanceOf(address(this));

        uint256 grossAmount = (_shares * vaultBalance) / totalSupply;

        _burn(msg.sender, _shares);


        uint256 fee = (grossAmount * feePercent) / 100;
        uint256 amountAfterFee = grossAmount - fee;

        // Transfer to user
        require(token.transfer(msg.sender, amountAfterFee), "User transfer failed");

        // Transfer fee to admin
        require(token.transfer(admin, fee), "Fee transfer failed");


        if (balanceOf[msg.sender] == 0) {
            _revokeMembership(msg.sender);
        }

        emit Withdraw(msg.sender, _shares, amountAfterFee, fee);
    }
}

interface IGovernanceNFT {
    function mintNFT(address recipient, string memory metadataURI)
        external
        returns (uint256);

    function burnNFT(uint256 tokenId) external;
}

interface IERC20 {
    function totalSupply() external view returns (uint256);

    function balanceOf(address account) external view returns (uint256);

    function transfer(address recipient, uint256 amount)
        external
        returns (bool);

    function allowance(address owner, address spender)
        external
        view
        returns (uint256);

    function approve(address spender, uint256 amount) external returns (bool);

    function transferFrom(address sender, address recipient, uint256 amount)
        external
        returns (bool);

    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Approval(
        address indexed owner, address indexed spender, uint256 amount
    );
}
