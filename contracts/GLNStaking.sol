// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

interface IBonusManager {
    function lockBonusForStake(address user, uint256 campaignId, uint256 amount) external returns (bool);
    function unlockBonusFromStake(address user, uint256 campaignId, uint256 amount) external returns (bool);
}

contract GLNStaking is ReentrancyGuard, Ownable {
    IERC20 public immutable gln;
    IBonusManager public bonusManager;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => uint256) public tokenStakeOf;

    uint256 public rewardPerTokenStored;
    mapping(address => uint256) public userRewardPerTokenPaid;
    mapping(address => uint256) public rewards;

    uint256 private constant SCALE = 1e18;

    event StakedToken(address indexed user, uint256 amount);
    event StakedBonus(address indexed user, uint256 campaignId, uint256 amount);
    event WithdrawnToken(address indexed user, uint256 amount);
    event RewardPaid(address indexed user, uint256 amount);
    event RewardsFunded(address indexed funder, uint256 amount);

    constructor(address _gln, address _bonusManager) {
        require(_gln != address(0), "zero token");
        require(_bonusManager != address(0), "zero bonus");
        gln = IERC20(_gln);
        bonusManager = IBonusManager(_bonusManager);
    }

    function stake(uint256 amount) external nonReentrant {
        require(amount > 0, "zero");
        _updateReward(msg.sender);
        require(gln.transferFrom(msg.sender, address(this), amount), "transferFrom failed");
        tokenStakeOf[msg.sender] += amount;
        balanceOf[msg.sender] += amount;
        totalSupply += amount;
        emit StakedToken(msg.sender, amount);
    }

    function stakeWithBonus(uint256 campaignId, uint256 amount) external nonReentrant {
        require(amount > 0, "zero");
        _updateReward(msg.sender);
        bool ok = bonusManager.lockBonusForStake(msg.sender, campaignId, amount);
        require(ok, "lock failed");
        balanceOf[msg.sender] += amount;
        totalSupply += amount;
        emit StakedBonus(msg.sender, campaignId, amount);
    }

    function withdraw(uint256 amount) external nonReentrant {
        require(amount > 0, "zero");
        require(tokenStakeOf[msg.sender] >= amount, "insufficient token stake");
        _updateReward(msg.sender);
        tokenStakeOf[msg.sender] -= amount;
        balanceOf[msg.sender] -= amount;
        totalSupply -= amount;
        require(gln.transfer(msg.sender, amount), "transfer failed");
        emit WithdrawnToken(msg.sender, amount);
    }

    function claim() external nonReentrant {
        _updateReward(msg.sender);
        uint256 reward = rewards[msg.sender];
        require(reward > 0, "no rewards");
        rewards[msg.sender] = 0;
        require(gln.transfer(msg.sender, reward), "transfer failed");
        emit RewardPaid(msg.sender, reward);
    }

    function fundRewards(uint256 amount) external onlyOwner {
        require(amount > 0, "zero");
        require(gln.transferFrom(msg.sender, address(this), amount), "fund failed");
        if (totalSupply > 0) {
            rewardPerTokenStored += (amount * SCALE) / totalSupply;
        }
        emit RewardsFunded(msg.sender, amount);
    }

    function earned(address account) public view returns (uint256) {
        uint256 _balance = balanceOf[account];
        uint256 _delta = rewardPerTokenStored - userRewardPerTokenPaid[account];
        return rewards[account] + (_balance * _delta) / SCALE;
    }

    function _updateReward(address account) internal {
        if (account != address(0)) {
            rewards[account] = earned(account);
            userRewardPerTokenPaid[account] = rewardPerTokenStored;
        }
    }

    function setBonusManager(address bm) external onlyOwner {
        bonusManager = IBonusManager(bm);
    }

    function rescueERC20(address token, address to, uint256 amount) external onlyOwner {
        require(token != address(gln), "cannot rescue GLN");
        IERC20(token).transfer(to, amount);
    }
}
