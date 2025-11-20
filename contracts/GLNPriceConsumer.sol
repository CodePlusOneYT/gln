// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

contract GLNPriceConsumer {
    AggregatorV3Interface public immutable xauUsdFeed;
    uint256 private constant SCALE = 1e18;
    uint256 private constant GRAMS_PER_TROY_OUNCE_NUM = 311034768;
    uint256 private constant GRAMS_SCALE = 1e7;

    constructor(address _xauUsdFeed) {
        require(_xauUsdFeed != address(0), "zero feed");
        xauUsdFeed = AggregatorV3Interface(_xauUsdFeed);
    }

    function getPricePerGLN() external view returns (uint256) {
        (, int256 price, , , ) = xauUsdFeed.latestRoundData();
        require(price > 0, "bad feed");
        uint8 feedDecimals = xauUsdFeed.decimals();
        uint256 priceUsdPerOunce18 = (uint256(price) * (10 ** (18 - feedDecimals)));
        uint256 numerator = priceUsdPerOunce18 * 10 * GRAMS_SCALE;
        uint256 pricePer10g18 = numerator / GRAMS_PER_TROY_OUNCE_NUM;
        return pricePer10g18;
    }
}
