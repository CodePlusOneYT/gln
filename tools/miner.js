// Simple demo miner script (works on testnets / local nodes)
// WARNING: This is a naive miner for demo/testing only.

const { ethers } = require("ethers");
const { keccak256, toUtf8Bytes } = ethers;

// configure via env or edit
const RPC = process.env.RPC || "http://127.0.0.1:8545";
const PRIVATE_KEY = process.env.PRIVATE_KEY || "";
const GLN_ADDRESS = process.env.GLN_ADDRESS || "";
const provider = new ethers.JsonRpcProvider(RPC);
const wallet = PRIVATE_KEY ? new ethers.Wallet(PRIVATE_KEY, provider) : null;

async function main() {
  if (!wallet) throw new Error("Set PRIVATE_KEY");
  if (!GLN_ADDRESS) throw new Error("Set GLN_ADDRESS");
  const abi = [ "function challengeNumber() view returns (bytes32)", "function getMiningTarget() view returns (uint256)", "function computeDigest(bytes32,address,uint256) pure returns (bytes32)", "function mint(uint256) returns (bool)" ];
  const contract = new ethers.Contract(GLN_ADDRESS, abi, provider);
  const challenge = await contract.challengeNumber();
  const target = await contract.getMiningTarget();
  console.log("Challenge:", challenge);
  console.log("Target:", target.toString());

  // naive loop - DO NOT use on mainnet
  let nonce = 0;
  while (true) {
    const digest = ethers.keccak256(ethers.concat([challenge, wallet.address, BigInt(nonce)]));
    const digestNum = BigInt(digest);
    if (digestNum <= BigInt(target)) {
      console.log("Found nonce:", nonce);
      const sig = await wallet.sendTransaction({ to: GLN_ADDRESS, data: ethers.AbiCoder.defaultAbiCoder().encode(["uint256"], [nonce]) });
      console.log("tx sent:", sig.hash);
      await sig.wait();
      console.log("tx confirmed");
      break;
    }
    nonce++;
    if (nonce % 100000 === 0) console.log("tried:", nonce);
  }
}

main().catch(console.error);
