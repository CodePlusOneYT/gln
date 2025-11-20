const { ethers } = require("ethers");
const fs = require("fs");

async function mine() {
    const provider = new ethers.JsonRpcProvider("http://127.0.0.1:8545");

    const wallet = new ethers.Wallet(
        "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80",
        provider
    );

    const glnJson = JSON.parse(
        fs.readFileSync("./artifacts/contracts/GLNMineable.sol/GLNMineable.json")
    );

    const gln = new ethers.Contract(
        "0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512", // your deployment
        glnJson.abi,
        wallet
    );

    console.log("Mining with:", wallet.address);

    while (true) {
        const challenge = await gln.challengeNumber();         // 🟢 correct
        const target = await gln.getMiningTarget();            // 🟢 correct

        const challengeHex = ethers.hexlify(challenge);

        for (let nonce = 0; nonce < 5000000; nonce++) {
            const digest = await gln.computeDigest(
                challenge,
                wallet.address,
                nonce
            );

            const digestBN = BigInt(digest);

            if (digestBN <= BigInt(target)) {
                console.log("\n💥 VALID DIGEST FOUND!");
                console.log("Nonce:", nonce);
                console.log("Digest:", digest);
                console.log("Target:", target.toString());

                const tx = await gln.mint(nonce);
                await tx.wait();

                console.log("⛏️  Successfully mined GLN!");
                console.log("------------------------------------");
                break;
            }
        }
    }
}

mine().catch((err) => console.error(err));
