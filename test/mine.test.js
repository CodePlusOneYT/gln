const { ethers } = require("hardhat");
const { expect } = require("chai");

describe("GLN Mining (local)", function () {
  it("allows minting when digest meets target", async function () {
    const [deployer, miner] = await ethers.getSigners();
    
    const GLN = await ethers.getContractFactory("GLNMineable");

    const initialDifficulty = 1n << 8n; // small difficulty

    // FIX: ethers.utils.parseUnits → ethers.parseUnits
    const initialReward = ethers.parseUnits("1", 18);

    const gln = await GLN.deploy(deployer.address, initialDifficulty, initialReward);
    await gln.waitForDeployment();

    const challenge = await gln.challengeNumber();
    const target = await gln.getMiningTarget();

    let found = false;
    let goodNonce = 0;

    for (let n = 0; n < 1000000; n++) {
      const digest = await gln.computeDigest(challenge, miner.address, n);

      // FIX: BigNumber is removed in Ethers v6
      const digestNum = BigInt(digest);

      if (digestNum <= target) {
        found = true;
        goodNonce = n;
        break;
      }
    }

    expect(found).to.be.true;

    const glnMiner = gln.connect(miner);
    const tx = await glnMiner.mint(goodNonce);
    await tx.wait();

    const bal = await gln.balanceOf(miner.address);
    expect(bal).to.equal(initialReward);
  });
});
