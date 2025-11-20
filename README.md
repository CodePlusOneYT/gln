GLN FullKit - Mineable GLN token + staking + bonus manager + price consumer

This repo is an MVP for the GLN project. It contains:
- GLNMineable.sol: ERC20 with on-chain PoW mining (MVP)
- GLNStaking.sol: staking contract that supports token stakes and bonus credits
- BonusManager.sol: claimable non-transferable bonus credits (campaigns)
- GLNPriceConsumer.sol: Chainlink XAU/USD -> price per 10g
- tools/miner.js: naive demo miner (for testing/local networks)
- test/mine.test.js: Hardhat test that finds a valid nonce on a local node (low difficulty)

Usage:
1. Install dependencies: npm install
2. Set .env values (PRIVATE_KEY, POLYGON_RPC_URL, XAU_FEED_ADDRESS)
3. Compile: npx hardhat compile
4. Run tests (local): npx hardhat test
5. Deploy to testnet/mainnet: npx hardhat run --network polygon scripts/deploy.js

Security: This code is a demo/MVP. Audit before mainnet use.
