// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
  GLNMineable.sol

  - ERC20 token with on-chain Proof-of-Work minting (mineable by submitting nonce).
  - Max supply: 100,000,000 GLN (18 decimals).
  - Mining is limited by on-chain difficulty/target. Difficulty adjusts every ADJUST_EPOCHS epochs.
  - Warning: on-chain PoW has limitations (gas cost per mint, miner front-running, manipulation).
*/

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract GLNMineable is ERC20, Ownable {
    uint256 public constant MAX_SUPPLY = 100_000_000 * 10 ** 18;

    bytes32 public challengeNumber;
    uint256 public difficulty;
    uint256 public epochCount;
    uint256 public tokensMinted;
    uint256 public miningTarget;

    uint256 public lastEpochTime;
    uint256 public constant ADJUST_EPOCHS = 10;
    uint256 public constant TARGET_BLOCK_TIME = 60;
    uint256 public constant MIN_DIFFICULTY = 1;
    uint256 public constant MAX_DIFFICULTY = type(uint64).max;

    uint256 public currentReward;

    mapping(bytes32 => bool) public solutionUsed;

    event Mint(address indexed miner, uint256 reward, bytes32 newChallenge, bytes32 digest);
    event DifficultyAdjusted(uint256 newDifficulty, uint256 newTarget);

    constructor(address initialHolder, uint256 _initialDifficulty, uint256 _initialReward) ERC20("Goin", "GLN") {
        require(_initialDifficulty >= MIN_DIFFICULTY, "difficulty too low");
        difficulty = _initialDifficulty;
        miningTarget = type(uint256).max / difficulty;
        epochCount = 0;
        challengeNumber = keccak256(abi.encodePacked(blockhash(block.number - 1), block.timestamp));
        lastEpochTime = block.timestamp;
        currentReward = _initialReward;
        // optional initial mint via ownerMint after deploy
        transferOwnership(initialHolder);
    }

    function getMiningTarget() external view returns (uint256) { return miningTarget; }
    function getCurrentReward() external view returns (uint256) { return currentReward; }

    function mint(uint256 nonce) external returns (bool) {
        bytes32 digest = keccak256(abi.encodePacked(challengeNumber, msg.sender, nonce));
        uint256 digestNum = uint256(digest);
        require(digestNum <= miningTarget, "Digest does not meet target");
        require(!solutionUsed[digest], "solution already used");
        solutionUsed[digest] = true;

        uint256 reward = currentReward;
        uint256 supply = totalSupply();
        if (supply + reward > MAX_SUPPLY) {
            reward = MAX_SUPPLY - supply;
        }
        require(reward > 0, "max supply reached");

        _mint(msg.sender, reward);
        tokensMinted += reward;
        epochCount += 1;

        // create new challenge
        bytes32 newChallenge = keccak256(abi.encodePacked(challengeNumber, digest, blockhash(block.number - 1), msg.sender));
        challengeNumber = newChallenge;
        emit Mint(msg.sender, reward, newChallenge, digest);

        if (epochCount % ADJUST_EPOCHS == 0) {
            _adjustDifficulty();
        }
        return true;
    }

    function setReward(uint256 newReward) external onlyOwner { currentReward = newReward; }
    function setDifficulty(uint256 newDifficulty) external onlyOwner {
        require(newDifficulty >= MIN_DIFFICULTY && newDifficulty <= MAX_DIFFICULTY, "difficulty out of range");
        difficulty = newDifficulty;
        miningTarget = type(uint256).max / difficulty;
        emit DifficultyAdjusted(difficulty, miningTarget);
    }

    function _adjustDifficulty() internal {
        uint256 nowTime = block.timestamp;
        uint256 timeDiff = nowTime - lastEpochTime;
        uint256 targetTime = ADJUST_EPOCHS * TARGET_BLOCK_TIME;

        if (timeDiff < targetTime) {
            uint256 increase = (difficulty * (targetTime - timeDiff)) / targetTime;
            uint256 cap = (difficulty * 25) / 100;
            if (increase > cap) increase = cap;
            difficulty += increase;
        } else {
            uint256 decrease = (difficulty * (timeDiff - targetTime)) / targetTime;
            uint256 cap = (difficulty * 20) / 100;
            if (decrease > cap) decrease = cap;
            if (decrease >= difficulty) {
                difficulty = MIN_DIFFICULTY;
            } else {
                difficulty -= decrease;
                if (difficulty < MIN_DIFFICULTY) difficulty = MIN_DIFFICULTY;
            }
        }

        if (difficulty == 0) difficulty = MIN_DIFFICULTY;
        miningTarget = type(uint256).max / difficulty;
        lastEpochTime = nowTime;
        emit DifficultyAdjusted(difficulty, miningTarget);
    }

    function ownerMint(address to, uint256 amount) external onlyOwner {
        uint256 supply = totalSupply();
        require(supply + amount <= MAX_SUPPLY, "exceeds max supply");
        _mint(to, amount);
    }

    function computeDigest(bytes32 _challengeNumber, address _miner, uint256 _nonce) external pure returns (bytes32) {
        return keccak256(abi.encodePacked(_challengeNumber, _miner, _nonce));
    }
}
