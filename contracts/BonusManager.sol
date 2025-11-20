// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

contract BonusManager is Ownable {
    struct Campaign {
        uint256 id;
        uint256 amountPerClaim;
        uint256 start;
        uint256 end;
        uint256 reclaimAfter;
        bool exists;
    }

    mapping(uint256 => Campaign) public campaigns;
    mapping(uint256 => mapping(address => bool)) public claimed;
    mapping(address => mapping(uint256 => uint256)) public stakedFromBonus;
    mapping(address => mapping(uint256 => uint256)) public bonusBalance;

    event CampaignCreated(uint256 id, uint256 amountPerClaim, uint256 start, uint256 end, uint256 reclaimAfter);
    event Claimed(uint256 campaignId, address user);
    event Reclaimed(uint256 campaignId, address user, uint256 amount);
    event BonusStaked(address user, uint256 campaignId, uint256 amount);
    event BonusUnstaked(address user, uint256 campaignId, uint256 amount);

    function createCampaign(
        uint256 id,
        uint256 amountPerClaim,
        uint256 start,
        uint256 end,
        uint256 reclaimAfter
    ) external onlyOwner {
        require(!campaigns[id].exists, "exists");
        require(end >= start, "end<start");
        require(reclaimAfter >= end, "reclaimBeforeEnd");
        campaigns[id] = Campaign({id: id, amountPerClaim: amountPerClaim, start: start, end: end, reclaimAfter: reclaimAfter, exists: true});
        emit CampaignCreated(id, amountPerClaim, start, end, reclaimAfter);
    }

    function claim(uint256 campaignId) external {
        Campaign memory c = campaigns[campaignId];
        require(c.exists, "no campaign");
        require(block.timestamp >= c.start && block.timestamp <= c.end, "not in claim window");
        require(!claimed[campaignId][msg.sender], "already claimed");
        claimed[campaignId][msg.sender] = true;
        bonusBalance[msg.sender][campaignId] = c.amountPerClaim;
        emit Claimed(campaignId, msg.sender);
    }

    function lockBonusForStake(address user, uint256 campaignId, uint256 amount) external returns (bool) {
        require(bonusBalance[user][campaignId] >= amount, "insufficient bonus");
        bonusBalance[user][campaignId] -= amount;
        stakedFromBonus[user][campaignId] += amount;
        emit BonusStaked(user, campaignId, amount);
        return true;
    }

    function unlockBonusFromStake(address user, uint256 campaignId, uint256 amount) external returns (bool) {
        require(stakedFromBonus[user][campaignId] >= amount, "not locked");
        stakedFromBonus[user][campaignId] -= amount;
        bonusBalance[user][campaignId] += amount;
        emit BonusUnstaked(user, campaignId, amount);
        return true;
    }

    function reclaimUnused(uint256 campaignId, address[] calldata users) external onlyOwner {
        Campaign memory c = campaigns[campaignId];
        require(c.exists, "no campaign");
        require(block.timestamp >= c.reclaimAfter, "too early");
        for (uint256 i = 0; i < users.length; i++) {
            address u = users[i];
            uint256 bal = bonusBalance[u][campaignId];
            if (bal > 0) {
                bonusBalance[u][campaignId] = 0;
                emit Reclaimed(campaignId, u, bal);
            }
        }
    }
}
