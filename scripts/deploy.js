const hre = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying with", deployer.address);

  const GLN = await ethers.getContractFactory("GLNMineable");

  const initialDifficulty = (1n << 16n); // or whatever you use
  const initialReward = ethers.parseUnits("1", 18);

  const gln = await GLN.deploy(
    deployer.address,
    initialDifficulty,
    initialReward
  );

  await gln.waitForDeployment();      // ✅ Correct replacement for .deployed()

  console.log("Deployed at:", await gln.getAddress());  // ethers v6 style
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
